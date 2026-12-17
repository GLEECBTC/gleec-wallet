import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_local_auth/komodo_defi_local_auth.dart';
import 'package:komodo_defi_local_auth/src/auth/auth_session.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/analytics/analytics_bloc.dart';
import 'package:web_dex/bloc/analytics/analytics_event.dart';
import 'package:web_dex/bloc/analytics/analytics_state.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/security_settings/security_settings_bloc.dart';
import 'package:web_dex/common/screen.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/model/wallet.dart';
import 'package:web_dex/shared/seed_backup/seed_backup_policy.dart';
import 'package:web_dex/services/wallet_access/wallet_access_service.dart';
import 'package:web_dex/services/wallet_access/unlock_coordinator.dart';
import 'package:web_dex/services/wallet_access/wallet_operation_gate.dart';
import 'package:web_dex/views/common/seed_backup_gate/seed_backup_gate.dart';
import 'package:web_dex/views/common/wallet_password_dialog/password_dialog_content.dart';
import 'package:web_dex/views/settings/widgets/security_settings/seed_settings/seed_show.dart';

part 'seed_backup_gate_copy_cases.dart';
part 'seed_backup_gate_lifecycle_cases.dart';

class _EmptyAssetLoader extends AssetLoader {
  const _EmptyAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {
    LocaleKeys.seedPhraseShowingShowPhrase: 'Show my seed phrase',
    LocaleKeys.seedPhraseShowingCopySeed: 'Copy seed',
  };
}

class _FakeAuthBloc extends Cubit<AuthBlocState> implements AuthBloc {
  _FakeAuthBloc(super.initialState);

  final List<AuthBlocEvent> addedEvents = [];

  void updateUser(KdfUser user) => emit(AuthBlocState.loggedIn(user));

  @override
  void add(AuthBlocEvent event) => addedEvents.add(event);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAnalyticsBloc extends Cubit<AnalyticsState>
    implements AnalyticsBloc {
  _FakeAnalyticsBloc() : super(AnalyticsState.initial());

  @override
  void add(AnalyticsEvent event) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth implements KomodoDefiLocalAuth {
  _FakeAuth(this.bloc) {
    sessions.observe(bloc.state.currentUser);
    subscription = bloc.stream.listen(
      (state) => sessions.observe(state.currentUser),
    );
    addTearDown(subscription.cancel);
    addTearDown(sessions.dispose);
  }
  final _FakeAuthBloc bloc;
  final sessions = AuthSessionTracker();
  late final StreamSubscription<AuthBlocState> subscription;
  @override
  Future<AuthSessionContext> captureSessionContext() async {
    sessions.observe(bloc.state.currentUser);
    return sessions.current ?? (throw const AuthSessionChangedException());
  }

  @override
  bool isSessionContextCurrent(AuthSessionContext context) =>
      sessions.isCurrent(context);

  @override
  void ensureSessionContextCurrent(AuthSessionContext context) {
    if (!isSessionContextCurrent(context)) {
      throw const AuthSessionChangedException();
    }
  }

  @override
  Stream<AuthSessionContext?> watchSessionContext() => sessions.changes;
  @override
  Future<KdfUser?> get currentUser async => bloc.state.currentUser;
  Future<Mnemonic> Function()? onReadMnemonic;
  Future<void>? beforeMnemonicDispatch;
  int mnemonicCalls = 0;
  int mnemonicDispatches = 0;
  @override
  Future<Mnemonic> getMnemonicPlainText(String password) async {
    mnemonicCalls++;
    await beforeMnemonicDispatch;
    RpcDispatchGuard.ensureCurrent('get_mnemonic');
    mnemonicDispatches++;
    return onReadMnemonic?.call() ??
        Mnemonic.plaintext('single-token-test-seed');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CustomSeedValidator extends MnemonicValidator {
  @override
  bool validateBip39(String input) => false;
}

class _FakeSdk implements KomodoDefiSdk {
  _FakeSdk(_FakeAuthBloc bloc) : auth = _FakeAuth(bloc);
  @override
  final KomodoDefiLocalAuth auth;

  @override
  final MnemonicValidator mnemonicValidator = _CustomSeedValidator();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

KdfUser _user({
  required bool hasBackup,
  String? recoveryEvidence,
  String provenance = 'generated',
  String pubkeyHash = 'first-wallet-pubkey-hash',
}) => KdfUser(
  walletId: WalletId.withPubkeyHash(
    'gate-wallet',
    const AuthOptions(derivationMethod: DerivationMethod.hdWallet),
    pubkeyHash,
  ),
  isBip39Seed: true,
  metadata: {
    'type': 'hdwallet',
    'has_backup': hasBackup,
    if (recoveryEvidence != null) 'recovery_evidence': recoveryEvidence,
    'wallet_provenance': provenance,
  },
);

/// Pumps a button that runs the gate and records what it returned.
Future<List<bool>> _pumpGate(
  WidgetTester tester, {
  required _FakeAuthBloc authBloc,
  void Function(_FakeAuth)? configureAuth,
  _Access? access,
}) async {
  final previousScreenSize = Size(screenWidth, screenHeight);
  final results = <bool>[];
  final analyticsBloc = _FakeAnalyticsBloc();
  final sdk = _FakeSdk(authBloc);
  configureAuth?.call(sdk.auth as _FakeAuth);
  addTearDown(analyticsBloc.close);

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const _EmptyAssetLoader(),
      child: Builder(
        builder: (context) => MultiRepositoryProvider(
          providers: [
            RepositoryProvider<KomodoDefiSdk>.value(value: sdk),
            if (access != null)
              RepositoryProvider<WalletAccessService>.value(value: access),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<AnalyticsBloc>.value(value: analyticsBloc),
            ],
            child: MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (inner) {
                    updateScreenType(inner);
                    return ElevatedButton(
                      onPressed: () async {
                        results.add(
                          await ensureSeedBackedUp(
                            inner,
                            reason: SeedBackupGateReason.receiveAddress,
                          ),
                        );
                      },
                      child: const Text('reveal'),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  addTearDown(() async {
    // Paused lifecycle disables scheduled frames. Resume before rebuilding the
    // restoration widget, otherwise updateScreenType never runs and later
    // tests inherit this dialog's tablet/desktop globals.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: previousScreenSize),
        child: Builder(
          builder: (context) {
            updateScreenType(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });
  return results;
}

void testSeedBackupGate() {
  group('seed backup gate', () {
    // The analyzer only recognizes test/, not this CI test_units/ suite.
    // ignore: invalid_use_of_visible_for_testing_member
    setUp(resetSeedBackupAcknowledgements);
    // ignore: invalid_use_of_visible_for_testing_member
    tearDown(resetSeedBackupAcknowledgements);

    testWidgets('a backed-up wallet is revealed without any prompt', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(
          _user(hasBackup: true, recoveryEvidence: 'phraseConfirmed'),
        ),
      );
      addTearDown(authBloc.close);

      final results = await _pumpGate(tester, authBloc: authBloc);
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('seed-backup-gate-notice')), findsNothing);
      expect(results, [true]);
    });

    testWidgets('an un-backed-up wallet is stopped by the notice', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);

      await _pumpGate(tester, authBloc: authBloc);
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('seed-backup-gate-notice')), findsOneWidget);
    });

    testWidgets(
      'continue-anyway reveals, and does not re-prompt this session',
      (tester) async {
        final authBloc = _FakeAuthBloc(
          AuthBlocState.loggedIn(_user(hasBackup: false)),
        );
        addTearDown(authBloc.close);

        final results = await _pumpGate(tester, authBloc: authBloc);

        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('seed-backup-gate-continue-button')),
        );
        await tester.pumpAndSettle();
        expect(results, [true]);

        // Second reveal in the same session must go straight through.
        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('seed-backup-gate-notice')), findsNothing);
        expect(results, [true, true]);
      },
    );

    testWidgets(
      'a new wallet with the same name needs its own acknowledgement',
      (tester) async {
        final authBloc = _FakeAuthBloc(
          AuthBlocState.loggedIn(_user(hasBackup: false)),
        );
        addTearDown(authBloc.close);
        final results = await _pumpGate(tester, authBloc: authBloc);

        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('seed-backup-gate-continue-button')),
        );
        await tester.pumpAndSettle();
        expect(results, [true]);

        authBloc.updateUser(
          _user(hasBackup: false, pubkeyHash: 'replacement-wallet-pubkey-hash'),
        );
        await tester.pump();
        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('seed-backup-gate-notice')),
          findsOneWidget,
        );
        expect(results, [true]);
      },
    );

    testWidgets(
      'a wallet change while the notice is open declines the reveal',
      (tester) async {
        final authBloc = _FakeAuthBloc(
          AuthBlocState.loggedIn(_user(hasBackup: false)),
        );
        addTearDown(authBloc.close);
        final results = await _pumpGate(tester, authBloc: authBloc);

        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        authBloc.updateUser(
          _user(hasBackup: false, pubkeyHash: 'replacement-wallet-pubkey-hash'),
        );
        await tester.pumpAndSettle();

        expect(results, [false]);
        expect(find.byKey(const Key('seed-backup-gate-notice')), findsNothing);
        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('seed-backup-gate-notice')),
          findsOneWidget,
        );
      },
    );

    testWidgets('a wallet change closes an in-progress seed backup', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);
      const controls = MethodChannel('gleec.wallet/device_controls');
      final captureProtection = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(controls, (
        call,
      ) async {
        if (call.method == 'protectFromCapture') {
          captureProtection.add((call.arguments as Map)['on']);
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          controls,
          null,
        ),
      );
      final results = await _pumpGate(tester, authBloc: authBloc);

      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seed-backup-gate-backup-button')));
      await tester.pumpAndSettle();
      tester
          .widget<PasswordDialogContent>(find.byType(PasswordDialogContent))
          .onSuccess('test-password');
      await tester.pumpAndSettle();
      expect(find.byType(SeedShow), findsOneWidget);
      // The phrase keeps its Copy button, and the screen is kept out of
      // captures where the platform allows it.
      expect(find.text('Copy seed'), findsOneWidget);
      expect(captureProtection, [true]);

      authBloc.updateUser(
        _user(hasBackup: false, pubkeyHash: 'replacement-wallet-pubkey-hash'),
      );
      await tester.pumpAndSettle();

      expect(results, [false]);
      expect(find.byType(SeedShow), findsNothing);
      expect(captureProtection, [true, false]);
      expect(
        authBloc.addedEvents.whereType<AuthSeedBackupConfirmed>(),
        isEmpty,
      );
    });

    testWidgets(
      'a legacy backup flag still receives the dismissible reminder',
      (tester) async {
        final authBloc = _FakeAuthBloc(
          AuthBlocState.loggedIn(_user(hasBackup: true)),
        );
        addTearDown(authBloc.close);
        final results = await _pumpGate(tester, authBloc: authBloc);
        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('seed-backup-gate-notice')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('seed-backup-gate-continue-button')),
        );
        await tester.pumpAndSettle();
        expect(results, [true]);
      },
    );

    _seedBackupLifecycleCases();
    _seedBackupCopyCases();

    testWidgets('a late mnemonic cannot reopen after backgrounding', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final phrase = Completer<Mnemonic>();
      final results = await _pumpGate(
        tester,
        authBloc: authBloc,
        configureAuth: (auth) {
          auth.onReadMnemonic = () => phrase.future;
        },
      );
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seed-backup-gate-backup-button')));
      await tester.pumpAndSettle();
      tester
          .widget<PasswordDialogContent>(find.byType(PasswordDialogContent))
          .onSuccess('test-password');
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      phrase.complete(Mnemonic.plaintext('single-token-test-seed'));
      await tester.pumpAndSettle();
      expect(find.byType(SeedShow), findsNothing);
      // Back on the notice, which says why the phrase never appeared.
      expect(find.byKey(_interrupted), findsOneWidget);
      expect(results, isEmpty);
    });

    for (final interruption in ['lock', 'pause', 'wallet switch']) {
      for (final boundary in ['before dispatch', 'late result']) {
        testWidgets('rejects $interruption at mnemonic $boundary', (
          tester,
        ) async {
          final user = _user(hasBackup: false);
          final authBloc = _FakeAuthBloc(AuthBlocState.loggedIn(user));
          final access = _Access(user.walletId);
          final delay = Completer<void>();
          final phrase = Completer<Mnemonic>();
          late _FakeAuth auth;
          addTearDown(authBloc.close);
          addTearDown(access.unlockCoordinator.dispose);
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          addTearDown(
            () => tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            ),
          );
          final results = await _pumpGate(
            tester,
            authBloc: authBloc,
            access: access,
            configureAuth: (value) {
              auth = value;
              if (boundary == 'before dispatch') {
                auth.beforeMnemonicDispatch = delay.future;
              } else {
                auth.onReadMnemonic = () => phrase.future;
              }
            },
          );
          await tester.tap(find.text('reveal'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('seed-backup-gate-backup-button')),
          );
          await tester.pumpAndSettle();
          tester
              .widget<PasswordDialogContent>(find.byType(PasswordDialogContent))
              .onSuccess('test-password');
          await tester.pumpAndSettle();
          expect(auth.mnemonicCalls, 1);
          expect(access.captures, 1);
          if (interruption == 'lock') {
            access.unlockCoordinator.lock();
          } else if (interruption == 'pause') {
            access.unlockCoordinator.background();
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.paused,
            );
          } else {
            authBloc.updateUser(
              _user(hasBackup: false, pubkeyHash: 'replacement-hash'),
            );
            access.unlockCoordinator.attachWallet(
              'replacement',
              requiresAuthentication: true,
              authenticated: true,
            );
          }
          if (boundary == 'before dispatch') {
            delay.complete();
          } else {
            phrase.complete(Mnemonic.plaintext('single-token-test-seed'));
          }
          await tester.pumpAndSettle();
          expect(
            auth.mnemonicDispatches,
            boundary == 'before dispatch' ? 0 : 1,
          );
          expect(find.byType(SeedShow), findsNothing);
          if (interruption == 'wallet switch') {
            // Another wallet's gate has nothing left to say.
            expect(results, [false]);
          } else {
            expect(find.byKey(_interrupted), findsOneWidget);
            expect(
              find.text(
                interruption == 'lock'
                    ? 'authRecoveryHiddenLocked'
                    : 'authRecoveryHiddenLeftApp',
              ),
              findsOneWidget,
            );
            expect(results, isEmpty);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('acknowledging never marks the seed as backed up', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);

      await _pumpGate(tester, authBloc: authBloc);
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('seed-backup-gate-continue-button')),
      );
      await tester.pumpAndSettle();

      // The banner, the menu indicator and the settings label all read
      // recovery evidence as proof the user holds their words. Acknowledging is not
      // that proof, so it must not dispatch a backup confirmation.
      expect(
        authBloc.addedEvents.whereType<AuthSeedBackupConfirmed>(),
        isEmpty,
      );
    });

    testWidgets('restore-instead declines the reveal and signs out', (
      tester,
    ) async {
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);

      final results = await _pumpGate(tester, authBloc: authBloc);
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('seed-backup-gate-import-instead-button')),
      );
      await tester.pumpAndSettle();

      // Declines the address...
      expect(results, [false]);
      // ...and clears the way to actually restore, which is impossible while
      // signed into another wallet.
      expect(
        authBloc.addedEvents.whereType<AuthSignOutRequested>(),
        hasLength(1),
      );
    });

    testWidgets('an imported wallet gets no restore-instead escape hatch', (
      tester,
    ) async {
      // That branch exists to catch someone who meant to restore and was
      // routed into creating. It makes no sense once they did import.
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false, provenance: 'imported')),
      );
      addTearDown(authBloc.close);

      await _pumpGate(tester, authBloc: authBloc);
      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('seed-backup-gate-notice')), findsOneWidget);
      expect(
        find.byKey(const Key('seed-backup-gate-import-instead-button')),
        findsNothing,
      );
    });

    testWidgets(
      'mobile custom-seed backup can exit without revealing an address',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final authBloc = _FakeAuthBloc(
          AuthBlocState.loggedIn(
            _user(hasBackup: false, provenance: 'imported'),
          ),
        );
        addTearDown(authBloc.close);

        final results = await _pumpGate(tester, authBloc: authBloc);
        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('seed-backup-gate-backup-button')),
        );
        await tester.pumpAndSettle();

        // Password verification is outside this navigation regression.
        tester
            .widget<PasswordDialogContent>(find.byType(PasswordDialogContent))
            .onSuccess('test-password');
        await tester.pumpAndSettle();

        expect(isMobile, isTrue);
        expect(find.byType(SeedShow), findsOneWidget);
        expect(find.text('Show my seed phrase'), findsOneWidget);
        expect(find.text('Copy seed'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('back-button')), findsOneWidget);
        await tester.tap(find.byKey(const Key('back-button')));
        await tester.pumpAndSettle();

        expect(results, [false]);
        expect(find.byType(SeedShow), findsNothing);
        expect(
          authBloc.addedEvents.whereType<AuthSeedBackupConfirmed>(),
          isEmpty,
        );

        await tester.tap(find.text('reveal'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('seed-backup-gate-notice')),
          findsOneWidget,
        );
      },
    );
  });
}

class _Access extends Fake implements WalletAccessService {
  @override
  bool get isPasswordManagerPending => false;
  _Access(this.walletId) {
    unlockCoordinator.attachWallet(
      'guarded-entry',
      requiresAuthentication: true,
      authenticated: true,
    );
  }
  final WalletId walletId;
  int captures = 0;
  @override
  final unlockCoordinator = WalletUnlockCoordinator(
    operationGate: WalletOperationGate(),
  );
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<WalletAccessStatus> status({WalletId? walletId}) async =>
      const WalletAccessStatus(
        entryId: 'guarded-entry',
        protection: CredentialProtection.authenticationBound,
        hasManagedCredential: true,
        requiresAuthentication: true,
      );
  @override
  Future<WalletAccessStatus> statusForWallet(Wallet wallet) => status();
  @override
  void Function() captureSensitiveOperation(WalletId walletId) {
    expectSync(walletId, this.walletId);
    captures++;
    return unlockCoordinator.operationGate.capture().ensureCurrent;
  }
}
