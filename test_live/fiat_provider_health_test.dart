/// Live check of the Buy page's providers through the production proxy.
///
/// The unit gate never reaches the network, and the browser on-ramp test was
/// skipped from 4 November 2026, so no automated check reported that Banxa
/// had stopped accepting the proxy's key; a tester found it on 16 December.
/// The proxy relays that refusal inside an HTTP 200, so a status-code uptime
/// check also stayed green. This check reads the replies with the app's own
/// provider classes, in the production mode release builds use, and fails
/// unless every shipped provider lists currencies and quotes real amounts.
///
/// It is not part of `test_units/main.dart` because it depends on third
/// parties and on keys held outside this repository.
/// `.github/workflows/fiat-provider-health.yml` runs it daily and on pull
/// requests to `main`. Run it by hand with:
///
///     flutter test test_live/fiat_provider_health_test.dart
///
/// It only reads catalogs and quotes; it never creates an order.
library;

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:web_dex/bloc/fiat/base_fiat_provider.dart';
import 'package:web_dex/bloc/fiat/fiat_providers.dart';
import 'package:web_dex/bloc/fiat/models/models.dart';
import 'package:web_dex/model/coin_type.dart';

/// The purchases the browser on-ramp test makes, at its amount.
const _purchases = [('USD', 'BTC'), ('EUR', 'BTC'), ('EUR', 'LTC')];
const _amount = '50';

void main() {
  final client = _ReadOnlyClient(http.Client());
  tearDownAll(client.close);

  for (final provider in shippedFiatProviders(
    client: client,
    testMode: false,
  )) {
    final name = provider.getProviderId();
    group('$name in production', () {
      test('lists fiat currencies, including USD and EUR', () async {
        final fiats = await _read(
          name,
          'fiat currencies',
          provider.getFiatList,
        );
        expect(
          fiats.map((fiat) => fiat.getAbbr()),
          containsAll(['USD', 'EUR']),
        );
      });

      test('lists coins, including BTC and LTC', () async {
        final coins = await _read(name, 'coins', provider.getCoinList);
        expect(
          coins.map((coin) => coin.configSymbol),
          containsAll(['BTC', 'LTC']),
        );
      });

      for (final (fiat, coin) in _purchases) {
        test('quotes $_amount $fiat of $coin', () async {
          final methods = await _read(
            name,
            '$_amount $fiat → $coin quotes',
            () => provider.getPaymentMethodsList(fiat, _utxo(coin), _amount),
          );
          expect(
            methods,
            isNotEmpty,
            reason: '$name offered no payment method for $fiat → $coin',
          );
          for (final method in methods) {
            expect(method.priceInfo.coinAmount, greaterThan(Decimal.zero));
            expect(method.priceInfo.fiatCode, fiat);
            expect(method.priceInfo.coinCode, coin);
          }
        });
      }
    });
  }
}

CryptoCurrency _utxo(String symbol) => CryptoCurrency(
  symbol: symbol,
  name: symbol,
  chainType: CoinType.utxo,
  minPurchaseAmount: Decimal.zero,
);

/// Runs [read], turning the provider failures the Buy page would show as
/// "temporarily unavailable" into a failure that says what to fix.
Future<T> _read<T>(
  String provider,
  String what,
  Future<T> Function() read,
) async {
  try {
    return await read();
  } on FiatProviderUnavailable catch (error) {
    if (error.credentialsRejected) {
      fail(
        '$provider refused the fiat-ramps proxy credentials while loading '
        '$what (provider code ${error.providerCode}). Buy is down for every '
        'user. The proxy at fiat-ramps.gleec.com needs a working $provider '
        'key; no app change can fix this.',
      );
    }
    fail(
      '$provider was unavailable while loading $what '
      '(HTTP ${error.statusCode ?? 'none'}): no usable reply arrived.',
    );
  } on FiatProviderRejected catch (error) {
    fail(
      '$provider refused the request for $what: "${error.error.title}" '
      '(code ${error.error.code}, status ${error.error.status}).',
    );
  }
}

/// Lets the check read catalogs and quotes but never create an order.
class _ReadOnlyClient extends http.BaseClient {
  _ReadOnlyClient(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.method != 'GET' ||
        request.url.queryParameters['endpoint'] == '/api/orders') {
      throw StateError('The live fiat check only reads catalogs and quotes');
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
