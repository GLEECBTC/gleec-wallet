part of 'wallet_access_service_test.dart';

/// A protected creation hands its password to the save offer that follows,
/// so the device owner is asked once. Whatever could have made that password
/// stale sends the offer back to reading the vault, as before.
void _passwordHandoffCases() {
  group('the save offer after creating a wallet', () {
    late _Harness h;
    setUp(() {
      h = _Harness();
      h.backend.deviceAuthentication = true;
    });
    tearDown(() => h.dispose());

    Future<KdfUser> create() => h.service.createWallet(initialMetadata: {});
    String generated() => h.auth.registrations.single.password;
    Future<PasswordManagerOutcome> save(KdfUser user, {String? password}) => h
        .service
        .saveToPasswordManager(walletId: user.walletId, password: password);

    /// How often the vault was read for one save offer.
    Future<int> readsToSave(KdfUser user) async {
      final reads = h.backend.reads;
      await save(user);
      return h.backend.reads - reads;
    }

    WalletAccessRecord recordOf(KdfUser user) => WalletAccessRecord.fromJson(
      Map<String, dynamic>.from(
        h.storedRecords[WalletAccessService.entryId(user)] as Map,
      ),
    );

    test('saves the created password without reading the vault', () async {
      final user = await create();
      final verified = h.auth.verifiedWallets.length;
      expect(await readsToSave(user), 0);
      expect(h.backend.savedPasswords, [generated()]);
      // The engine still confirms the password before it is offered.
      expect(h.auth.verifiedWallets.length, verified + 1);
      expect(recordOf(user).manager, PasswordManagerOutcome.unknown);
      expect(h.service.isPasswordManagerPending, isFalse);
    });

    test('still lets the engine refuse the password', () async {
      final user = await create();
      h.auth.verificationError = AuthException(
        'Incorrect password',
        type: AuthExceptionType.incorrectPassword,
      );
      final reads = h.backend.reads;
      await expectLater(
        save(user),
        _authFails(AuthExceptionType.incorrectPassword),
      );
      expect(h.backend.reads, reads);
      expect(h.backend.savedPasswords, isEmpty);
    });

    test('is used once: the next offer reads the vault', () async {
      final user = await create();
      expect(await readsToSave(user), 0);
      expect(await readsToSave(user), 1);
      expect(h.backend.readReasons.last, 'Save wallet password');
      expect(h.backend.lastReadProtected, isTrue);
      expect(h.backend.savedPasswords, [generated(), generated()]);
    });

    test('is still there just before its minute is up', () async {
      final user = await create();
      h.monotonic += const Duration(seconds: 59);
      expect(await readsToSave(user), 0);
    });

    final fallbacks = <String, Future<void> Function(KdfUser user)>{
      'its minute has passed': (_) async {
        h.monotonic += const Duration(seconds: 61);
      },
      'a lock and unlock': (_) async {
        h.service.lockWalletSession();
        expect(await h.service.unlockCurrent(), isTrue);
      },
      'the app lock alone and an unlock': (_) async {
        h.coordinator.lock();
        expect(await h.service.unlockCurrent(), isTrue);
      },
      'the app was left and resumed': (_) async {
        h.coordinator.inactive();
        h.coordinator.resume();
      },
      'pending operations were withdrawn': (_) async {
        h.service.invalidatePendingOperations();
      },
      'a sign-out and sign-in': (user) async {
        await h.service.signOut();
        await h.service.observeEngineUser(null);
        h.auth.active = null;
        expect(await h.service.signInManaged(user.wallet), user);
      },
      'device protection was written again': (user) async {
        await h.service.enrollDevice(
          walletId: user.walletId,
          password: generated(),
        );
      },
    };
    for (final MapEntry(key: name, value: interrupt) in fallbacks.entries) {
      test('reads the vault once after $name', () async {
        final user = await create();
        await interrupt(user);
        expect(await readsToSave(user), 1);
        expect(h.backend.readReasons.last, 'Save wallet password');
        expect(h.backend.lastReadProtected, isTrue);
        expect(h.backend.savedPasswords, [generated()]);
      });
    }

    test('a changed password is read, never the created one', () async {
      final user = await create();
      await h.service.changePassword(
        walletId: user.walletId,
        newPassword: _replacement,
      );
      expect(await readsToSave(user), 1);
      expect(h.backend.savedPasswords, [_replacement]);
    });

    test('an offer given the password uses that and drops it', () async {
      final user = await create();
      final reads = h.backend.reads;
      await save(user, password: generated());
      expect(h.backend.reads, reads);
      expect(await readsToSave(user), 1);
      expect(h.backend.savedPasswords, [generated(), generated()]);
    });

    test('a vault that cannot save drops it unused', () async {
      final user = await create();
      h.backend.passwordSave = false;
      final reads = h.backend.reads;
      expect(await save(user), PasswordManagerOutcome.unavailable);
      expect(h.backend.reads, reads);
      expect(h.backend.savedPasswords, isEmpty);
      h.backend.passwordSave = true;
      expect(await readsToSave(user), 1);
    });

    test('a resumed creation hands over the password it resumed', () async {
      h.auth.failCreationOnce = true;
      await expectLater(create(), throwsStateError);
      await h.restart();
      final user = await create();
      expect(await readsToSave(user), 0);
      expect(h.backend.savedPasswords, [h.auth.registrations.last.password]);
    });

    test('declined protection reads the unattended copy as before', () async {
      h.backend.readbackFailure = WalletAccessFailure.canceled;
      h.backend.promptedDelete = true;
      final user = await create();
      expect((await h.service.status()).requiresAuthentication, isFalse);
      expect(await readsToSave(user), 1);
      expect(h.backend.lastReadProtected, isFalse);
      expect(h.backend.savedPasswords, [generated()]);
    });

    test('without device unlock it reads the unattended copy', () async {
      h.backend.deviceAuthentication = false;
      final user = await create();
      expect(await readsToSave(user), 1);
      expect(h.backend.lastReadProtected, isFalse);
      expect(h.backend.savedPasswords, [generated()]);
    });
  });
}
