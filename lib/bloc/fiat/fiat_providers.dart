import 'package:http/http.dart' as http;
import 'package:web_dex/bloc/fiat/banxa_fiat_provider.dart';
import 'package:web_dex/bloc/fiat/base_fiat_provider.dart';

/// The providers the Buy page offers.
///
/// `test_live/fiat_provider_health_test.dart` probes this same list against
/// production, so a provider added here is checked there too.
List<BaseFiatProvider> shippedFiatProviders({
  http.Client? client,
  bool? testMode,
}) => [
  // Ramp is left out: the proxy's Ramp host key has been refused
  // (AUTH.ACCESS.INVALID_HOST_API_KEY) since September 2026.
  // TODO(takenagain): add RampFiatProvider() back when its keys work.
  BanxaFiatProvider(client: client, testMode: testMode),
];
