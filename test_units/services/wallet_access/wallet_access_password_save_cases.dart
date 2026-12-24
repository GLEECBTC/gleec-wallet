part of 'wallet_access_service_test.dart';

void _passwordSaveCases() {
  group('saving the wallet password to a password manager', () {
    late _Harness h;
    setUp(() {
      h = _Harness();
      h.backend.deviceAuthentication = true;
    });
    tearDown(() => h.dispose());

    Future<void> journalManager(PasswordManagerOutcome manager) =>
        h.storage.write(_recordsKey, {
          _entry: h.record.copyWith(manager: manager).toJson(),
        });

    test('reads a protected password once, behind the owner check', () async {
      final user = await h.install();
      final reads = h.backend.reads;
      final verified = h.auth.verifiedWallets.length;
      final outcome = await h.service.saveToPasswordManager(
        walletId: user.walletId,
      );
      expect(outcome, PasswordManagerOutcome.unknown);
      expect(h.backend.reads, reads + 1);
      expect(h.backend.readReasons.last, 'Save wallet password');
      expect(h.backend.lastReadProtected, isTrue);
      expect(h.backend.savedPasswords, [_password]);
      expect(h.auth.verifiedWallets.length, verified + 1);
      expect(h.record.manager, PasswordManagerOutcome.unknown);
    });

    test('reads an unprotected password once, with no owner check', () async {
      final user = await h.install(protected: false);
      final reads = h.backend.reads;
      await h.service.saveToPasswordManager(walletId: user.walletId);
      expect(h.backend.reads, reads + 1);
      expect(h.backend.lastReadProtected, isFalse);
      expect(h.backend.savedPasswords, [_password]);
    });

    for (final given in [false, true]) {
      test('a vault that cannot save is neither read nor asked to, '
          'password given=$given', () async {
        final user = await h.install();
        await journalManager(PasswordManagerOutcome.offered);
        h.backend.passwordSave = false;
        final reads = h.backend.reads;
        final verified = h.auth.verifiedWallets.length;
        final outcome = await h.service.saveToPasswordManager(
          walletId: user.walletId,
          password: given ? _password : null,
        );
        expect(outcome, PasswordManagerOutcome.unavailable);
        expect(h.backend.reads, reads);
        expect(h.backend.savedPasswords, isEmpty);
        expect(h.auth.verifiedWallets.length, verified);
        // Journaled the way an unavailable save always was.
        expect(h.record.manager, PasswordManagerOutcome.unavailable);
        expect(h.service.isPasswordManagerPending, isFalse);
        expect(h.coordinator.state.isLocked, isFalse);
      });
    }

    test('the service reports what the vault can save', () async {
      expect((await h.service.capabilities()).passwordSave, isTrue);
      h.backend.passwordSave = false;
      expect((await h.service.capabilities()).passwordSave, isFalse);
    });

    test(
      'a vault that cannot report what it can do is tried as before',
      () async {
        final user = await h.install();
        h.backend.failCapabilities = true;
        final reads = h.backend.reads;
        final outcome = await h.service.saveToPasswordManager(
          walletId: user.walletId,
        );
        expect(outcome, PasswordManagerOutcome.unknown);
        expect(h.backend.reads, reads + 1);
        expect(h.backend.savedPasswords, [_password]);
      },
    );
  });
}
