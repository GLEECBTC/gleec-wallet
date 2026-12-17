part of 'seed_backup_gate_test.dart';

void _seedBackupCopyCases() {
  testWidgets(
    'the phrase is copied as a secret and never confirms the backup',
    (tester) async {
      // Phone width: on wider screens the copy message sets a snack bar
      // width, which debug builds reject for the default fixed snack bar.
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final authBloc = _FakeAuthBloc(
        AuthBlocState.loggedIn(_user(hasBackup: false)),
      );
      addTearDown(authBloc.close);
      const controls = MethodChannel('gleec.wallet/device_controls');
      final messenger = tester.binding.defaultBinaryMessenger;
      final secretCalls = <MethodCall>[];
      final plainCopies = <Object?>[];
      messenger.setMockMethodCallHandler(controls, (call) async {
        if (call.method == 'protectFromCapture') return null;
        secretCalls.add(call);
        return call.method == 'copySecret' ? 'copy-id' : 'cleared';
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') plainCopies.add(call.arguments);
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(controls, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await _pumpGate(
        tester,
        authBloc: authBloc,
        configureAuth: (auth) =>
            auth.onReadMnemonic = () async =>
                Mnemonic.plaintext('alpha beta gamma delta'),
      );

      await tester.tap(find.text('reveal'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seed-backup-gate-backup-button')));
      await tester.pumpAndSettle();
      tester
          .widget<PasswordDialogContent>(find.byType(PasswordDialogContent))
          .onSuccess('test-password');
      await tester.pumpAndSettle();
      bool seedSaved() => tester
          .element(find.byType(SeedShow))
          .read<SecuritySettingsBloc>()
          .state
          .isSeedSaved;
      expect(seedSaved(), isFalse);

      await tester.ensureVisible(find.text('Copy seed'));
      await tester.tap(find.text('Copy seed'));
      await tester.pumpAndSettle();

      expect(secretCalls.single.method, 'copySecret');
      expect(secretCalls.single.arguments, {
        'text': 'alpha beta gamma delta',
        'sensitive': true,
        'localOnly': true,
        'expiresAfterMs': 60000,
      });
      expect(plainCopies, isEmpty);
      expect(find.text(LocaleKeys.copiedSecretClearsSoon), findsOneWidget);
      // isSeedSaved only opens the word check.
      expect(seedSaved(), isTrue);
      expect(
        authBloc.addedEvents.whereType<AuthSeedBackupConfirmed>(),
        isEmpty,
      );

      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(secretCalls.map((call) => call.method), [
        'copySecret',
        'clearSecret',
      ]);
      expect(secretCalls.last.arguments, {'token': 'copy-id'});
      expect(
        authBloc.addedEvents.whereType<AuthSeedBackupConfirmed>(),
        isEmpty,
      );
    },
  );
}
