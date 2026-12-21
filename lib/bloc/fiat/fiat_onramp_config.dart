import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:web_dex/app_config/package_information.dart';
import 'package:web_dex/bloc/fiat/stored_fiat_orders.dart';
import 'package:web_dex/services/storage/base_storage.dart';

/// The proxy that holds the on-ramp providers' keys.
const fiatRampsUrl = 'https://fiat-ramps.gleec.com';

/// A proxy to use instead, such as a local one while developing:
/// `--dart-define=FIAT_RAMPS_URL=http://localhost:8787`. Release builds
/// ignore it.
const _fiatRampsUrlOverride = String.fromEnvironment('FIAT_RAMPS_URL');

/// Buy's purchases, priced by [shippedFiatProviders]. The app keeps one for
/// as long as it runs: it follows the orders of the wallet signed in to
/// [sdk], kept in [storage], whatever page is open.
FiatOnrampRepository createFiatOnrampRepository({
  required KomodoDefiSdk sdk,
  required BaseStorage storage,
}) => FiatOnrampRepository(
  providers: shippedFiatProviders(),
  orderStore: StoredFiatOrders(storage),
  // Orders are kept under the wallet's name, which the app keeps unique and
  // which does not change. Its compound id would not do: it gains the
  // wallet's pubkey hash only once the SDK can read it.
  walletKeys: sdk.auth.watchCurrentUser().map((user) => user?.walletId.name),
);

/// The providers Buy offers, reached through the proxy. [testMode] picks the
/// providers' test environments, as debug builds do; [httpClient] carries
/// their requests.
List<FiatOnrampProvider> shippedFiatProviders({
  bool testMode = kDebugMode,
  http.Client? httpClient,
}) => [
  TransakFiatProvider(
    proxy: FiatOnrampProxyConfig(
      baseUrl: fiatRampsBaseUrl(
        override: _fiatRampsUrlOverride,
        isRelease: kReleaseMode,
      ),
      testMode: testMode,
    ),
    referrerDomain: fiatReferrerDomain(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
      pageHost: kIsWeb ? Uri.base.host : null,
      packageName: packageInformation.packageName,
    ),
    httpClient: httpClient,
  ),
];

/// The proxy's address: [override] when it is set and the build is not a
/// release, or else Gleec's proxy.
Uri fiatRampsBaseUrl({required String override, required bool isRelease}) =>
    Uri.parse(!isRelease && override.isNotEmpty ? override : fiatRampsUrl);

/// Where the purchase starts, as providers want it: the page's host on the
/// web, the app's package name on iOS and Android, and Gleec's web domain
/// on desktop, which has neither.
String fiatReferrerDomain({
  required bool isWeb,
  required TargetPlatform platform,
  String? pageHost,
  String? packageName,
}) {
  if (isWeb && pageHost != null && pageHost.isNotEmpty) return pageHost;
  final isMobile =
      platform == TargetPlatform.iOS || platform == TargetPlatform.android;
  if (!isWeb && isMobile && packageName != null && packageName.isNotEmpty) {
    return packageName;
  }
  return 'dex.gleec.com';
}

/// The asset Buy offers first: Bitcoin, when the wallet supports it.
AssetId? fiatDefaultAsset(KomodoDefiSdk sdk) =>
    sdk.assets.findAssetsByConfigId('BTC-segwit').firstOrNull?.id;
