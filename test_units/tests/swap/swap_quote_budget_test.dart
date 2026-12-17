import 'package:decimal/decimal.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_rpc_methods/komodo_defi_rpc_methods.dart' as rpc;
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_bloc.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_event.dart';
import 'package:web_dex/shared/swap/routed_swap_source.dart';
import 'package:web_dex/shared/swap/swap_networks.dart';
import 'package:web_dex/shared/swap/swap_preferences.dart';
import 'package:web_dex/shared/swap/swap_pricing.dart';
import 'package:web_dex/shared/swap/swap_quote.dart';
import 'package:web_dex/shared/swap/swap_quote_failure.dart';
import 'package:web_dex/shared/swap/swap_terms_repository.dart';
import 'package:web_dex/shared/swap/unified_swap_repository.dart';
import '../../support/legal_documents_fixture.dart';

import 'swap_test_fixtures.dart';

/// Counts what the swap form spends of the aggregator's request budget.
///
/// Without an API key the aggregator allows 75 quotes every two hours per
/// network address, so every request here is one a user may later miss.
/// Each scenario runs the real bloc, repository and routed source over a
/// manager that counts provider calls, on a fake clock.
void main() {
  test('an idle form stops re-pricing after two minutes', () {
    // Before: every 30 s until five idle minutes, 11 requests in these ten
    // minutes. Before that, 2 routes every 30 s for as long as it was open.
    final early = _run((bloc, async) {
      async.elapse(const Duration(minutes: 2));
    });
    final total = _run((bloc, async) {
      async.elapse(const Duration(minutes: 10));
    });
    expect(total, 3);
    expect(total, early, reason: 'nothing after the idle limit');
  });

  test('a form in use re-prices as its price nears expiry', () {
    // Before: every 30 s.
    final calls = _run((bloc, async) {
      for (var minute = 0; minute < 10; minute++) {
        async.elapse(const Duration(minutes: 1));
        bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
      }
    });
    expect(calls, 13, reason: 'at 0 s, then every 50 s');
  });

  void pollPolicy(UnifiedSwapBloc bloc, FakeAsync async) {
    bloc.add(
      const UnifiedSwapCapabilitiesChanged(
        tradingEnabled: false,
        tradingStatusLoading: true,
        clockValid: true,
      ),
    );
    async.elapse(const Duration(seconds: 1));
    bloc.add(
      const UnifiedSwapCapabilitiesChanged(
        tradingEnabled: true,
        clockValid: true,
      ),
    );
    async.elapse(const Duration(seconds: 59));
  }

  test('policy polls do not keep an idle form quoting for hours', () {
    final calls = _run((bloc, async) {
      for (var minute = 0; minute < 180; minute++) {
        pollPolicy(bloc, async);
      }
    });
    expect(calls, 3, reason: 'the same budget as an idle form without polls');
  });

  test('policy polls do not quote while the app is in the background', () {
    final calls = _run((bloc, async) {
      bloc.add(const UnifiedSwapForegroundChanged(foreground: false));
      async.elapse(Duration.zero);
      for (var minute = 0; minute < 180; minute++) {
        pollPolicy(bloc, async);
      }
    });
    expect(calls, 1, reason: 'only the price requested before leaving');
  });

  test('policy polls never probe a rate limit without user action', () {
    final calls = _run(rateLimited: true, atomicPriced: true, (bloc, async) {
      for (var minute = 0; minute < 180; minute++) {
        pollPolicy(bloc, async);
      }
    });
    expect(
      calls,
      1,
      reason: 'policy readiness does not authorise another probe',
    );
  });

  test('a hidden app stops re-pricing at once', () {
    final calls = _run((bloc, async) {
      async.elapse(const Duration(minutes: 1));
      bloc.add(const UnifiedSwapForegroundChanged(foreground: false));
      async.elapse(const Duration(minutes: 9));
    });
    expect(calls, lessThanOrEqualTo(3));
  });

  test('typing prices the settled amount, cheapest route only', () {
    // Before: 2 — both routes for the final amount.
    final calls = _run(amount: '', (bloc, async) {
      for (final text in ['0.5', '0.52', '0.525']) {
        bloc.add(UnifiedSwapAmountChanged(text));
        async.elapse(const Duration(milliseconds: 300));
      }
      async.elapse(const Duration(seconds: 2));
    });
    expect(calls, 1);
  });

  test('using an amount the form offered prices it once', () {
    final calls = _run(amount: '', (bloc, async) {
      bloc.add(UnifiedSwapAmountSuggested(Decimal.parse('0.5')));
      async.elapse(const Duration(seconds: 2));
    });
    expect(calls, 1);
  });

  test('Max makes one KDF Max request and reuses its returned route', () {
    // One KDF Max RPC can perform up to four provider quotes internally.
    final calls = _run((bloc, async) {
      bloc.add(const UnifiedSwapMaxRequested());
      async.elapse(const Duration(seconds: 3));
    }, skipOpening: true);
    expect(calls, 1);
  });

  test('comparing prices the alternative only while it is open', () {
    final compare = _run((bloc, async) {
      bloc.add(const UnifiedSwapAlternativesRequested());
      async.elapse(const Duration(seconds: 3));
    }, skipOpening: true);
    expect(compare, 1);
    final open = _run((bloc, async) {
      bloc.add(const UnifiedSwapAlternativesRequested());
      async.elapse(const Duration(seconds: 51));
    }, skipOpening: true);
    expect(open, 3, reason: 'one alternative, then both routes');
    // Before: both routes on every refresh until the pair or amount changed.
    final closed = _run((bloc, async) {
      bloc.add(const UnifiedSwapAlternativesRequested());
      async.elapse(const Duration(seconds: 3));
      bloc.add(const UnifiedSwapAlternativesDismissed());
      async.elapse(const Duration(seconds: 48));
    }, skipOpening: true);
    expect(closed, 2, reason: 'one alternative, then the default route');
  });

  test('starting a quote seen moments ago re-prices from memory', () {
    // Before: 1. KDF still re-quotes inside init, on its own.
    final calls = _run((bloc, async) {
      bloc.add(const UnifiedSwapReviewOpened());
      async.elapse(const Duration(seconds: 1));
      bloc.add(const UnifiedSwapStartRequested());
      async.elapse(const Duration(seconds: 3));
    }, skipOpening: true);
    expect(calls, 0);
  });

  test('a price above the balance is asked for once, not kept fresh', () {
    // Before: nothing at all, as an amount above the balance was not priced.
    final calls = _run(amount: '5', (bloc, async) {
      async.elapse(const Duration(minutes: 2));
      bloc.add(const UnifiedSwapForegroundChanged(foreground: false));
      async.elapse(const Duration(minutes: 1));
      bloc.add(const UnifiedSwapForegroundChanged(foreground: true));
      async.elapse(const Duration(minutes: 7));
    });
    expect(calls, 1, reason: 'no refresh, and no re-price on coming back');
  });

  test('a TRC-20 sale with no TRX is priced once, then once with TRX', () {
    // Before: 1, made once TRX had arrived.
    final balances = {_tether: d('100'), _trx: Decimal.zero, eth: d('2')};
    final calls = _run(
      pay: _tether,
      receive: eth,
      balances: balances,
      amount: '50',
      (bloc, async) {
        async.elapse(const Duration(minutes: 2));
        // The app is left while TRX is sent to the wallet, then opened again.
        bloc.add(const UnifiedSwapForegroundChanged(foreground: false));
        async.elapse(const Duration(minutes: 1));
        balances[_trx] = d('10');
        bloc.add(const UnifiedSwapForegroundChanged(foreground: true));
        async.elapse(const Duration(seconds: 2));
      },
    );
    expect(calls, 2, reason: 'a preview, not kept fresh, then a firm price');
  });

  test('Max with no TRX prices its preview from its one Max request', () {
    final calls = _run(
      pay: _tether,
      receive: eth,
      balances: {_tether: d('100'), _trx: Decimal.zero, eth: d('2')},
      amount: '',
      (bloc, async) {
        bloc.add(const UnifiedSwapMaxRequested());
        async.elapse(const Duration(seconds: 3));
      },
    );
    expect(calls, 1);
  });

  test('a rate limit is never asked into again on its own', () {
    // Before: asked at 0 s, then after pauses of 30 s, 60 s, 120 s and on,
    // for as long as the form stayed open.
    final calls = _run(rateLimited: true, (bloc, async) {
      async.elapse(const Duration(minutes: 30));
    });
    expect(calls, 1);
  });

  test('an order-book price kept fresh does not re-ask a rate limit', () {
    final calls = _run(rateLimited: true, atomicPriced: true, (bloc, async) {
      async.elapse(const Duration(minutes: 2));
    });
    expect(calls, 1, reason: 'the order book is re-priced, the aggregator not');
  });

  test('someone acting asks again once the pause is over', () {
    final calls = _run(rateLimited: true, atomicPriced: true, (bloc, async) {
      async.elapse(const Duration(minutes: 1));
      bloc.add(const UnifiedSwapAmountChanged('0.5'));
      async.elapse(const Duration(seconds: 2));
    });
    expect(calls, 2);
  });

  test('a rate limit outlives leaving the form and coming back', () {
    final limit = RoutedSwapRateLimit();
    expect(_run(rateLimited: true, rateLimit: limit, (bloc, async) {}), 1);
    final back = _run(rateLimit: limit, (bloc, async) {
      async.elapse(const Duration(minutes: 5));
      bloc.add(const UnifiedSwapEvaluationRequested());
      async.elapse(const Duration(seconds: 2));
    });
    expect(back, 1, reason: 'none on opening or when the pause ends');
  });
}

final _trx = assetOf('TRX', subClass: CoinSubClass.trx, decimals: 6);
final _tether = assetOf(
  'USDT-TRC20',
  parent: _trx,
  subClass: CoinSubClass.trc20,
  decimals: 6,
);

/// Opens the form on [pay] -> [receive], ETH -> USDC unless named, runs
/// [script], and returns the provider calls it cost. With [skipOpening],
/// calls made while opening are not counted. [balances], when given, is read
/// at every balance check, so [script] can change it.
int _run(
  void Function(UnifiedSwapBloc bloc, FakeAsync async) script, {
  String amount = '1',
  bool skipOpening = false,
  bool rateLimited = false,
  bool atomicPriced = false,
  RoutedSwapRateLimit? rateLimit,
  AssetId? pay,
  AssetId? receive,
  Map<AssetId, Decimal>? balances,
}) {
  final from = pay ?? eth;
  final to = receive ?? usdc;
  final assets = {eth, usdc, from, to, ?from.parentId};
  late int count;
  fakeAsync((async) {
    final start = DateTime(2026, 9, 24, 12);
    DateTime now() => start.add(async.elapsed);
    final manager = _CountingManager(now, assets)..rateLimited = rateLimited;
    final storage = MemoryStorage();
    final registry = testSwapRegistry(
      executors: [FakeExecutor(SwapLiquiditySource.routed)],
      inFlight: () async => const [],
    );
    final bloc =
        UnifiedSwapBloc(
            repository: UnifiedSwapRepository(
              sources: [
                RoutedSwapQuoteSource(
                  manager,
                  networks: () => SwapNetworks(assets),
                  now: now,
                  rateLimit: rateLimit,
                ),
                FakeQuoteSource(
                  SwapLiquiditySource.atomic,
                  results: [
                    rejected(
                      SwapQuoteFailureKind.noRoute,
                      source: SwapLiquiditySource.atomic,
                    ),
                  ],
                  respond: atomicPriced
                      ? (request) => [
                          SwapQuoteAvailable(
                            quoteOf(
                              id: 'atomic',
                              source: SwapLiquiditySource.atomic,
                              sell: request.amount.toString(),
                              quotedAt: now(),
                            ),
                          ),
                        ]
                      : null,
                ),
              ],
              pricing: SwapPricingService(
                FakePriceSource({eth: d('3000'), usdc: d('1')}),
              ),
              activatedAssets: () async => assets,
            ),
            registry: registry,
            terms: SwapTermsRepository(
              legalDocuments: legalFixtureRepository(),
              walletKey: () async => 'w',
              storage: storage,
            ),
            preferences: SwapPreferences(
              walletKey: () async => 'w',
              storage: storage,
            ),
            spendableBalance: (asset) async => balances != null
                ? balances[asset]
                : asset == eth
                ? d('2')
                : d('5000'),
            addressOf: (asset) async => '0xaddress',
            resolveAsset: (ticker) =>
                assets.where((asset) => asset.id == ticker).firstOrNull,
            now: now,
          )
          ..add(const UnifiedSwapStarted())
          ..add(
            UnifiedSwapIntentApplied(
              pay: from.id,
              receive: to.id,
              amount: amount,
            ),
          );
    async.elapse(const Duration(seconds: 2));
    final opening = manager.calls;
    script(bloc, async);
    count = manager.calls - (skipOpening ? opening : 0);
    bloc.close();
    registry.dispose();
    async.flushMicrotasks();
  });
  return count;
}

/// A routed-swap manager that counts every call that would reach the
/// provider: each quote, and the probe a native Max makes.
class _CountingManager implements RoutedSwapManager {
  _CountingManager(this._now, this._assets);

  final DateTime Function() _now;
  final Set<AssetId> _assets;
  int calls = 0;

  /// Answers every quote with the provider's rate limit.
  bool rateLimited = false;

  @override
  Future<Set<AssetId>> eligibleAssets({String? provider}) async => _assets;

  @override
  Future<RoutedSwapOffer> quote({
    required AssetId from,
    required AssetId to,
    required Decimal amount,
    double? slippage,
    rpc.RoutedSwapOrder? order,
    String? provider,
  }) async {
    calls++;
    if (rateLimited) {
      throw const rpc.RoutedSwapRateLimitedException(message: 'slow down');
    }
    final route = rpc.RoutedSwapRoute.fromJson({
      'provider': 'lifi',
      'from': {'coin': from.id, 'amount': amount.toString()},
      'to': {
        'coin': to.id,
        'amount': (amount * d('2990')).toString(),
        'amount_min': (amount * d('2975')).toString(),
      },
      'tool': {'key': 'tool', 'name': 'Tool'},
      'kind': 'same_chain',
      'from_address': '0xaddress',
      'to_address': '0xaddress',
      'total_gas_costs': [
        {'coin': 'ETH', 'amount': '0.0005', 'amount_usd': '1.5'},
      ],
      'steps': [
        {'type': 'swap', 'tool': 'tool', 'chain_id': 1},
      ],
      'fee_costs': const <Object>[],
      'gas_costs': [
        {'coin': 'ETH', 'amount': '0.0005', 'amount_usd': '1.5'},
      ],
      'execution_duration_s': order == rpc.RoutedSwapOrder.fastest ? 10 : 30,
    });
    return RoutedSwapOffer(
      from: from,
      to: to,
      sellAmount: amount,
      expectedReceive: amount * d('2990'),
      guaranteedReceive: amount * d('2975'),
      kind: route.kind,
      costs: [
        RoutedSwapCost(
          label: 'Network fee',
          amount: d('0.0005'),
          kind: RoutedSwapCostKind.gas,
          isDeductedFromReceive: false,
          assetId: eth,
          usdValue: d('1.5'),
        ),
      ],
      networkFees: [
        RoutedSwapNetworkFee(
          ticker: 'ETH',
          assetId: eth,
          amount: d('0.0005'),
          usdValue: d('1.5'),
        ),
      ],
      legs: const [],
      quotedAt: _now(),
      provider: 'lifi',
      toolKey: order == rpc.RoutedSwapOrder.fastest ? 'fast' : 'tool',
      toolName: 'Tool',
      route: route,
      order: order,
      fromAddress: '0xaddress',
      toAddress: '0xaddress',
      estimatedDuration: const Duration(seconds: 30),
      slippage: slippage,
    );
  }

  @override
  Future<RoutedSwapOffer> quoteMax({
    required AssetId from,
    required AssetId to,
    double? slippage,
    rpc.RoutedSwapOrder? order,
    String? provider,
  }) => quote(
    from: from,
    to: to,
    amount: d('1.9995'),
    slippage: slippage,
    order: order,
    provider: provider,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
