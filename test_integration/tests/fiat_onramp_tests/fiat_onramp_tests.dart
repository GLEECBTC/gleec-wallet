// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:web_dex/bloc/fiat/fiat_providers.dart';
import 'package:web_dex/main.dart' as app;

import '../../common/report_failure.dart';
import '../../helpers/accept_alpha_warning.dart';
import '../../helpers/restore_wallet.dart';
import 'form_tests.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final shipped = {
    for (final provider in shippedFiatProviders()) provider.getProviderId(),
  };
  // Banxa refuses the fiat-ramps proxy's key (#3559), so this cannot pass
  // until the proxy has new credentials. The deferral lapses on its date and
  // the test runs again. The open-ended `skip: true` written for the 0.10.0
  // release exception outlived it and kept the outage out of every check
  // until a tester found it on 16 December 2026. Re-date it only in a
  // reviewed change, and only while test_live/fiat_provider_health_test.dart
  // still fails.
  fiatOnRampWidgetTests(
    skip:
        !shipped.contains('Banxa') ||
        _deferredUntil(DateTime.utc(2026, 12, 23)),
  );
  // Ramp runs again as soon as shippedFiatProviders offers it. Its standalone
  // target, ramp_onramp_tests.dart, checks the provider before that.
  fiatOnRampWidgetTests(provider: 'Ramp', skip: !shipped.contains('Ramp'));
}

/// Whether a deferral that lapses at [until] is still in force.
bool _deferredUntil(DateTime until) => DateTime.now().toUtc().isBefore(until);

void fiatOnRampWidgetTests({
  String provider = 'Banxa',
  bool submitOrder = false,
  bool skip = false,
  int retryLimit = 0,
  Duration timeout = const Duration(minutes: 10),
}) {
  return testWidgets(
    '$provider on-ramp ${submitOrder ? 'checkout launch' : 'quotes and selection'}'
    '${skip ? ' (deferred)' : ''}',
    (WidgetTester tester) async {
      tester.testTextInput.register();
      await app.main();
      await tester.pumpAndSettle();
      await acceptAlphaWarning(tester);
      await restoreWalletToTest(tester);
      await reportingFailure(
        IntegrationTestWidgetsFlutterBinding.instance,
        '${provider.toLowerCase()}_onramp',
        () => testFiatFormInputs(
          tester,
          provider: provider,
          submitOrder: submitOrder,
        ),
      );

      print('END $provider on-ramp TESTS');
    },
    semanticsEnabled: false,
    skip: skip,
    retry: retryLimit,
    timeout: Timeout(timeout),
  );
}
