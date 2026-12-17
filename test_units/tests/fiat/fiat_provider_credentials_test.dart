import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart' show KomodoDefiSdk;
import 'package:web_dex/bloc/coins_bloc/coins_repo.dart';
import 'package:web_dex/bloc/fiat/banxa_fiat_provider.dart';
import 'package:web_dex/bloc/fiat/base_fiat_provider.dart';
import 'package:web_dex/bloc/fiat/fiat_onramp_form/fiat_form_bloc.dart';
import 'package:web_dex/bloc/fiat/fiat_repository.dart';
import 'package:web_dex/bloc/fiat/models/models.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/model/coin.dart';
import 'package:web_dex/services/storage/base_storage.dart';
import 'package:web_dex/views/fiat/fiat_payment_methods_grid.dart';

/// Every Banxa endpoint's reply through fiat-ramps.gleec.com since December
/// 2026, inside an HTTP 200: Banxa refusing the proxy's key. Banxa answers a
/// request with no key, or with a made-up one, in exactly the same words.
const _banxaRefusal = {
  'errors': {
    'status': 40104,
    'code': 401,
    'title': 'You are not authorized to access this resource.',
  },
};

/// Ramp's quote reply through the proxy since September 2026, also inside an
/// HTTP 200. It echoes the refused host key, which must never be logged.
const _rampRefusal = {
  'hostApiKey': 'HOST_KEY_CANARY',
  'code': 'AUTH.ACCESS.INVALID_HOST_API_KEY',
  'statusCode': 403,
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

BanxaFiatProvider _provider(http.Response Function(http.Request) reply) {
  final client = MockClient((request) async => reply(request));
  addTearDown(client.close);
  return BanxaFiatProvider(client: client, testMode: false);
}

final _method = FiatPaymentMethod.none.copyWith(
  providerId: 'Banxa',
  id: '1',
  name: 'Card',
);

void main() {
  group('Fiat provider credential refusals', () {
    for (final entry in <String, (Map<String, dynamic>, String?)>{
      "Banxa's refusal of the proxy key": (_banxaRefusal, '40104'),
      'a Banxa 401 without a detail': (
        {
          'errors': {'code': 401, 'status': 0, 'title': 'Unauthorized'},
        },
        '401',
      ),
      "Ramp's refusal of the host key": (
        _rampRefusal,
        'AUTH.ACCESS.INVALID_HOST_API_KEY',
      ),
      'an AUTH code with markup in it': (
        {'code': 'AUTH.<b>', 'statusCode': 403},
        'AUTH',
      ),
      'a bare 401 status': ({'statusCode': 401}, '401'),
      'a purchase minimum': (
        {
          'errors': {
            'code': 123,
            'status': 422,
            'title': 'Minimum purchase is 100 USD',
          },
        },
        null,
      ),
      'a Banxa 403 about the request': (
        {
          'errors': {
            'code': 403,
            'status': 40300,
            'title': 'Country not supported',
          },
        },
        null,
      ),
      'a validation error': (
        {'code': 'VALIDATION.ERROR', 'statusCode': 400},
        null,
      ),
      'a healthy catalog': (
        {
          'data': {'fiats': <Object>[]},
        },
        null,
      ),
    }.entries) {
      test('${entry.key} reads as ${entry.value.$2 ?? 'no refusal'}', () {
        expect(fiatCredentialRejectionCode(entry.value.$1), entry.value.$2);
      });
    }

    for (final entry in <String, (http.Response Function(), String)>{
      "Banxa's refusal in an HTTP 200": (() => _json(_banxaRefusal), '40104'),
      "Banxa's refusal in an HTTP 401": (
        () => _json(_banxaRefusal, 401),
        '40104',
      ),
      "Ramp's refusal in an HTTP 200": (
        () => _json(_rampRefusal),
        'AUTH.ACCESS.INVALID_HOST_API_KEY',
      ),
      'an HTTP 401 with an empty body': (() => _json({}, 401), '401'),
    }.entries) {
      test('${entry.key} makes every read an outage, not the user\'s '
          'refusal', () async {
        final provider = _provider((_) => entry.value.$1());
        for (final read in <Future<Object> Function()>[
          provider.getFiatList,
          provider.getCoinList,
          () => provider.getPaymentMethodsList(
            'USD',
            CryptoCurrency.bitcoin(),
            '50',
          ),
          () => provider.getPaymentMethodPrice(
            'USD',
            CryptoCurrency.bitcoin(),
            '50',
            _method,
          ),
        ]) {
          await expectLater(
            read(),
            throwsA(
              isA<FiatProviderUnavailable>()
                  .having((e) => e.credentialsRejected, 'credentials', isTrue)
                  .having((e) => e.providerCode, 'code', entry.value.$2)
                  .having(
                    (e) => e.toString(),
                    'safe message',
                    allOf(
                      contains('refused the proxy credentials'),
                      isNot(contains('not authorized')),
                      isNot(contains('HOST_KEY_CANARY')),
                    ),
                  ),
            ),
          );
        }
      });
    }

    test('order creation with refused credentials is an outage', () async {
      final provider = _provider((request) {
        expect(request.method, 'POST');
        return _json(_banxaRefusal);
      });
      await expectLater(
        provider.buyCoin(
          'reference',
          'USD',
          CryptoCurrency.bitcoin(),
          'address',
          '1',
          '50',
          'https://example.invalid/return',
        ),
        throwsA(
          isA<FiatProviderUnavailable>().having(
            (e) => e.credentialsRejected,
            'credentials',
            isTrue,
          ),
        ),
      );
    });

    test('a refusal of the request itself keeps its reason', () async {
      final provider = _provider(
        (_) => _json({
          'errors': {
            'code': 403,
            'status': 40300,
            'title': 'Country not supported',
          },
        }),
      );
      await expectLater(
        provider.getFiatList(),
        throwsA(
          isA<FiatProviderRejected>().having(
            (e) => e.error.title,
            'provider reason',
            'Country not supported',
          ),
        ),
      );
    });

    for (final testMode in [true, false]) {
      test('test mode $testMode reaches the proxy as is_test_mode', () async {
        final modes = <String?>[];
        final client = MockClient((request) async {
          modes.add(request.url.queryParameters['is_test_mode']);
          return _json({
            'data': {
              'fiats': [
                {'fiat_code': 'USD', 'fiat_name': 'US Dollar'},
              ],
            },
          });
        });
        addTearDown(client.close);
        await BanxaFiatProvider(
          client: client,
          testMode: testMode,
        ).getFiatList();
        expect(modes, ['$testMode']);
      });
    }
  });

  group('Buy page when the provider refuses the proxy', () {
    // Built outside the widget test's fake clock, as in
    // fiat_provider_availability_test.dart: a bloc created inside it never
    // runs its handlers while `runAsync` waits on them.
    late FiatFormBloc bloc;
    setUp(() {
      bloc = FiatFormBloc(
        repository: FiatRepository([
          _provider((_) => _json(_banxaRefusal)),
        ], _Coins()),
        coinsRepo: _Coins(),
        sdk: _Sdk(),
        storage: _Storage(),
      );
      addTearDown(bloc.close);
    });

    testWidgets('shows the outage, never the provider wording, and cannot '
        'submit', (tester) async {
      final failure = await tester.runAsync(() {
        final failed = bloc.stream.firstWhere(
          (state) => state.currenciesStatus == FiatFormStatus.failure,
        );
        bloc.add(const FiatFormCurrenciesRefreshRequested());
        return failed.timeout(const Duration(seconds: 5));
      });
      expect(failure!.providerUnavailable, isTrue);
      expect(failure.providerError, isNull);
      expect(failure.canSubmit, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider.value(
              value: bloc,
              child: FiatPaymentMethodsGrid(state: failure),
            ),
          ),
        ),
      );
      expect(
        find.text(LocaleKeys.fiatProviderUnavailable.tr()),
        findsOneWidget,
      );
      expect(find.textContaining('not authorized'), findsNothing);
      expect(find.byKey(const Key('fiat-provider-retry')), findsOneWidget);
    });
  });
}

class _Coins implements CoinsRepo {
  @override
  Map<String, Coin> getKnownCoinsMap({bool excludeExcludedAssets = false}) =>
      {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sdk implements KomodoDefiSdk {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Storage implements BaseStorage {
  @override
  Future<dynamic> read(String key) async => null;

  @override
  Future<bool> write(String key, dynamic data) async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
