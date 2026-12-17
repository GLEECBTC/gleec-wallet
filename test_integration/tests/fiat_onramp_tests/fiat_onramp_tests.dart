// ignore_for_file: avoid_print

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/main.dart' as app;

import '../../common/report_failure.dart';
import '../../common/widget_tester_action_extensions.dart';
import '../../helpers/accept_alpha_warning.dart';
import '../../helpers/restore_wallet.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Buy opens the on-ramp, which prices the purchase or says why not',
    (WidgetTester tester) async {
      tester.testTextInput.register();
      await app.main();
      await tester.pumpAndSettle();
      await acceptAlphaWarning(tester);
      await restoreWalletToTest(tester);
      await reportingFailure(
        IntegrationTestWidgetsFlutterBinding.instance,
        'fiat_onramp',
        () => testBuyPage(tester),
      );

      print('END fiat on-ramp TESTS');
    },
    semanticsEnabled: false,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

/// Opens Buy, waits for the on-ramp to settle, and switches to Sell and
/// back. While the proxy has no working provider the on-ramp settles on why
/// it can't sell, which passes too: a stricter check needs a live provider.
Future<void> testBuyPage(WidgetTester tester) async {
  final view = find.byKey(const Key('fiat-onramp-view'));

  await tester.tapAndPump(find.byKey(const Key('main-menu-fiat')));
  expect(view, findsOneWidget, reason: 'Buy shows the on-ramp');

  print('Buy settled on ${await _settled(tester)}');

  await tester.tapAndPump(find.byKey(const Key('fiat-sell-tab')));
  expect(find.text(LocaleKeys.comingSoon.tr()), findsOneWidget);
  await tester.tapAndPump(find.byKey(const Key('fiat-buy-tab')));
  expect(view, findsOneWidget, reason: 'Buy shows the on-ramp again');
}

/// What the on-ramp settled on, once it stopped loading.
Future<String> _settled(WidgetTester tester) async {
  final outcomes = {
    'an offer': find.textContaining(
      LocaleKeys.fiatOnrampContinueWith.tr(args: ['']).trim(),
    ),
    'a failure, with a retry': find.text(LocaleKeys.tryAgain.tr()),
  };
  final deadline = DateTime.now().add(const Duration(seconds: 60));
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
    for (final MapEntry(key: outcome, value: finder) in outcomes.entries) {
      if (tester.any(finder)) return outcome;
    }
  }
  throw TestFailure(
    'Buy neither priced the purchase nor said why not within 60 s.',
  );
}
