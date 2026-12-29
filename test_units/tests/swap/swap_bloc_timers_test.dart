import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_bloc.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_event.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_state.dart';
import 'package:web_dex/shared/swap/swap_quote.dart';
import 'package:web_dex/shared/swap/swap_quote_failure.dart';

import 'swap_bloc_fakes.dart';
import 'swap_test_fixtures.dart';

/// Covers what keeps a price fresh and what stops it: the refresh and
/// expiry timers, being on screen, trading availability, and balances.
void main() {
  group('refreshing', () {
    swapBlocTest('timers that fire with nothing priced change nothing', (h) {
      final bloc = h.build();
      final states = h.record(bloc);
      for (final kind in UnifiedSwapTimerKind.values) {
        bloc.add(UnifiedSwapTimerFired(kind));
      }
      h.settle();

      expect(states, everyElement(const UnifiedSwapState()));
      expect(bloc.state, const UnifiedSwapState());
      expect(h.routed.requests, isEmpty);
    });

    swapBlocTest('an idle form stops re-pricing, and prices on return', (h) {
      final bloc = h.open(bloc: h.build(idleLimit: const Duration(minutes: 2)));
      h.elapse(const Duration(minutes: 2));
      expect(h.routed.requests, hasLength(4));

      h.elapse(const Duration(minutes: 1));
      expect(h.routed.requests, hasLength(4));
      expect(bloc.state.evaluation, SwapEvaluationStatus.expired);

      bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
      h.settle();
      expect(h.routed.requests, hasLength(5));
      expect(bloc.state.evaluation, SwapEvaluationStatus.ready);
    });

    swapBlocTest('a hidden form waits, and resumes when shown again', (h) {
      final bloc = h.open()
        ..add(const UnifiedSwapVisibilityChanged(visible: false));
      h.elapse(const Duration(seconds: 40));
      expect(h.routed.requests, hasLength(1));

      bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
      h.settle();
      expect(h.routed.requests, hasLength(2));
      expect(bloc.state.evaluation, SwapEvaluationStatus.ready);
    });

    swapBlocTest('a price shown again is renewed at its refresh age', (h) {
      final bloc = h.open()
        ..add(const UnifiedSwapVisibilityChanged(visible: false));
      h.elapse(const Duration(seconds: 10));
      bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
      h.elapse(const Duration(seconds: 19));
      expect(h.routed.requests, hasLength(1));

      h.elapse(const Duration(seconds: 1));
      expect(h.routed.requests, hasLength(2));
    });

    swapBlocTest('a price reused from moments ago is renewed on time', (h) {
      // A reused answer keeps the time it was priced at, so it is renewed
      // when that price reaches the refresh age.
      var age = const Duration(seconds: 10);
      h.routed.respond = (request) => [
        SwapQuoteAvailable(
          quoteOf(
            id: 'routed-${request.amount}',
            from: request.from,
            to: request.to,
            sell: request.amount.toString(),
            quotedAt: h.now().subtract(age),
          ),
        ),
      ];
      h.open();
      age = Duration.zero;
      h.elapse(const Duration(seconds: 19));
      expect(h.routed.requests, hasLength(1));

      h.elapse(const Duration(seconds: 1));
      expect(h.routed.requests, hasLength(2));
    });

    swapBlocTest('a price already past its refresh age is not re-asked', (h) {
      // A source whose clock runs behind: every answer looks old. Renewing
      // each one at once would ask again and again.
      h.routed.respond = (request) => [
        SwapQuoteAvailable(
          quoteOf(
            id: 'routed-${request.amount}',
            from: request.from,
            to: request.to,
            sell: request.amount.toString(),
            quotedAt: h.now().subtract(const Duration(seconds: 40)),
          ),
        ),
      ];
      final bloc = h.open();
      h.elapse(const Duration(minutes: 1));

      expect(h.routed.requests, hasLength(1));
      expect(bloc.state.evaluation, SwapEvaluationStatus.expired);
    });

    swapBlocTest(
      'a price shown again late in its life is renewed before it expires',
      (h) {
        final bloc = h.open()
          ..add(const UnifiedSwapVisibilityChanged(visible: false));
        h.elapse(const Duration(seconds: 45));
        bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
        h.elapse(const Duration(seconds: 20));

        expect(bloc.state.evaluation, SwapEvaluationStatus.ready);
      },
    );

    swapBlocTest('a price that aged while the device slept is renewed', (h) {
      final bloc = h.open()
        ..add(const UnifiedSwapForegroundChanged(foreground: false));
      h.settle();
      h.skew = const Duration(minutes: 3);
      bloc.add(const UnifiedSwapForegroundChanged(foreground: true));
      h.settle();

      expect(h.routed.requests, hasLength(2));
      expect(bloc.state.selectedQuote!.quotedAt, h.now());
    });

    swapBlocTest('coming back to the review leaves its price alone', (h) {
      final bloc = h.inReview()
        ..add(const UnifiedSwapVisibilityChanged(visible: false));
      h.settle();
      h.skew = const Duration(minutes: 3);
      bloc.add(const UnifiedSwapVisibilityChanged(visible: true));
      h.settle();

      expect(h.routed.requests, hasLength(1));
      expect(bloc.state.view, UnifiedSwapView.review);
    });

    swapBlocTest('a refresh due during a rate-limit pause waits', (h) {
      final bloc = h.open(
        bloc: h.build(refreshInterval: const Duration(seconds: 10)),
      );
      h.routed
        ..respond = null
        ..results = [rejected(SwapQuoteFailureKind.rateLimited)];
      h.elapse(const Duration(seconds: 10));
      expect(bloc.state.rateLimitedUntil, isNotNull);

      bloc
        ..add(const UnifiedSwapVisibilityChanged(visible: false))
        ..add(const UnifiedSwapVisibilityChanged(visible: true));
      h.elapse(const Duration(seconds: 19));

      expect(h.routed.requests, hasLength(2));
    });

    swapBlocTest('a price that lands after the form closes starts no timer', (
      h,
    ) {
      final bloc = h.open(
        bloc: h.build(refreshInterval: const Duration(seconds: 10)),
      );
      h.routed.gate = Completer<void>();
      h.elapse(const Duration(seconds: 10));
      expect(h.routed.requests, hasLength(2));

      unawaited(bloc.close());
      h.routed.gate!.complete();
      h.settle();
      // A refresh or expiry timer started now would add to the closed bloc.
      h.elapse(const Duration(minutes: 5));
    });

    swapBlocTest(
      'a refresh already queued when the form closes asks for no price',
      (h) {
        final bloc = h.open()
          ..add(const UnifiedSwapTimerFired(UnifiedSwapTimerKind.refresh));
        unawaited(bloc.close());
        h.settle();
      },
    );

    swapBlocTest('the review is never re-priced behind the user', (h) {
      final bloc = h.inReview();
      h.elapse(const Duration(seconds: 59));
      expect(h.routed.requests, hasLength(1));
      expect(bloc.state.review!.status, SwapReviewStatus.ready);

      h.elapse(const Duration(seconds: 1));
      expect(bloc.state.review!.status, SwapReviewStatus.expired);
      expect(bloc.state.review!.canStart, isFalse);
    });

    group('an option picked when none could be preselected', () {
      /// Two options whose costs are unpriced, so neither is chosen for the
      /// user.
      UnifiedSwapBloc unranked(SwapBlocHarness h) {
        SwapQuoteAvailable option(String id, String guaranteed) =>
            SwapQuoteAvailable(
              quoteOf(
                id: id,
                guaranteed: guaranteed,
                fees: [feeOf(asset: btc, usd: null)],
                quotedAt: h.now(),
              ),
            );
        h.routed.respond = (request) => [
          option('a', '2985'),
          option('b', '2980'),
        ];
        final bloc = h.open();
        expect(bloc.state.selectedId, isNull);
        return bloc..add(const UnifiedSwapOptionSelected('b'));
      }

      swapBlocTest('is renewed at its refresh age', (h) {
        final bloc = unranked(h);
        h.elapse(const Duration(seconds: 30));

        expect(h.routed.requests, hasLength(2));
        expect(bloc.state.selectedId, 'b');
      });

      swapBlocTest('expires when it is not kept fresh', (h) {
        h.balances[eth] = d('0.5');
        final bloc = unranked(h);
        h.elapse(SwapQuote.lifetime);

        expect(bloc.state.evaluation, SwapEvaluationStatus.expired);
        expect(h.routed.requests, hasLength(1));
      });
    });
  });

  group('trading availability', () {
    swapBlocTest('an unchanged report changes nothing', (h) {
      final bloc = h.open();
      final states = h.record(bloc);
      bloc.add(
        const UnifiedSwapCapabilitiesChanged(
          tradingEnabled: true,
          clockValid: true,
        ),
      );
      h.settle();

      expect(states, isEmpty);
      expect(h.routed.requests, hasLength(1));
    });

    swapBlocTest('trading switched back on resumes the existing quote clock', (
      h,
    ) {
      final bloc = h.open()
        ..add(
          const UnifiedSwapCapabilitiesChanged(
            tradingEnabled: false,
            clockValid: true,
          ),
        );
      h.settle();
      expect(bloc.state.canReview, isFalse);

      bloc.add(
        const UnifiedSwapCapabilitiesChanged(
          tradingEnabled: true,
          clockValid: true,
        ),
      );
      h.settle();

      expect(h.routed.requests, hasLength(1));
      expect(bloc.state.canReview, isTrue);
      h.elapse(const Duration(seconds: 30));
      expect(h.routed.requests, hasLength(2));
      expect(h.routed.requests.last.automatic, isTrue);
    });

    swapBlocTest('policy readiness resumes a first price it had blocked', (h) {
      final bloc = h.open(
        bloc: h.build()
          ..add(
            const UnifiedSwapCapabilitiesChanged(
              tradingEnabled: false,
              tradingStatusLoading: true,
              clockValid: true,
            ),
          ),
      );
      expect(h.routed.requests, isEmpty);
      bloc.add(
        const UnifiedSwapCapabilitiesChanged(
          tradingEnabled: true,
          clockValid: true,
        ),
      );
      h.settle();

      expect(h.routed.requests, hasLength(1));
      expect(h.routed.requests.single.automatic, isTrue);
      expect(bloc.state.canReview, isTrue);
    });

    swapBlocTest('a clock report is kept, and only the form prices', (h) {
      final bloc = h.inReview()
        ..add(
          const UnifiedSwapCapabilitiesChanged(
            tradingEnabled: true,
            clockValid: false,
          ),
        );
      h.settle();

      expect(bloc.state.clockValid, isFalse);
      expect(h.routed.requests, hasLength(1));
    });

    swapBlocTest(
      'a sign-out still reading balances as the form closes asks for no offers',
      (h) {
        final bloc = h.open();
        h.balanceGate = Completer<void>();
        bloc.add(
          const UnifiedSwapCapabilitiesChanged(
            tradingEnabled: true,
            clockValid: true,
            signedIn: false,
          ),
        );
        h.settle();

        unawaited(bloc.close());
        h.balanceGate!.complete();
        h.settle();
      },
    );
  });

  group('balances and addresses', () {
    swapBlocTest('fresh balances check the amount again', (h) {
      final bloc = h.open();
      h.balances[eth] = d('0.5');
      bloc.add(const UnifiedSwapBalancesRefreshed());
      h.settle();

      expect(bloc.state.balance, d('0.5'));
      expect(bloc.state.issue, SwapFormIssue.insufficient);
    });

    for (final (name, away, back) in [
      (
        'the app',
        const UnifiedSwapForegroundChanged(foreground: false),
        const UnifiedSwapForegroundChanged(foreground: true),
      ),
      (
        'the form',
        const UnifiedSwapVisibilityChanged(visible: false),
        const UnifiedSwapVisibilityChanged(visible: true),
      ),
    ]) {
      swapBlocTest('a balance is read again when $name comes back', (h) {
        final bloc = h.open()..add(away);
        h.settle();
        h.balances[eth] = d('0.5');

        bloc.add(back);
        h.settle();

        expect(bloc.state.balance, d('0.5'));
        expect(bloc.state.issue, SwapFormIssue.insufficient);
      });
    }

    swapBlocTest('a balance is read again when the amount is edited', (h) {
      final bloc = h.open();
      h.balances[eth] = d('0.5');

      bloc.add(const UnifiedSwapAmountChanged('0.8'));
      h.settle();

      expect(bloc.state.balance, d('0.5'));
      expect(bloc.state.issue, SwapFormIssue.insufficient);
    });

    for (final (name, change) in [
      (
        'on coming back',
        <UnifiedSwapEvent>[
          const UnifiedSwapForegroundChanged(foreground: false),
          const UnifiedSwapForegroundChanged(foreground: true),
        ],
      ),
      ('on an edit', <UnifiedSwapEvent>[const UnifiedSwapAmountChanged('120')]),
      (
        'on a balance refresh',
        <UnifiedSwapEvent>[const UnifiedSwapBalancesRefreshed()],
      ),
    ]) {
      swapBlocTest('gas that arrived $name prices the form', (h) {
        h.balances[eth] = d('0');
        final bloc = h.open(pay: 'USDC-ERC20', receive: 'ETH', amount: '100');
        expect(bloc.state.issue, SwapFormIssue.noFeeBalance);
        expect(h.routed.requests, isEmpty);

        h.balances[eth] = d('1');
        change.forEach(bloc.add);
        h.settle();

        expect(bloc.state.issue, isNull);
        expect(bloc.state.evaluation, SwapEvaluationStatus.ready);
        expect(h.routed.requests, hasLength(1));
      });
    }

    swapBlocTest(
      'unknown funding allows quotes but requires retry before review',
      (h) {
        h.unreadableBalances.add(eth);
        final bloc = h.open();

        expect(bloc.state.balance, isNull);
        expect(bloc.state.issue, isNull);
        expect(bloc.state.evaluation, SwapEvaluationStatus.ready);
        expect(bloc.state.selectedQuote, isNotNull);
        expect(h.routed.requests, hasLength(1));
        expect(bloc.state.fundingFailedAsset, eth);
        expect(bloc.state.canReview, isFalse);
        bloc.add(const UnifiedSwapReviewOpened());
        h.settle();
        expect(bloc.state.view, UnifiedSwapView.form);
        expect(h.routedExecutor.started, isEmpty);

        h.unreadableBalances.remove(eth);
        bloc.add(const UnifiedSwapBalancesRefreshed());
        h.settle();
        expect(bloc.state.fundingFailedAsset, isNull);
        expect(bloc.state.canReview, isTrue);
        expect(h.routed.requests, hasLength(1));
      },
    );

    swapBlocTest('a balance read for a replaced asset is dropped', (h) {
      final bloc = h.open();
      final states = h.record(bloc);
      h
        ..balanceGate = Completer<void>()
        ..balances[eth] = d('0.123');
      bloc
        ..add(const UnifiedSwapBalancesRefreshed())
        ..add(UnifiedSwapPayAssetChanged(btc));
      h.settle();

      h.balanceGate!.complete();
      h.settle();

      expect(bloc.state.balance, d('1'));
      expect(states.where((s) => s.balance == d('0.123')), isEmpty);
    });

    swapBlocTest('an address that cannot be read is left out', (h) {
      h.unreadableAddresses.add(usdc);
      final bloc = h.open();

      expect(bloc.state.payAddress, 'address-of-ETH');
      expect(bloc.state.receiveAddress, isNull);
    });
  });
}
