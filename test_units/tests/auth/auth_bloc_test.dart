import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
// `KomodoDefiSdk.auth` is typed as the concrete `KomodoDefiLocalAuth`, which
// the SDK barrel does not re-export, so faking it means importing the package
// directly - the same reach the coins-bloc suites make into SDK internals.
import 'package:komodo_defi_local_auth/komodo_defi_local_auth.dart';
import 'package:komodo_defi_local_auth/src/auth/auth_session.dart';
import 'package:komodo_defi_rpc_methods/komodo_defi_rpc_methods.dart'
    show PrivateKeyPolicy;
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_sdk/src/assets/asset_manager.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/analytics/wallet_load_timeline.dart';
import 'package:web_dex/app_config/app_config.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/settings/settings_repository.dart';
import 'package:web_dex/bloc/security_settings/security_settings_bloc.dart';
import 'package:web_dex/bloc/security_settings/security_settings_event.dart';
import 'package:web_dex/bloc/security_settings/security_settings_state.dart';
import 'package:web_dex/bloc/trading_status/trading_status_service.dart';
import 'package:web_dex/blocs/wallets_repository.dart';
import 'package:web_dex/model/authorize_mode.dart';
import 'package:web_dex/model/stored_settings.dart';
import 'package:web_dex/model/wallet.dart';
import 'package:web_dex/services/file_loader/file_loader.dart';
import 'package:web_dex/services/file_loader/guarded_file_saver.dart';
import 'package:web_dex/services/storage/base_storage.dart';
import 'package:web_dex/services/wallet_access/password_rotation_envelope.dart';
import 'package:web_dex/services/wallet_access/platform/credential_backend.dart';
import 'package:web_dex/services/wallet_access/unlock_coordinator.dart';
import 'package:web_dex/services/wallet_access/wallet_access_record.dart';
import 'package:web_dex/services/wallet_access/wallet_operation_gate.dart';
import 'package:web_dex/services/wallet_access/wallet_access_service.dart';
import 'package:web_dex/services/wallet_transfer/wallet_transfer_secret.dart';

part 'auth_bloc_managed_cases.dart';
part 'auth_bloc_session_cases.dart';
part 'auth_bloc_trezor_cases.dart';

/// Auth operations publish SDK-owned metadata and preserve typed failures.
void testAuthBloc() {
  _trezorSignInCases();
  _engineSessionCases();
  _managedSignInCases();

  group('AuthBloc asynchronous access observation', () {
    late _FakeAuth auth;
    late _FakeWalletAccess access;
    late AuthBloc bloc;

    setUp(() {
      auth = _FakeAuth();
      access = _FakeWalletAccess();
      bloc = AuthBloc(
        _FakeSdk(auth),
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
        walletAccessService: access,
      );
      addTearDown(bloc.close);
    });

    test('pending observation cannot restore a cleared auth state', () async {
      final reached = Completer<void>();
      final release = Completer<void>();
      access.onObserve = (_) async {
        reached.complete();
        await release.future;
      };
      bloc.add(
        AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: _user()),
      );
      await reached.future;
      bloc.add(const AuthStateClearRequested());
      await Future<void>.delayed(Duration.zero);
      release.complete();
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.currentUser, isNull);
      expect(bloc.state.isSignedIn, isFalse);
    });

    test('newer observed wallet wins over a delayed older wallet', () async {
      final original = _user();
      final replacement = _user(name: 'Wallet 2');
      final reached = Completer<void>();
      final release = Completer<void>();
      access.onObserve = (user) async {
        if (user == original) {
          reached.complete();
          await release.future;
        }
      };
      bloc.add(
        AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: original),
      );
      await reached.future;
      final replaced = bloc.stream.firstWhere(
        (state) => state.currentUser == replacement,
      );
      bloc.add(
        AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: replacement),
      );
      await replaced;
      release.complete();
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.currentUser, replacement);
    });

    test(
      'restoration rejects a session replaced during access lookup',
      () async {
        final user = _user();
        auth.userToReturn = user;
        final reached = Completer<void>();
        final release = Completer<void>();
        access.onObserve = (_) async {
          reached.complete();
          await release.future;
        };
        bloc.add(const AuthStateRestoreRequested());
        await reached.future;
        auth.sessions.invalidate();
        auth.userToReturn = user;
        release.complete();
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.currentUser, isNull);
        expect(bloc.state.isSignedIn, isFalse);
      },
    );
  });

  group('AuthBloc sign-in', () {
    late _FakeAuth auth;
    late _FakeSdk sdk;

    AuthBloc buildBloc() {
      final bloc = AuthBloc(
        sdk,
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
      return bloc;
    }

    setUp(() {
      auth = _FakeAuth();
      sdk = _FakeSdk(auth);
      WalletLoadTimeline.instance.reset();
    });

    test('emits loggedIn without waiting on post-login metadata work', () async {
      // Metadata is deliberately incomplete, so `_repairMissingWalletMetadata`
      // has work to do. It must not be on the path to `loggedIn`.
      auth.userToReturn = _user(metadata: const {});
      final metadataGate = Completer<void>();
      auth.onSetKeyValue = (_, _) => metadataGate.future;

      final bloc = buildBloc();
      final loggedIn = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.logIn,
      );

      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));

      // Resolves only if the emit does not await the metadata write, which is
      // still blocked on `metadataGate`.
      final state = await loggedIn.timeout(const Duration(seconds: 2));
      expect(state.currentUser, isNotNull);
      expect(state.currentUser!.walletId.name, 'Wallet 1');

      metadataGate.complete();
    });

    test(
      'uses the user returned by signIn rather than re-fetching it',
      () async {
        auth.userToReturn = _user(metadata: const {'type': 'hdwallet'});

        final bloc = buildBloc();
        final loggedIn = bloc.stream.firstWhere(
          (state) => state.mode == AuthorizeMode.logIn,
        );
        bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));
        await loggedIn.timeout(const Duration(seconds: 2));

        expect(auth.signInCalls, 1);
        // The two `currentUser` round trips this path used to make were asking
        // KDF to repeat what `signIn` had just returned.
        expect(auth.currentUserReads, 0);
      },
    );

    test(
      'records the auth window between signin_started and signed_in',
      () async {
        auth.userToReturn = _user(metadata: const {'type': 'hdwallet'});

        final bloc = buildBloc();
        final loggedIn = bloc.stream.firstWhere(
          (state) => state.mode == AuthorizeMode.logIn,
        );
        bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));
        await loggedIn.timeout(const Duration(seconds: 2));

        expect(
          WalletLoadTimeline.instance.elapsedMsBetween(
            WalletLoadMark.signInStarted,
            WalletLoadMark.signedIn,
          ),
          isNotNull,
        );
      },
    );

    test('preserves the typed exception for an incorrect password', () async {
      auth.userToReturn = _user();
      auth.errorToThrow = AuthException(
        'Incorrect password',
        type: AuthExceptionType.incorrectPassword,
      );

      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere(
        (state) => state.authError != null,
      );
      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'wrong'));

      final state = await errored.timeout(const Duration(seconds: 2));
      // Mapping this to a generic error is what would cost the UI its ability
      // to say "that password didn't open this wallet".
      expect(state.authError!.type, AuthExceptionType.incorrectPassword);
    });

    test('wraps a non-auth exception as a general auth error', () async {
      auth.userToReturn = _user();
      auth.errorToThrow = StateError('kdf unreachable');

      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere(
        (state) => state.authError != null,
      );
      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));

      final state = await errored.timeout(const Duration(seconds: 2));
      expect(state.authError!.type, AuthExceptionType.generalAuthError);
    });

    test('rejects a legacy wallet without calling signIn', () async {
      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere(
        (state) => state.authError != null,
      );

      bloc.add(
        AuthSignInRequested(wallet: _wallet(isLegacy: true), password: 'pw'),
      );

      await errored.timeout(const Duration(seconds: 2));
      expect(auth.signInCalls, 0);
    });

    test('the SDK watcher remains authoritative for metadata', () async {
      auth.userToReturn = _user(
        metadata: const {'type': 'hdwallet', 'has_backup': true},
      );

      final bloc = buildBloc();
      final loggedIn = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.logIn,
      );
      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));
      await loggedIn.timeout(const Duration(seconds: 2));

      // What the SDK watcher replays after login: the same wallet, but bare.
      auth.emitToWatcher(_user(metadata: const {}));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.currentUser?.metadata['has_backup'], isNull);
    });
  });

  group('AuthBloc seed import', () {
    late _FakeAuth auth;
    late _FakeSdk sdk;
    late _FakeWalletsRepository wallets;

    AuthBloc buildBloc() {
      final bloc = AuthBloc(
        sdk,
        wallets,
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
      return bloc;
    }

    setUp(() {
      auth = _FakeAuth();
      sdk = _FakeSdk(auth);
      wallets = _FakeWalletsRepository();
      WalletLoadTimeline.instance.reset();
    });

    test('a file import reports a collision with a legacy wallet', () async {
      wallets.nameError = 'A legacy wallet uses this name';
      var registrationStarted = false;
      auth.onRegister = () async => registrationStarted = true;
      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere((state) => state.isError);
      bloc.add(
        AuthImportRequested(wallet: _wallet(), password: 'pw', seed: 'a b c'),
      );

      final state = await errored.timeout(const Duration(seconds: 2));
      expect(state.authError?.type, AuthExceptionType.walletAlreadyExists);
      expect(state.authError?.message, wallets.nameError);
      expect(registrationStarted, isFalse);
    });

    test('a name collision errors instead of silently signing in', () async {
      // The restore path signs into the existing wallet here, which discards
      // the seed the user just typed. Import must not do that.
      auth.userToReturn = _user();

      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere((state) => state.isError);
      bloc.add(
        AuthImportRequested(wallet: _wallet(), password: 'pw', seed: 'a b c'),
      );

      final state = await errored.timeout(const Duration(seconds: 2));
      expect(state.authError?.type, AuthExceptionType.walletAlreadyExists);
      expect(auth.signInCalls, 0);
    });

    test('fails closed when the collision check itself fails', () async {
      // Proceeding on an unverifiable lookup would reintroduce exactly the
      // risk the check exists to remove.
      auth.getUsersError = StateError('storage unavailable');

      final bloc = buildBloc();
      final errored = bloc.stream.firstWhere((state) => state.isError);
      bloc.add(
        AuthImportRequested(wallet: _wallet(), password: 'pw', seed: 'a b c'),
      );

      await errored.timeout(const Duration(seconds: 2));
      expect(auth.signInCalls, 0);
    });
  });

  group('AuthBloc seed backup confirmation', () {
    late _FakeAuth auth;
    late AuthBloc bloc;

    setUp(() {
      auth = _FakeAuth();
      bloc = AuthBloc(
        _FakeSdk(auth),
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
    });

    Future<void> selectUser(KdfUser user) async {
      auth.userToReturn = user;
      final selected = bloc.stream.firstWhere(
        (state) => state.currentUser?.walletId == user.walletId,
      );
      bloc.add(AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: user));
      await selected;
    }

    test(
      'a stale confirmation never writes replacement wallet metadata',
      () async {
        final original = _user();
        final replacement = _user(name: 'Wallet 2');
        await selectUser(replacement);
        final replacementState = bloc.state;

        bloc.add(AuthSeedBackupConfirmed(expectedWalletId: original.walletId));
        await Future<void>.delayed(Duration.zero);

        expect(auth.metadataWriteWalletIds, isEmpty);
        expect(bloc.state, same(replacementState));
      },
    );

    test(
      'an SDK wallet switch before its auth event prevents the write',
      () async {
        final original = _user();
        await selectUser(original);
        auth.userToReturn = _user(name: 'Wallet 2');
        final originalState = bloc.state;

        bloc.add(AuthSeedBackupConfirmed(expectedWalletId: original.walletId));
        await Future<void>.delayed(Duration.zero);

        expect(auth.metadataWriteWalletIds, isEmpty);
        expect(bloc.state, same(originalState));
      },
    );

    test(
      'confirmation forwards wallet identity and publishes saved metadata',
      () async {
        final original = _user();
        await selectUser(original);
        auth.onSetKeyValue = (key, value) async {
          expect({
            'has_backup': true,
            'recovery_evidence': 'phraseConfirmed',
          }, containsPair(key, value));
        };
        final confirmed = bloc.stream.firstWhere(
          (state) => state.currentUser?.metadata['has_backup'] == true,
        );

        bloc.add(AuthSeedBackupConfirmed(expectedWalletId: original.walletId));
        await confirmed;

        expect(auth.metadataWriteWalletIds, [original.walletId]);
        expect(bloc.state.currentUser?.wallet.config.hasRecoveryPhrase, isTrue);
        expect(
          bloc.state.currentUser?.metadata['recovery_evidence'],
          'phraseConfirmed',
        );
      },
    );

    for (final rejectsStaleWrite in [false, true]) {
      test(
        'wallet switch during ${rejectsStaleWrite ? 'rejected' : 'completed'} '
        'backup write cannot emit stale success',
        () async {
          final original = _user();
          final replacement = _user(name: 'Wallet 2');
          await selectUser(original);
          final writeStarted = Completer<void>();
          final writeGate = Completer<void>();
          auth.onSessionUpdate = () async {
            writeStarted.complete();
            await writeGate.future;
            if (rejectsStaleWrite) {
              throw const WalletChangedDisconnectException('Wallet changed');
            }
          };

          bloc.add(
            AuthSeedBackupConfirmed(expectedWalletId: original.walletId),
          );
          await writeStarted.future;
          await selectUser(replacement);
          final replacementState = bloc.state;
          writeGate.complete();
          await Future<void>.delayed(Duration.zero);

          expect(auth.metadataWriteWalletIds, [original.walletId]);
          expect(bloc.state, same(replacementState));
          expect(bloc.state.currentUser?.metadata['has_backup'], isNull);
        },
      );
    }
  });

  group('AuthBloc wallet export', () {
    test('queued revoked export never reaches the repository', () async {
      final original = _user();
      final auth = _FakeAuth()..userToReturn = original;
      final repository = _FakeWalletsRepository();
      final bloc = AuthBloc(
        _FakeSdk(auth),
        repository,
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
      final gate = WalletOperationGate()
        ..attachWallet('entry', allowOperations: true);
      final permit = gate.capture();
      final event = AuthWalletDownloadRequested(
        password: 'pw',
        expectedWalletId: original.walletId,
        ensureAuthorized: permit.ensureCurrent,
      );
      gate.block();
      gate.allow(walletEntryId: 'entry');
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      expect(repository.downloadWalletIds, isEmpty);
      expect(auth.metadataWriteWalletIds, isEmpty);
    });

    for (final confirmed in [false, null]) {
      test(
        confirmed == null
            ? 'cancelled file save never records backup evidence'
            : 'unconfirmed browser download records only the request',
        () async {
          final original = _user();
          final auth = _FakeAuth()..userToReturn = original;
          final repository = _FakeWalletsRepository()
            ..onDownload = (_, __) async {
              if (confirmed == null) throw const FileSaveCancelledException();
              throw const FileSaveUnconfirmedException();
            };
          final bloc = AuthBloc(
            _FakeSdk(auth),
            repository,
            _FakeSettingsRepository(),
            _FakeTradingStatusService(),
          );
          addTearDown(bloc.close);
          bloc.add(
            AuthWalletDownloadRequested(
              password: 'pw',
              expectedWalletId: original.walletId,
            ),
          );
          if (confirmed == false) {
            await bloc.stream.firstWhere(
              (state) =>
                  state
                      .currentUser
                      ?.metadata['encrypted_file_export_requested'] ==
                  true,
            );
          } else {
            await Future<void>.delayed(Duration.zero);
          }
          expect(
            auth.userToReturn?.metadata['encrypted_file_exported'],
            isNot(true),
          );
          expect(auth.userToReturn?.metadata['recovery_evidence'], isNull);
          expect(auth.userToReturn?.metadata['has_backup'], isNot(true));
          if (confirmed == null) expect(auth.metadataWriteWalletIds, isEmpty);
        },
      );
    }

    // The settings plate shows progress until this fires, whatever happens.
    for (final outcome in [
      'saved',
      'cancelled',
      'failed',
      'revoked',
      'stale',
    ]) {
      test('a $outcome export request reports that it finished', () async {
        final original = _user();
        final auth = _FakeAuth()
          ..userToReturn = outcome == 'stale' ? _user(name: 'Other') : original;
        final repository = _FakeWalletsRepository()
          ..onDownload = (_, __) async {
            if (outcome == 'cancelled') {
              throw const FileSaveCancelledException();
            }
            if (outcome == 'failed') throw StateError('synthetic failure');
          };
        final bloc = AuthBloc(
          _FakeSdk(auth),
          repository,
          _FakeSettingsRepository(),
          _FakeTradingStatusService(),
        );
        addTearDown(bloc.close);
        final gate = WalletOperationGate()
          ..attachWallet('entry', allowOperations: true);
        final permit = gate.capture();
        if (outcome == 'revoked') gate.block();
        final finished = Completer<void>();
        bloc.add(
          AuthWalletDownloadRequested(
            password: 'pw',
            expectedWalletId: original.walletId,
            ensureAuthorized: permit.ensureCurrent,
            onFinished: finished.complete,
          ),
        );
        await finished.future.timeout(const Duration(seconds: 2));
        expect(
          repository.downloadWalletIds,
          ['saved', 'cancelled', 'failed'].contains(outcome)
              ? [original.walletId]
              : isEmpty,
        );
        // A lock or switch is the user's doing, not a failed export.
        expect(bloc.state.isError, outcome == 'failed');
      });
    }

    test(
      'a stale export request never downloads replacement wallet data',
      () async {
        final original = _user();
        final replacement = _user(name: 'Wallet 2');
        final auth = _FakeAuth()..userToReturn = replacement;
        final repository = _FakeWalletsRepository();
        final bloc = AuthBloc(
          _FakeSdk(auth),
          repository,
          _FakeSettingsRepository(),
          _FakeTradingStatusService(),
        );
        addTearDown(bloc.close);
        final selected = bloc.stream.firstWhere(
          (state) => state.currentUser?.walletId == replacement.walletId,
        );
        bloc.add(
          AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: replacement),
        );
        await selected;
        final replacementState = bloc.state;

        bloc.add(
          AuthWalletDownloadRequested(
            password: 'pw',
            expectedWalletId: original.walletId,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(repository.downloadWalletIds, isEmpty);
        expect(auth.metadataWriteWalletIds, isEmpty);
        expect(bloc.state, same(replacementState));
      },
    );

    for (final switchWallet in [false, true]) {
      test(
        switchWallet ? 'export cannot confirm the replacement wallet backup' : 'export records a file without claiming recovery phrase confirmation',
        () async {
          final original = _user();
          final replacement = _user(name: 'Wallet 2');
          final auth = _FakeAuth()..userToReturn = original;
          final downloadStarted = Completer<void>();
          final downloadGate = Completer<void>();
          final repository = _FakeWalletsRepository()
            ..onDownload = (wallet, password) async {
              expect(wallet.name, original.walletId.name);
              expect(password, 'pw');
              downloadStarted.complete();
              await downloadGate.future;
            };
          final bloc = AuthBloc(
            _FakeSdk(auth),
            repository,
            _FakeSettingsRepository(),
            _FakeTradingStatusService(),
          );
          addTearDown(bloc.close);

          final selected = bloc.stream.firstWhere(
            (state) => state.currentUser?.walletId == original.walletId,
          );
          bloc.add(
            AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: original),
          );
          await selected;
          bloc.add(
            AuthWalletDownloadRequested(
              password: 'pw',
              expectedWalletId: original.walletId,
            ),
          );
          await downloadStarted.future;

          if (switchWallet) {
            auth.userToReturn = replacement;
            final replacementSelected = bloc.stream.firstWhere(
              (state) => state.currentUser?.walletId == replacement.walletId,
            );
            bloc.add(
              AuthModeChanged(
                mode: AuthorizeMode.logIn,
                currentUser: replacement,
              ),
            );
            await replacementSelected;
          }

          final beforeCompletion = bloc.state;
          final confirmed = switchWallet
              ? null
              : bloc.stream.firstWhere(
                  (state) =>
                      state.currentUser?.metadata['encrypted_file_exported'] ==
                      true,
                );
          downloadGate.complete();
          if (confirmed != null) {
            await confirmed.timeout(const Duration(seconds: 2));
          } else {
            await Future<void>.delayed(Duration.zero);
          }

          expect(auth.metadataWriteWalletIds, everyElement(original.walletId));
          expect(repository.downloadWalletIds, [original.walletId]);
          if (switchWallet) {
            expect(auth.userToReturn, same(replacement));
            expect(bloc.state, same(beforeCompletion));
          } else {
            expect(auth.metadataWriteWalletIds, [original.walletId]);
            expect(auth.userToReturn?.metadata['has_backup'], isNot(true));
            expect(
              auth.userToReturn?.metadata['recovery_evidence'],
              'encryptedFileExported',
            );
            expect(auth.userToReturn?.wallet.config.hasRecoveryPhrase, isFalse);
          }
        },
      );
    }
  });

  group('AuthBloc independent recovery evidence', () {
    test('export preserves already confirmed phrase evidence', () async {
      final original = _user(
        metadata: const {
          'has_backup': true,
          'recovery_evidence': 'phraseConfirmed',
        },
      );
      final auth = _FakeAuth()..userToReturn = original;
      final bloc = AuthBloc(
        _FakeSdk(auth),
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
      final selected = bloc.stream.firstWhere(
        (state) => state.currentUser != null,
      );
      bloc.add(
        AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: original),
      );
      await selected;
      final exported = bloc.stream.firstWhere(
        (state) =>
            state.currentUser?.metadata['encrypted_file_exported'] == true,
      );
      bloc.add(
        AuthWalletDownloadRequested(
          password: 'pw',
          expectedWalletId: original.walletId,
        ),
      );
      await exported;
      expect(
        bloc.state.currentUser!.metadata['recovery_evidence'],
        'phraseConfirmed',
      );
      expect(bloc.state.currentUser!.wallet.config.hasRecoveryPhrase, isTrue);
    });

    test('reauthentication while exporting cannot record evidence for the new session', () async {
      final original = _user();
      final auth = _FakeAuth()..userToReturn = original;
      final started = Completer<void>();
      final finish = Completer<void>();
      final repository = _FakeWalletsRepository()
        ..onDownload = (_, _) async {
          started.complete();
          await finish.future;
        };
      final bloc = AuthBloc(
        _FakeSdk(auth),
        repository,
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);
      final selected = bloc.stream.firstWhere(
        (state) => state.currentUser != null,
      );
      bloc.add(
        AuthModeChanged(mode: AuthorizeMode.logIn, currentUser: original),
      );
      await selected;
      bloc.add(
        AuthWalletDownloadRequested(
          password: 'pw',
          expectedWalletId: original.walletId,
        ),
      );
      await started.future;
      auth.sessions.invalidate();
      auth.sessions.observe(original);
      finish.complete();
      await Future<void>.delayed(Duration.zero);
      expect(auth.metadataWriteWalletIds, isEmpty);
      expect(auth.userToReturn!.metadata['encrypted_file_exported'], isNull);
    });
  });

  group('AuthBloc wallet creation', () {
    for (final flow in ['register', 'restore', 'import']) {
      AuthBlocEvent event() => switch (flow) {
        'register' => AuthRegisterRequested(wallet: _wallet(), password: 'pw'),
        'restore' => AuthRestoreRequested(
          wallet: _wallet(),
          password: 'pw',
          seed: 'a b c',
        ),
        _ => AuthImportRequested(
          wallet: _wallet(),
          password: 'pw',
          seed: 'a b c',
        ),
      };
      test('$flow waits for initial metadata persistence before login', () async {
        final auth = _FakeAuth();
        final started = Completer<void>();
        final saved = Completer<void>();
        auth.onRegister = () async {
          started.complete();
          await saved.future;
        };
        final bloc = AuthBloc(
          _FakeSdk(auth),
          _FakeWalletsRepository(),
          _FakeSettingsRepository(),
          _FakeTradingStatusService(),
        );
        addTearDown(bloc.close);
        bloc.add(event());
        await started.future;
        expect(bloc.state.isLoading, isTrue);
        expect(bloc.state.currentUser, isNull);
        // An app resume while creation is saving cannot publish partial state.
        bloc.add(AuthStateRestoreRequested());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.currentUser, isNull);
        final loggedIn = bloc.stream.firstWhere(
          (state) => state.currentUser != null,
        );
        saved.complete();
        final state = await loggedIn.timeout(const Duration(seconds: 2));
        expect(state.currentUser!.metadata, containsPair('type', 'hdwallet'));
        expect(
          state.currentUser!.metadata,
          containsPair(
            'wallet_provenance',
            flow == 'register' ? 'generated' : 'imported',
          ),
        );
        expect(
          state.currentUser!.metadata,
          containsPair('has_backup', flow != 'register'),
        );
        expect(
          state.currentUser!.metadata['recovery_evidence'],
          flow == 'register' ? 'none' : 'phraseSupplied',
        );
        expect(
          state.currentUser!.metadata['activated_coins'],
          isA<List<String>>(),
        );
        expect(auth.metadataWriteWalletIds, isEmpty);
      });
      test(
        '$flow preserves the SDK collision error without signing in',
        () async {
          final auth = _FakeAuth()..userToReturn = _user();
          final bloc = AuthBloc(
            _FakeSdk(auth),
            _FakeWalletsRepository(),
            _FakeSettingsRepository(),
            _FakeTradingStatusService(),
          );
          addTearDown(bloc.close);
          final error = bloc.stream.firstWhere((state) => state.isError);
          bloc.add(event());
          expect(
            (await error).authError!.type,
            AuthExceptionType.walletAlreadyExists,
          );
          expect(auth.signInCalls, 0);
        },
      );
    }
  });

  group('SecuritySettingsBloc backup persistence', () {
    late _FakeAuth auth;
    late SecuritySettingsBloc bloc;
    setUp(() {
      auth = _FakeAuth()..userToReturn = _user();
      bloc = SecuritySettingsBloc(
        SecuritySettingsState.initialState().copyWith(
          step: SecuritySettingsStep.seedConfirm,
        ),
        kdfSdk: _FakeSdk(auth),
      );
      addTearDown(bloc.close);
    });
    test(
      'success waits for saved metadata and ignores repeated submit',
      () async {
        final started = Completer<void>();
        final saved = Completer<void>();
        auth.onSessionUpdate = () async {
          started.complete();
          await saved.future;
        };
        final session = await auth.captureSessionContext();
        bloc.add(SeedConfirmedEvent(session: session));
        await started.future;
        expect(bloc.state.step, SecuritySettingsStep.seedConfirm);
        expect(bloc.state.isSavingBackup, isTrue);
        bloc.add(SeedConfirmedEvent(session: session));
        await Future<void>.delayed(Duration.zero);
        final success = bloc.stream.firstWhere(
          (state) => state.step == SecuritySettingsStep.seedSuccess,
        );
        saved.complete();
        await success;
        expect(auth.sessionUpdates, 1);
        expect(auth.userToReturn!.metadata['has_backup'], isTrue);
        expect(
          auth.userToReturn!.metadata['recovery_evidence'],
          'phraseConfirmed',
        );
      },
    );
    test(
      'unavailable identity retains confirmation state and supports retry',
      () async {
        auth.onSessionUpdate = () async {
          throw const AuthIdentityUnavailableException();
        };
        final session = await auth.captureSessionContext();
        final unavailable = bloc.stream.firstWhere(
          (state) => state.backupSaveError != null,
        );
        bloc.add(SeedConfirmedEvent(session: session));
        final state = await unavailable;
        expect(state.step, SecuritySettingsStep.seedConfirm);
        expect(state.backupSaveError, SeedBackupSaveError.identityUnavailable);
        expect(state.isSavingBackup, isFalse);
        auth.onSessionUpdate = null;
        final success = bloc.stream.firstWhere(
          (state) => state.step == SecuritySettingsStep.seedSuccess,
        );
        bloc.add(SeedConfirmedEvent(session: session));
        await success;
        expect(bloc.state.backupSaveError, isNull);
      },
    );
    test('same-wallet reauthentication clears stale confirmation', () async {
      final started = Completer<void>();
      final saved = Completer<void>();
      auth.onSessionUpdate = () async {
        started.complete();
        await saved.future;
      };
      final session = await auth.captureSessionContext();
      bloc.add(SeedConfirmedEvent(session: session));
      await started.future;
      auth.sessions.invalidate();
      auth.sessions.observe(auth.userToReturn);
      final cleared = bloc.stream.firstWhere((state) => !state.isSavingBackup);
      saved.complete();
      await cleared;
      expect(bloc.state.step, SecuritySettingsState.initialState().step);
      expect(auth.userToReturn!.metadata['has_backup'], isNull);
    });
    test('reset during a pending save cannot publish success', () async {
      final started = Completer<void>();
      final saved = Completer<void>();
      auth.onSessionUpdate = () async {
        started.complete();
        await saved.future;
      };
      bloc.add(SeedConfirmedEvent(session: await auth.captureSessionContext()));
      await started.future;
      final reset = bloc.stream.firstWhere((state) => !state.isSavingBackup);
      bloc.add(ResetEvent());
      await reset;
      saved.complete();
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.step, SecuritySettingsState.initialState().step);
    });
  });

  group('AuthBloc sign-out', () {
    test('clears state and resets the load timeline', () async {
      final auth = _FakeAuth()..userToReturn = _user();
      final sdk = _FakeSdk(auth);
      final bloc = AuthBloc(
        sdk,
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);

      final loggedIn = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.logIn,
      );
      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));
      await loggedIn.timeout(const Duration(seconds: 2));

      final loggedOut = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.noLogin && !state.isLoading,
      );
      bloc.add(AuthSignOutRequested());
      final state = await loggedOut.timeout(const Duration(seconds: 2));

      expect(state.currentUser, isNull);
      expect(auth.signOutCalls, 1);
      // Left set, the next login would measure time-to-first-balance from the
      // previous session's sign-in.
      expect(
        WalletLoadTimeline.instance.elapsedMsBetween(
          WalletLoadMark.signedIn,
          WalletLoadMark.firstBalance,
        ),
        isNull,
      );
    });

    test('still clears local state when KDF sign-out throws', () async {
      final auth = _FakeAuth()
        ..userToReturn = _user()
        ..signOutError = StateError('kdf did not stop');
      final sdk = _FakeSdk(auth);
      final bloc = AuthBloc(
        sdk,
        _FakeWalletsRepository(),
        _FakeSettingsRepository(),
        _FakeTradingStatusService(),
      );
      addTearDown(bloc.close);

      final loggedIn = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.logIn,
      );
      bloc.add(AuthSignInRequested(wallet: _wallet(), password: 'pw'));
      await loggedIn.timeout(const Duration(seconds: 2));

      final loggedOut = bloc.stream.firstWhere(
        (state) => state.mode == AuthorizeMode.noLogin && !state.isLoading,
      );
      bloc.add(AuthSignOutRequested());
      final state = await loggedOut.timeout(const Duration(seconds: 2));

      // A wallet the user cannot log out of is worse than a noisy log line.
      expect(state.currentUser, isNull);
    });
  });
}

Wallet _wallet({bool isLegacy = false}) => Wallet(
  id: 'wallet-1',
  name: 'Wallet 1',
  config: WalletConfig(
    type: WalletType.hdwallet,
    activatedCoins: const [],
    hasBackup: true,
    seedPhrase: '',
    isLegacyWallet: isLegacy,
  ),
);

KdfUser _user({String name = 'Wallet 1', JsonMap metadata = const {}}) =>
    KdfUser(
      walletId: WalletId.withPubkeyHash(
        name,
        const AuthOptions(derivationMethod: DerivationMethod.hdWallet),
        'pubkey-$name',
      ),
      isBip39Seed: true,
      metadata: metadata,
    );

class _FakeWalletAccess implements WalletAccessService {
  Future<void> Function(KdfUser?)? onObserve;

  @override
  Future<void> observeEngineUser(KdfUser? user) async {
    await onObserve?.call(user);
  }

  @override
  void invalidatePendingOperations() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth implements KomodoDefiLocalAuth {
  final StreamController<KdfUser?> _watcher =
      StreamController<KdfUser?>.broadcast();

  final sessions = AuthSessionTracker();
  KdfUser? _userToReturn;
  KdfUser? get userToReturn => _userToReturn;
  set userToReturn(KdfUser? value) {
    _userToReturn = value;
    sessions.observe(value);
  }

  Future<void> Function()? onRegister;
  Future<void> Function()? onSessionUpdate;
  int sessionUpdates = 0;
  List<AuthenticationState> signInStates = const [];
  bool _inAuthTransition = false;

  @override
  Future<AuthSessionContext> captureSessionContext() async {
    if (_inAuthTransition) throw const AuthSessionChangedException();
    return sessions.current ?? (throw const AuthSessionChangedException());
  }

  @override
  bool isSessionContextCurrent(AuthSessionContext context) =>
      !_inAuthTransition && sessions.isCurrent(context);
  @override
  void ensureSessionContextCurrent(AuthSessionContext context) {
    if (!isSessionContextCurrent(context)) {
      throw const AuthSessionChangedException();
    }
  }

  @override
  Stream<AuthSessionContext?> watchSessionContext() => sessions.changes;
  @override
  Future<KdfUser> updateMetadataForSession(
    AuthSessionContext context,
    Map<String, dynamic> updates,
  ) async {
    ensureSessionContextCurrent(context);
    sessionUpdates++;
    metadataWriteWalletIds.add(userToReturn!.walletId);
    await onSessionUpdate?.call();
    for (final entry in updates.entries) {
      await onSetKeyValue?.call(entry.key, entry.value);
    }
    ensureSessionContextCurrent(context);
    userToReturn = userToReturn!.copyWith(
      metadata: {...userToReturn!.metadata, ...updates},
    );
    return userToReturn!;
  }

  KdfUser? registeredUser;
  Object? errorToThrow;
  Object? signOutError;
  Object? getUsersError;
  int signInCalls = 0;
  int signOutCalls = 0;
  int currentUserReads = 0;
  final List<WalletId> metadataWriteWalletIds = [];
  Future<void> Function(String key, dynamic value)? onSetKeyValue;
  Future<void> Function()? afterMetadataWrite;

  void emitToWatcher(KdfUser? user) {
    userToReturn = user;
    _watcher.add(user);
  }

  @override
  Future<KdfUser> register({
    required String walletName,
    required String password,
    AuthOptions options = const AuthOptions(
      derivationMethod: DerivationMethod.hdWallet,
    ),
    Mnemonic? mnemonic,
    Map<String, dynamic> initialMetadata = const {},
    String? provisioningId,
  }) async {
    if (getUsersError != null) throw getUsersError!;
    if (userToReturn?.walletId.name == walletName) {
      throw AuthException(
        'Wallet already exists',
        type: AuthExceptionType.walletAlreadyExists,
      );
    }
    sessions.invalidate();
    await onRegister?.call();
    return userToReturn = (registeredUser ?? _user()).copyWith(
      metadata: initialMetadata,
    );
  }

  @override
  Future<KdfUser> signIn({
    required String walletName,
    required String password,
    AuthOptions options = const AuthOptions(
      derivationMethod: DerivationMethod.hdWallet,
    ),
  }) async {
    signInCalls++;
    if (errorToThrow != null) throw errorToThrow!;
    return userToReturn ?? _user();
  }

  // Like the SDK, the stream holds an auth transition open until it ends.
  @override
  Stream<AuthenticationState> signInStream({
    required String walletName,
    required String password,
    AuthOptions options = const AuthOptions(
      derivationMethod: DerivationMethod.hdWallet,
    ),
  }) async* {
    sessions.invalidate();
    _inAuthTransition = true;
    try {
      yield* Stream.fromIterable(signInStates);
    } finally {
      _inAuthTransition = false;
      sessions.observe(userToReturn);
    }
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    sessions.invalidate();
    if (signOutError != null) throw signOutError!;
    userToReturn = null;
  }

  @override
  Future<KdfUser?> get currentUser async {
    currentUserReads++;
    return userToReturn;
  }

  @override
  Stream<KdfUser?> watchCurrentUser() => _watcher.stream;

  @override
  Future<List<KdfUser>> getUsers() async {
    if (getUsersError != null) throw getUsersError!;
    return userToReturn == null ? const [] : [userToReturn!];
  }

  @override
  Future<void> setOrRemoveActiveUserKeyValue(
    String key,
    dynamic value, {
    required WalletId expectedWalletId,
  }) async {
    metadataWriteWalletIds.add(expectedWalletId);
    _requireCurrentWallet(expectedWalletId);
    final handler = onSetKeyValue;
    if (handler != null) await handler(key, value);
    _requireCurrentWallet(expectedWalletId);
    final metadata = Map<String, dynamic>.from(userToReturn!.metadata);
    value == null ? metadata.remove(key) : metadata[key] = value;
    userToReturn = userToReturn!.copyWith(metadata: metadata);
    await afterMetadataWrite?.call();
  }

  @override
  Future<void> updateActiveUserKeyValue(
    String key,
    dynamic Function(dynamic currentValue) transform, {
    required WalletId expectedWalletId,
  }) async {
    _requireCurrentWallet(expectedWalletId);
    await setOrRemoveActiveUserKeyValue(
      key,
      transform(userToReturn!.metadata[key]),
      expectedWalletId: expectedWalletId,
    );
  }

  void _requireCurrentWallet(WalletId expectedWalletId) {
    if (userToReturn?.walletId != expectedWalletId) {
      throw const WalletChangedDisconnectException('Wallet changed');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSdk implements KomodoDefiSdk {
  _FakeSdk(this.auth);

  @override
  final KomodoDefiLocalAuth auth;

  @override
  final AssetManager assets = _FakeAssetManager();

  @override
  late final WalletAssetSelection walletAssets = WalletAssetSelection(auth);

  @override
  void connectStreaming() {}

  @override
  Future<void> disconnectStreaming() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWalletsRepository implements WalletsRepository {
  Future<void> Function(Wallet wallet, String password)? onDownload;
  final List<WalletId> downloadWalletIds = [];
  String? nameError;

  @override
  Future<String?> validateWalletNameUniqueness(String name) async => nameError;

  @override
  Future<void> downloadEncryptedWallet(
    Wallet wallet,
    String password, {
    required WalletId expectedWalletId,
    void Function()? ensureAuthorized,
    GuardedDestinationSelector? selectDestination,
  }) async {
    ensureAuthorized?.call();
    downloadWalletIds.add(expectedWalletId);
    await onDownload?.call(wallet, password);
  }

  @override
  void invalidateCache() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAssetManager implements AssetManager {
  @override
  Set<Asset> findAssetsByConfigId(String assetConfigId) => <Asset>{};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<StoredSettings> loadSettings() async => StoredSettings.initial();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTradingStatusService implements TradingStatusService {
  @override
  bool isAssetBlocked(AssetId assetId) => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
