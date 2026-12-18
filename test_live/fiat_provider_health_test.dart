/// Live check of the Buy page's providers through the production proxy.
///
/// The unit gate never reaches the network, and the proxy relays a
/// provider's refusal inside an HTTP 200, so a status-code uptime check stays
/// green while Buy is down. This check reads the replies with the providers
/// the app ships, in the production mode release builds use, and fails
/// unless each one lists currencies, sells this wallet's Bitcoin and
/// Litecoin, and prices real amounts.
///
/// It is not part of `test_units/main.dart` because it depends on third
/// parties and on keys held outside this repository.
/// `.github/workflows/fiat-provider-health.yml` runs it daily and on pull
/// requests to `main`. Run it by hand, once the build has generated the
/// coins config, with:
///
///     flutter test test_live/fiat_provider_health_test.dart
///
/// It only reads catalogues and prices; it never opens an order.
library;

import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:web_dex/bloc/fiat/fiat_onramp_config.dart';

/// The purchases checked, at the amount Buy starts with.
const _purchases = [
  ('USD', 'BTC-segwit'),
  ('EUR', 'BTC-segwit'),
  ('EUR', 'LTC-segwit'),
];
final _amount = Decimal.fromInt(100);

/// The coins config the build generates.
const _coinsConfig =
    'sdk/packages/komodo_defi_framework/assets/config/coins_config.json';

void main() {
  final client = _ReadOnlyClient(http.Client());
  tearDownAll(client.close);
  final wallet = _walletAssets({for (final (_, coin) in _purchases) coin});

  for (final provider in shippedFiatProviders(
    testMode: false,
    httpClient: client,
  )) {
    group('${provider.name} in production', () {
      test('lists fiat currencies, including USD and EUR', () async {
        final fiats = await _read(
          provider,
          'fiat currencies',
          provider.fiatCurrencies,
        );
        expect(fiats.map((fiat) => fiat.code), containsAll(['USD', 'EUR']));
      });

      test("sells this wallet's Bitcoin and Litecoin", () async {
        final assets = await _read(
          provider,
          'its catalogue',
          () => provider.purchasableAssets(wallet.values),
        );
        expect(assets.map((asset) => asset.id.id), containsAll(wallet.keys));
      });

      for (final (fiat, coin) in _purchases) {
        test('prices $_amount $fiat of $coin', () async {
          final asset = wallet[coin]!;
          final offers = await _read(
            provider,
            '$_amount $fiat → $coin prices',
            () => FiatOnrampRepository(providers: [provider]).offers(
              fiat: FiatCurrency(code: fiat, name: fiat),
              asset: asset,
              amount: _amount,
            ),
          );
          expect(
            offers,
            isNotEmpty,
            reason: '${provider.name} priced no way to pay for $fiat → $coin',
          );
          for (final offer in offers) {
            expect(offer.isEstimate, isFalse);
            expect(offer.quote.fiat.code, fiat);
            expect(offer.quote.asset.id, asset.id);
            expect(offer.quote.fiatAmount, _amount);
            expect(offer.quote.cryptoAmount, greaterThan(Decimal.zero));
          }
        });
      }
    });
  }
}

/// The wallet's assets with the config ids [ids], from the coins config.
/// They are coins, not tokens, so no other asset's id is needed to read them.
Map<String, Asset> _walletAssets(Set<String> ids) {
  final file = File(_coinsConfig);
  if (!file.existsSync()) {
    throw StateError('$_coinsConfig is missing: generate the assets first.');
  }
  final configs = (jsonDecode(file.readAsStringSync()) as Map)
      .cast<String, dynamic>();
  return {
    for (final id in ids)
      id: Asset.fromJson(
        (configs[id] as Map?)?.cast<String, dynamic>() ??
            (throw StateError('$id is not in the coins config')),
        knownIds: const {},
      ),
  };
}

/// Runs [read], turning the failures Buy shows as unavailable into a
/// failure that says what to fix.
Future<T> _read<T>(
  FiatOnrampProvider provider,
  String what,
  Future<T> Function() read,
) async {
  final name = provider.name;
  try {
    return await read();
  } on FiatProviderUnavailable catch (error) {
    if (error.credentialsRejected) {
      fail(
        '$name refused the fiat-ramps proxy credentials while loading $what '
        '(provider code ${error.providerCode}). Buy is down for every user. '
        'The proxy at fiat-ramps.gleec.com needs a working $name key; no app '
        'change can fix this.',
      );
    }
    fail(
      '$name was unavailable while loading $what '
      '(HTTP ${error.statusCode ?? 'none'}): no usable reply arrived.',
    );
  } on FiatProviderRejected catch (error) {
    fail(
      '$name refused the request for $what: "${error.message}" '
      '(HTTP ${error.statusCode ?? 'none'}).',
    );
  }
}

/// Lets the check read catalogues and prices but never open an order.
class _ReadOnlyClient extends http.BaseClient {
  _ReadOnlyClient(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.method != 'GET') {
      throw StateError('The live fiat check only reads catalogues and prices');
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
