// The analyzer does not treat test_units as tests, so Bloc.emit's
// @visibleForTesting reads as a violation here.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_state.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_event.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/shared/swap/swap_quote.dart';
import 'package:web_dex/shared/swap/swap_quote_failure.dart';
import 'package:web_dex/views/swap/common/swap_palette.dart';
import 'package:web_dex/views/swap/common/swap_widgets.dart';
import 'package:web_dex/views/swap/entry/swap_entry_view.dart';
import 'package:web_dex/views/swap/entry/swap_quote_strip.dart';

import 'swap_entry_ui_fakes.dart';
import 'swap_surface_ui_fakes.dart' show recordUrlLaunches;
import 'swap_test_fixtures.dart';

/// Covers the lines under the cards: one error, else the warnings and notes
/// that apply, else one hint about what the form is doing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpSwapUi();

  late RecordingSwapBloc swap;
  late FakeSwapServices services;

  setUp(() {
    swap = RecordingSwapBloc();
    services = FakeSwapServices();
  });

  tearDown(() => swap.close());

  Future<void> pump(
    WidgetTester tester,
    UnifiedSwapState state, {
    bool settle = true,
  }) async {
    swap.emit(state);
    await pumpSwapUi(
      tester,
      const SwapEntryView(),
      bloc: swap,
      services: services,
      settle: settle,
    );
  }

  /// Every helper line under the cards, top to bottom.
  List<String> lines(WidgetTester tester) => [
    for (final line in tester.widgetList<SwapHelperLine>(
      find.byType(SwapHelperLine),
    ))
      line.text,
  ];

  SwapTone toneOf(WidgetTester tester, String text) => tester
      .widget<SwapHelperLine>(
        find.ancestor(
          of: find.text(text),
          matching: find.byType(SwapHelperLine),
        ),
      )
      .tone;

  group('external gas quotes', () {
    for (final (ticker, tokenId, chainId, kind, network, slug) in [
      ('ETH', 'USDC-ERC20', 1, CoinSubClass.erc20, 'Ethereum', 'ethereum'),
      (
        'ETH-ARB20',
        'USDC-ARB20',
        42161,
        CoinSubClass.arbitrum,
        'Arbitrum',
        'arbitrum',
      ),
      ('ETH-BASE', 'USDC-BASE', 8453, CoinSubClass.base, 'Base', 'base'),
    ]) {
      testWidgets('a separate quote for ETH on $network is opt-in', (
        tester,
      ) async {
        final launcher = recordUrlLaunches();
        final parent = assetOf(ticker, chainId: chainId, subClass: kind);
        final token = assetOf(
          tokenId,
          parent: parent,
          chainId: chainId,
          subClass: kind,
        );
        await pump(
          tester,
          swapBaseForm(
            pay: token,
            receive: parent,
          ).copyWith(issue: SwapFormIssue.noFeeBalance, feeBalance: d('0')),
        );

        final details = find.text('Bridge USDC from Solana to ETH on $network');
        final quote = find.text('Check a quote on Bitpont');
        expect(quote, findsNothing);
        await tester.ensureVisible(details);
        await tester.tap(details);
        await tester.pumpAndSettle();
        expect(find.textContaining('Bridge fees apply.'), findsOneWidget);
        expect(launcher.launched, isEmpty);
        await tester.ensureVisible(quote);
        await tester.tap(quote);
        await tester.pumpAndSettle();

        expect(launcher.launched, [
          'https://www.bitpont.com/bridge/solana/usdc/$slug/eth/',
        ]);
        expect(swap.events, isEmpty);
        expect(swapPrimaryLabel(tester), 'Not enough ETH');

        final refresh = find.text('Refresh balance after delivery');
        await tester.ensureVisible(refresh);
        await tester.tap(refresh);
        await tester.pumpAndSettle();
        expect(swap.events, [const UnifiedSwapBalancesRefreshed()]);
        swap.emit(swap.state.copyWith(clearIssue: true, feeBalance: d('1')));
        // The form is now waiting for a price, so its spinner never settles.
        await tester.pump();
        await tester.pump();
        expect(details, findsNothing);
      });
    }

    testWidgets('no link for a lookalike ETH on another chain', (tester) async {
      final token = assetOf('TEST', parent: assetOf('ETH', chainId: 11155111));
      await pump(
        tester,
        swapBaseForm(pay: token)
            .copyWith(issue: SwapFormIssue.noFeeBalance, feeBalance: d('0')),
      );
      expect(find.textContaining('Bridge USDC'), findsNothing);
    });

    testWidgets('no gas offer if the pay amount itself cannot be covered', (
      tester,
    ) async {
      await pump(
        tester,
        swapBaseForm(
          pay: usdc,
          receive: eth,
          input: '3',
        ).copyWith(issue: SwapFormIssue.noFeeBalance, feeBalance: d('0')),
      );
      expect(find.textContaining('Bridge USDC'), findsNothing);
    });
  });

  testWidgets(
    'a failed additional funding read explains the required currency and offers retry',
    (tester) async {
      await pump(
        tester,
        swapPricedForm(
          ranked: [
            quoteOf(
              fees: [
                SwapFeeComponent(
                  kind: SwapFeeKind.network,
                  asset: btc,
                  amount: d('0.01'),
                  deductedFromReceive: false,
                ),
              ],
            ),
          ],
        ).copyWith(fundingBalances: {eth: d('2'), btc: null}),
      );
      expect(lines(tester), [
        'swapFundingBalanceUnavailable'.tr(args: ['BTC']),
      ]);
      expect(swap.state.canReview, isFalse);
      await tester.tap(find.text('Try again'));
      expect(swap.events, contains(isA<UnifiedSwapBalancesRefreshed>()));
    },
  );

  testWidgets('additional funding shortfall names the actual currency', (
    tester,
  ) async {
    await pump(
      tester,
      swapPricedForm(
        ranked: [
          quoteOf(
            fees: [
              SwapFeeComponent(
                kind: SwapFeeKind.network,
                asset: btc,
                amount: d('0.01'),
                deductedFromReceive: false,
              ),
            ],
          ),
        ],
      ).copyWith(
        issue: SwapFormIssue.insufficientForFees,
        fundingBalances: {eth: d('2'), btc: d('0.001')},
      ),
    );
    expect(lines(tester).single, contains('0.01 BTC'));
    expect(lines(tester).single, contains('0.001 BTC'));
    expect(find.text('Not enough BTC'), findsOneWidget);
  });

  group('warnings', () {
    testWidgets('steps that changed under review are pointed out', (
      tester,
    ) async {
      await pump(tester, swapPricedForm().copyWith(structuralNotice: true));

      const notice =
          'The swap steps changed, so we checked fresh options. Review them '
          'before you continue.';
      expect(lines(tester), [notice]);
      expect(toneOf(tester, notice), SwapTone.warning);
    });

    testWidgets('a high price impact is warned about on both sides', (
      tester,
    ) async {
      await pump(
        tester,
        swapPricedForm(
          ranked: [quoteOf(pricing: pricingOf(expected: '2700'))],
        ).copyWith(structuralNotice: true),
      );

      expect(lines(tester), hasLength(2));
      expect(
        lines(tester).last,
        'High price impact: you may receive 10% less than the current market '
        'estimate. Review the minimum carefully.',
      );
      final vsMarket = tester.widget<Text>(find.text('−10% vs market'));
      expect(vsMarket.style!.color, SwapPalette.dark.warning);
    });

    testWidgets('a small impact is only a figure beside the value', (
      tester,
    ) async {
      await pump(
        tester,
        swapPricedForm(
          ranked: [quoteOf(pricing: pricingOf(expected: '2940'))],
        ),
      );

      expect(lines(tester), isEmpty);
      final vsMarket = tester.widget<Text>(find.text('−2% vs market'));
      expect(vsMarket.style!.color, SwapPalette.dark.textTertiary);
      expect(find.text(r'$2,940.00'), findsOneWidget);
    });

    testWidgets('receiving more than the market estimate reads as a gain', (
      tester,
    ) async {
      await pump(
        tester,
        swapPricedForm(
          ranked: [quoteOf(pricing: pricingOf(expected: '3030'))],
        ),
      );

      expect(find.text('+1% vs market'), findsOneWidget);
    });
  });

  group('a source that could not answer beside one that did', () {
    testWidgets(
      'says why an empty Bitcoin address has only an order-book price',
      (tester) async {
        final form =
            swapPricedForm(
              ranked: [
                quoteOf(from: btc, to: eth, source: SwapLiquiditySource.atomic),
              ],
              failures: const [
                SwapQuoteFailure(
                  source: SwapLiquiditySource.routed,
                  kind: SwapQuoteFailureKind.serviceError,
                  cause: SwapQuoteFailureCause.provider,
                ),
              ],
            ).copyWith(
              pay: btc,
              receive: eth,
              balance: d('0'),
              issue: SwapFormIssue.insufficient,
            );
        await pump(tester, form, settle: false);
        await tester.pump();
        expect(lines(tester), contains(LocaleKeys.swapRoutedBitcoinEmpty.tr()));
        expect(form.canReview, isFalse);
        await emitSwapState(
          tester,
          swap,
          form.copyWith(balance: d('2'), clearIssue: true),
        );
        expect(
          lines(tester),
          isNot(contains(LocaleKeys.swapRoutedBitcoinEmpty.tr())),
        );
      },
    );

    testWidgets(
      'says why the cross-network check failed for an empty Bitcoin address',
      (tester) async {
        const failure = SwapQuoteFailure(
          source: SwapLiquiditySource.routed,
          kind: SwapQuoteFailureKind.serviceError,
          cause: SwapQuoteFailureCause.provider,
        );
        final failed = swapBaseForm(pay: btc, receive: eth).copyWith(
          payAddress: 'bc1pay',
          receiveAddress: '0xRECEIVE',
          balance: d('0'),
          issue: SwapFormIssue.insufficient,
          evaluation: SwapEvaluationStatus.failed,
          failure: failure,
          failures: const [failure],
        );
        await pump(tester, failed, settle: false);
        await tester.pump();
        final hint = LocaleKeys.swapRoutedBitcoinEmpty.tr();
        expect(lines(tester).where((line) => line == hint), hasLength(1));
        expect(toneOf(tester, hint), SwapTone.danger);

        // An address that holds BTC gets the usual explanation.
        await emitSwapState(
          tester,
          swap,
          failed.copyWith(balance: d('2'), clearIssue: true),
        );
        expect(lines(tester), isNot(contains(hint)));
      },
    );

    Future<void> pumpMissing(WidgetTester tester, SwapQuoteFailure failure) =>
        pump(tester, swapPricedForm(failures: [failure]));

    testWidgets('the order book is said to be missing', (tester) async {
      await pumpMissing(
        tester,
        const SwapQuoteFailure(
          source: SwapLiquiditySource.atomic,
          kind: SwapQuoteFailureKind.timeout,
        ),
      );

      expect(lines(tester), [
        "Order-book prices couldn't be checked, so only cross-network prices "
            'are shown.',
      ]);
    });

    testWidgets('cross-network routes are said to be missing', (tester) async {
      await pumpMissing(
        tester,
        const SwapQuoteFailure(
          source: SwapLiquiditySource.routed,
          kind: SwapQuoteFailureKind.serviceError,
        ),
      );

      expect(lines(tester), [
        "Cross-network prices couldn't be checked, so only order-book prices "
            'are shown.',
      ]);
    });

    testWidgets('cross-network routes held back by a rate limit are paused', (
      tester,
    ) async {
      await pumpMissing(
        tester,
        const SwapQuoteFailure(
          source: SwapLiquiditySource.routed,
          kind: SwapQuoteFailureKind.rateLimited,
        ),
      );

      expect(lines(tester), [
        'Cross-network prices are paused while the price service limits '
            'requests, which can take up to two hours. Order-book swaps still '
            'work.',
      ]);
    });

    testWidgets('a source that looked and found nothing goes unmentioned', (
      tester,
    ) async {
      await pumpMissing(
        tester,
        const SwapQuoteFailure(
          source: SwapLiquiditySource.atomic,
          kind: SwapQuoteFailureKind.noRoute,
        ),
      );

      expect(lines(tester), isEmpty);
    });
  });

  group('after Max', () {
    UnifiedSwapState maxed(
      SwapMaxAmount max, {
      AssetId? pay,
      AssetId? receive,
    }) {
      final from = pay ?? eth;
      final to = receive ?? usdc;
      final feeAsset = max.feeAsset ?? from.parentId ?? from;
      final quote = quoteOf(
        from: from,
        to: to,
        sell: max.amount.toString(),
        fees: [
          SwapFeeComponent(
            kind: SwapFeeKind.network,
            amount: max.reservedForFees,
            deductedFromReceive: false,
            asset: feeAsset,
          ),
        ],
      );
      return swapPricedForm(ranked: [quote]).copyWith(
        pay: from,
        receive: to,
        inputText: max.amount.toString(),
        balance: max.amount + max.reservedForFees,
        maxApplied: max,
      );
    }

    testWidgets('a native coin says what it kept back for fees', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(SwapMaxAmount(amount: d('1.99'), reservedForFees: d('0.01'))),
      );

      expect(lines(tester), [
        'Max uses 1.99 ETH. We kept 0.01 ETH for network fees.',
      ]);
    });

    testWidgets('a route\'s fee charged on top is named with any gas', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('1.9973'),
            reservedForFees: d('0.0027'),
            feeAsset: eth,
            reserveCovers: SwapMaxReserve.networkAndProviderFees,
          ),
        ),
      );
      expect(lines(tester), [
        'Max uses 1.9973 ETH. We kept 0.0027 ETH for network and provider '
            'fees.',
      ]);

      // A token's gas is paid in its network's coin: the fee stands alone.
      final token = SwapMaxAmount(
        amount: d('498.8'),
        reservedForFees: d('1.2'),
        feeAsset: usdc,
        reserveCovers: SwapMaxReserve.providerFees,
      );
      await pump(tester, maxed(token, pay: usdc, receive: eth));
      expect(lines(tester), [
        'Max uses 498.8 USDC. We kept 1.2 USDC for provider fees.',
      ]);
    });

    testWidgets('a reserve held in another coin is given in that coin', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('100'),
            reservedForFees: d('0.002'),
            feeAsset: eth,
          ),
          pay: usdc,
          receive: eth,
        ),
      );

      expect(lines(tester), [
        'Max uses 100 USDC. We kept 0.002 ETH for network fees.',
      ]);
    });

    testWidgets('a token says its fees are paid in the network coin', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(amount: d('100'), reservedForFees: d('0')),
          pay: usdc,
          receive: eth,
        ),
      );

      expect(lines(tester), [
        'Max uses 100 USDC. Network fees are paid separately in ETH.',
      ]);
    });

    testWidgets('an order-book token says it kept the trading fee', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('4.042603'),
            reservedForFees: d('0.080853'),
            feeAsset: usdc,
            reserveCovers: SwapMaxReserve.tradingFee,
          ),
          pay: usdc,
          receive: eth,
        ),
      );

      expect(lines(tester), [
        'Max uses 4.0426 USDC. We kept 0.08086 USDC for the trading fee.',
      ]);
    });

    testWidgets('an order-book coin says it kept trading and network fees', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('0.49'),
            reservedForFees: d('0.0101'),
            feeAsset: btc,
            reserveCovers: SwapMaxReserve.tradingAndNetworkFees,
          ),
          pay: btc,
        ),
      );

      expect(lines(tester), [
        'Max uses 0.49 BTC. We kept 0.0101 BTC for trading and network fees.',
      ]);
    });

    testWidgets('a coin with nothing kept back says it is the whole balance', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('0.5'),
            reservedForFees: d('0'),
            reserveCovers: SwapMaxReserve.tradingAndNetworkFees,
          ),
          pay: btc,
        ),
      );

      expect(lines(tester), ['Max uses 0.5 BTC, your whole balance.']);
    });

    testWidgets('an amount capped at the largest offer says so', (
      tester,
    ) async {
      await pump(
        tester,
        maxed(
          SwapMaxAmount(
            amount: d('0.5'),
            reservedForFees: d('0.01'),
            offerLimit: true,
          ),
          pay: btc,
        ),
      );

      expect(lines(tester), ['Max uses 0.5 BTC, the largest offer right now.']);
    });
  });

  testWidgets('without a market price, what is still known is said', (
    tester,
  ) async {
    await pump(
      tester,
      swapPricedForm(ranked: [quoteOf(pricing: pricingOf(expected: null))]),
    );

    expect(lines(tester), [
      'Price estimate unavailable. Token amounts, minimum received, and costs '
          'remain available.',
    ]);
    // The receive side too, where its dollar value would be.
    expect(find.text('Price estimate unavailable'), findsOneWidget);
  });

  testWidgets('while the assets load the form says it is looking', (
    tester,
  ) async {
    await pump(
      tester,
      swapBaseForm().copyWith(loadingAssets: true),
      settle: false,
    );

    expect(lines(tester), ['Checking what this wallet can swap…']);
  });

  testWidgets('short of the network coin, the fees and holding are given', (
    tester,
  ) async {
    final quote = quoteOf(
      from: usdc,
      to: eth,
      sell: '100',
      expected: '0.033',
      guaranteed: '0.032',
      fees: [
        SwapFeeComponent(
          kind: SwapFeeKind.network,
          amount: d('0.0015'),
          deductedFromReceive: false,
          asset: eth,
        ),
        // Already out of what arrives, so not needed up front.
        SwapFeeComponent(
          kind: SwapFeeKind.network,
          amount: d('0.0005'),
          deductedFromReceive: true,
          asset: eth,
        ),
        SwapFeeComponent(
          kind: SwapFeeKind.swap,
          amount: d('0.3'),
          deductedFromReceive: false,
          asset: usdc,
        ),
      ],
    );
    await pump(
      tester,
      swapPricedForm(ranked: [quote]).copyWith(
        pay: usdc,
        receive: eth,
        inputText: '100',
        balance: d('500'),
        feeBalance: d('0.00012'),
        issue: SwapFormIssue.insufficientForFees,
      ),
    );

    expect(lines(tester), [
      'You need about 0.0015 ETH for network fees. This address has '
          '0.00012 ETH.',
    ]);
    expect(
      find.text('Bridge USDC from Solana to ETH on Ethereum'),
      findsOneWidget,
    );
    expect(swapPrimaryLabel(tester), 'Not enough ETH');
  });

  testWidgets('the fees needed count a provider fee in that coin, and say so', (
    tester,
  ) async {
    SwapFeeComponent fee(SwapFeeKind kind, String amount) => SwapFeeComponent(
      kind: kind,
      amount: d(amount),
      deductedFromReceive: false,
      asset: eth,
    );
    final quote = quoteOf(
      from: usdc,
      to: eth,
      fees: [
        fee(SwapFeeKind.network, '0.0015'),
        fee(SwapFeeKind.approvalNetwork, '0.0005'),
        fee(SwapFeeKind.swap, '0.001'),
      ],
    );
    await pump(
      tester,
      swapPricedForm(ranked: [quote]).copyWith(
        pay: usdc,
        receive: eth,
        feeBalance: d('0.00012'),
        issue: SwapFormIssue.insufficientForFees,
      ),
    );

    expect(lines(tester), [
      'You need about 0.003 ETH for network and provider fees. This address '
          'has 0.00012 ETH.',
    ]);
  });

  testWidgets('a quiet re-price says it is checking under the option', (
    tester,
  ) async {
    await pump(
      tester,
      swapPricedForm().copyWith(evaluation: SwapEvaluationStatus.checking),
      settle: false,
    );

    // Said in the option's own strip, where its coming and going moves
    // nothing, rather than as a line of its own.
    expect(lines(tester), isEmpty);
    expect(
      find.descendant(
        of: find.byType(SwapQuoteStrip),
        matching: find.text(LocaleKeys.swapHelperChecking.tr()),
      ),
      findsOneWidget,
    );
  });
}
