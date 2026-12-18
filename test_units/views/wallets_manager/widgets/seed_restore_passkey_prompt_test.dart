import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/services/wallet_access/wallet_access_types.dart';
import 'package:web_dex/views/wallets_manager/widgets/seed_restore_passkey_prompt.dart';

import '../../../support/legal_onboarding_harness.dart';

void main() {
  setUpAll(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  tearDown(() => Localization.load(const Locale('en')));

  const enrollKey = Key('seed-restore-enroll-passkey');
  const skipKey = Key('seed-restore-skip-passkey');

  testWidgets(
    'restore passkey cancellation allows retry or skip at 200% text',
    (tester) async {
      final enrollment = Completer<bool>();
      var closes = 0;
      var attempts = 0;
      await LegalFormHarness().pump(
        tester,
        SeedRestorePasskeyPrompt(
          onEnroll: () {
            attempts++;
            return enrollment.future;
          },
          onClose: () => closes++,
        ),
        size: const Size(320, 568),
        textScale: 2,
      );
      final enroll = find.byKey(enrollKey);
      final skip = find.byKey(skipKey);
      await tester.ensureVisible(enroll);
      await tester.tap(enroll);
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(tester.widget<UiPrimaryButton>(enroll).onPressed, isNull);
      expect(tester.widget<TextButton>(skip).onPressed, isNull);

      enrollment.completeError(
        const WalletAccessException(WalletAccessFailure.canceled),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Passkey setup was canceled. You can try again or skip.'),
        findsOneWidget,
      );
      expect(tester.widget<UiPrimaryButton>(enroll).onPressed, isNotNull);
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      expect(closes, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('successful passkey setup finishes the restore flow', (
    tester,
  ) async {
    var closes = 0;
    await LegalFormHarness().pump(
      tester,
      SeedRestorePasskeyPrompt(
        onEnroll: () async => true,
        onClose: () => closes++,
      ),
    );
    await tester.tap(find.byKey(enrollKey));
    await tester.pumpAndSettle();
    expect(closes, 1);
  });
}
