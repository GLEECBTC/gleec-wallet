part of 'unified_swap_bloc.dart';

/// Form validation and the rules that decide when a change needs consent.
extension _UnifiedSwapRules on UnifiedSwapBloc {
  void _invalidate() {
    _evaluationVersion++;
    _evaluationAlternatives = const [];
    _stopQuoteWatch();
    _debounce?.cancel();
    _refresh?.cancel();
    _expiry?.cancel();
  }

  void _stopQuoteWatch() {
    final subscription = _quoteSubscription;
    _quoteSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    _finishQuoteWatch?.call();
    _finishQuoteWatch = null;
  }

  /// Applies form validation to [next].
  UnifiedSwapState _validated(UnifiedSwapState next) {
    final issue = _issueFor(next);
    return issue == null
        ? next.copyWith(clearIssue: true)
        : next.copyWith(issue: issue);
  }

  SwapFormIssue? _issueFor(UnifiedSwapState next) {
    final pay = next.pay;
    if (pay != null && pay == next.receive) return SwapFormIssue.sameAsset;
    // Legacy assets are only sold; this catches links and side switches,
    // which bypass the picker.
    if (next.receive case final receive? when isLegacySwapAsset(receive)) {
      return SwapFormIssue.pairUnsupported;
    }
    if (next.pairSupport case final support? when !support.isSupported) {
      return SwapFormIssue.pairUnsupported;
    }
    if (_offersNone(next)) return SwapFormIssue.noOffers;
    // Signed out, nothing is active or funded, so only the amount is checked.
    if (next.signedIn) {
      if (next.inactiveAsset != null) return SwapFormIssue.assetInactive;
      // No source can price an EVM token without gas, which its approval
      // estimate needs, and asking would only spend the aggregator's
      // request budget on a failure. A TRC-20 sale that a cross-network
      // route can price is checked after the amount instead.
      if (pay?.parentId != null &&
          next.feeBalance == Decimal.zero &&
          !next.canEstimateWithoutGas) {
        return SwapFormIssue.noFeeBalance;
      }
    }

    final text = next.inputText.trim();
    if (text.isEmpty) return SwapFormIssue.amountMissing;
    final typed = Decimal.tryParse(text);
    if (typed == null) return SwapFormIssue.amountMalformed;
    if (typed <= Decimal.zero) return SwapFormIssue.amountZero;

    final amount = amountOf(next);
    if (amount == null) {
      return next.amountMode == SwapAmountMode.fiat
          ? SwapFormIssue.fiatUnavailable
          : SwapFormIssue.amountMalformed;
    }
    if (amount <= Decimal.zero) return SwapFormIssue.amountZero;
    final decimals = pay == null ? null : _decimalsOf(pay);
    if (next.amountMode == SwapAmountMode.token &&
        decimals != null &&
        amount.scale > decimals) {
      return SwapFormIssue.tooManyDecimals;
    }
    if (!next.signedIn) return SwapFormIssue.signedOut;
    // Priced as a preview, and never reviewed, until TRX arrives.
    if (pay?.parentId != null && next.feeBalance == Decimal.zero) {
      return SwapFormIssue.noFeeBalance;
    }

    final balance = next.balance;
    if (balance != null && amount > balance) return SwapFormIssue.insufficient;

    // With a priced option, its fees and refund gas must fit too.
    final quote = next.selectedQuote;
    return quote == null ? null : _shortfallOf(next, quote);
  }

  /// The balance [quote] leaves short in [next], for the amount on the form.
  SwapFormIssue? _shortfallOf(UnifiedSwapState next, SwapQuote quote) =>
      _shortfall(quote, _spendFor(next, quote), (
        balance: next.balance,
        feeBalance: next.feeBalance,
        fundingBalances: next.fundingBalances,
      ));

  /// The balance [spend] of [quote] leaves short in [held], if any: the pay
  /// asset's, of the amount with its fees and refund gas, or the network
  /// coin's, of the fees paid in it.
  SwapFormIssue? _shortfall(SwapQuote quote, SwapSpend? spend, _Held held) {
    final balance = held.balance;
    if (balance != null &&
        spend != null &&
        spend.amount + spend.fees + spend.refundReserve > balance) {
      return SwapFormIssue.insufficient;
    }
    final feeAsset = quote.from.parentId;
    final feeBalance = held.feeBalance;
    if (feeAsset != null &&
        feeBalance != null &&
        quote.fundingOnTopIn(feeAsset) > feeBalance) {
      return SwapFormIssue.insufficientForFees;
    }
    for (final asset in quote.fundingAssets) {
      if (asset == quote.from || asset == feeAsset) continue;
      final heldAmount = held.fundingBalances[asset];
      if (heldAmount != null && quote.fundingOnTopIn(asset) > heldAmount) {
        return SwapFormIssue.insufficientForFees;
      }
    }
    return null;
  }

  AssetId? _shortFundingAsset(SwapQuote quote, _Held held) {
    for (final asset in quote.fundingAssets) {
      if (asset == quote.from) continue;
      final amount = asset == quote.from.parentId
          ? held.feeBalance
          : held.fundingBalances[asset];
      if (amount == null || quote.fundingOnTopIn(asset) > amount) return asset;
    }
    return null;
  }

  /// The pair to open on: the last one swapped, or the largest holding paired
  /// with a stablecoin, or ETH and one when no holding has a value yet.
  Future<({AssetId pay, AssetId receive})?> _defaultPair(
    Set<AssetId> tradable,
  ) async {
    // Portfolio decoration must not hold up the form. Start both reads
    // together and abandon slow holdings after the cached-content budget.
    const budget = Duration(milliseconds: 300);
    Future<List<SwapHolding>> readHoldings() async {
      try {
        return await (_holdings?.call() ?? Future.value(const <SwapHolding>[]))
            .timeout(budget);
      } on Object {
        return const [];
      }
    }

    final holdingsRead = readHoldings();
    try {
      final last = await _preferences.lastPair().timeout(
        budget,
        onTimeout: () => null,
      );
      if (last != null) {
        final pay = _resolveAsset(last.from);
        final receive = _resolveAsset(last.to);
        if (pay != null &&
            receive != null &&
            tradable.contains(pay) &&
            tradable.contains(receive) &&
            !isLegacySwapAsset(receive) &&
            (!isLegacySwapAsset(pay) ||
                (await _read(pay).timeout(budget, onTimeout: () => null) ??
                        Decimal.zero) >
                    Decimal.zero)) {
          return (pay: pay, receive: receive);
        }
      }

      final holdings = await holdingsRead;
      final ranked = holdings.where((h) => tradable.contains(h.asset)).toList()
        ..sort((a, b) => b.usdValue.compareTo(a.usdValue));
      // Nothing valued says as little as a read that is slow or failed:
      // holdings carry a value only once their prices are cached.
      if (ranked.isEmpty) {
        final preferred = _resolveAsset('ETH');
        final candidates = [
          if (preferred != null && tradable.contains(preferred)) preferred,
          ...tradable.where(
            (asset) => asset != preferred && !isLegacySwapAsset(asset),
          ),
        ];
        for (final pay in candidates) {
          final receive = _partnerFor(pay, tradable);
          if (receive != null) return (pay: pay, receive: receive);
        }
        return null;
      }
      final pay = ranked.first.asset;
      final receive = _partnerFor(pay, tradable);
      return receive == null ? null : (pay: pay, receive: receive);
    } on Object {
      return null;
    }
  }
}

/// A price move may lower the minimum; costs may drift within this much
/// before the move counts as material.
final _costTolerance = Decimal.parse('0.10');
final _costToleranceUsd = Decimal.parse('0.50');

/// Whether the route's shape changed: a different kind, different steps, or
/// a different permission. Consent to the old shape does not carry over.
bool _isStructuralChange(SwapQuote accepted, SwapQuote fresh) {
  if (accepted.routeKind != fresh.routeKind) return true;
  if (accepted.hasUnverifiedAtomicApproval !=
      fresh.hasUnverifiedAtomicApproval) {
    return true;
  }
  if ((accepted.approval == null) != (fresh.approval == null)) return true;
  if ((accepted.approval?.resetsFirst ?? false) !=
      (fresh.approval?.resetsFirst ?? false)) {
    return true;
  }
  final before = accepted.stages.map((s) => (s.kind, s.network)).toList();
  final after = fresh.stages.map((s) => (s.kind, s.network)).toList();
  if (before.length != after.length) return true;
  for (var i = 0; i < before.length; i++) {
    if (before[i] != after[i]) return true;
  }
  return false;
}

/// Whether the numbers moved against the user by enough to ask again.
///
/// Any drop in the guaranteed minimum is material: a swap that silently
/// delivers less than the figure someone agreed to is the failure this flow
/// exists to prevent. Costs may drift a little, not a lot.
bool _isMaterialChange(
  SwapQuote accepted,
  SwapQuote fresh, {
  required Decimal? Function(AssetId asset) usdPrice,
}) {
  if (fresh.guaranteedReceive < accepted.guaranteedReceive) return true;
  if (_heldForFeesRose(accepted, fresh, usdPrice)) return true;
  // Fees not read for the review are new at any amount.
  if (!accepted.feesKnown) return fresh.fees.isNotEmpty;
  final before = accepted.pricing.totalCostUsd;
  final after = fresh.pricing.totalCostUsd;
  // Agreed without a dollar total, the costs are compared as the review
  // gave them. Asking whenever a total is unknown would ask on every start
  // for a coin with no dollar price, as GLEEC is today.
  if (before == null) return _feesRose(accepted, fresh);
  if (after == null) return false;
  return _rose(before, after);
}

/// Whether [fresh] needs more held for its fees than [accepted] did, in a
/// new coin or by more than costs may drift. Whether the wallet holds it is
/// checked apart, for any rise.
///
/// A Solana order keeps the exact comparison: its funding can show in this
/// figure alone, with no fee line beside it, and the order is checked
/// against it to the unit when sent.
bool _heldForFeesRose(
  SwapQuote accepted,
  SwapQuote fresh,
  Decimal? Function(AssetId asset) usdPrice,
) {
  final exact = [
    accepted.from,
    accepted.to,
    fresh.from,
    fresh.to,
  ].any(isSolanaTradingAsset);
  for (final MapEntry(key: asset, value: now)
      in fresh.requiredFeeBalances.entries) {
    final was = accepted.requiredFeeBalances[asset];
    if (was == null) {
      if (now > Decimal.zero) return true;
      continue;
    }
    if (now <= was) continue;
    if (exact) return true;
    final price = usdPrice(asset);
    final rose = price == null || price <= Decimal.zero
        ? now > was * (Decimal.one + _costTolerance)
        : _rose(was * price, now * price);
    if (rose) return true;
  }
  return false;
}

bool _rose(Decimal before, Decimal after) {
  final increase = after - before;
  return increase > _costToleranceUsd && increase > before * _costTolerance;
}

/// Whether the fees priced wherever they are charged rose by [_rose]
/// together, or another is in a new token or over 10% more of one.
bool _feesRose(SwapQuote accepted, SwapQuote fresh) {
  final before = _feesByToken(accepted);
  final after = _feesByToken(fresh);
  var usdBefore = Decimal.zero;
  var usdAfter = Decimal.zero;
  for (final token in {...before.keys, ...after.keys}) {
    final was = before[token];
    final now = after[token];
    if ((was == null || was.usd != null) && (now == null || now.usd != null)) {
      usdBefore += was?.usd ?? Decimal.zero;
      usdAfter += now?.usd ?? Decimal.zero;
    } else if (now != null &&
        (was == null ||
            now.amount > was.amount * (Decimal.one + _costTolerance))) {
      return true;
    }
  }
  return _rose(usdBefore, usdAfter);
}

/// [quote]'s fees summed per token, with their dollar value when each of
/// them has one.
Map<Object, ({Decimal amount, Decimal? usd})> _feesByToken(SwapQuote quote) {
  final totals = <Object, ({Decimal amount, Decimal? usd})>{};
  for (final fee in quote.fees) {
    final token = fee.asset ?? fee.symbol ?? '';
    final sum = totals[token];
    final sumUsd = sum?.usd;
    final usd = fee.usdValue;
    totals[token] = (
      amount: (sum?.amount ?? Decimal.zero) + fee.amount,
      usd: sum == null
          ? usd
          : (sumUsd == null || usd == null ? null : sumUsd + usd),
    );
  }
  return totals;
}

const _stablecoins = {'USDT', 'USDC', 'DAI'};

bool _isStable(AssetId asset) =>
    _stablecoins.contains(asset.symbol.configSymbol.toUpperCase());

/// A stablecoin on the same network as [pay]; for a stablecoin, the
/// network's own coin. Never a legacy asset.
AssetId? _partnerFor(AssetId pay, Set<AssetId> tradable) {
  final network = pay.parentId ?? pay;
  final candidates = tradable.where((a) => !isLegacySwapAsset(a)).toSet();
  if (_isStable(pay)) {
    if (candidates.contains(network) && network != pay) return network;
    return candidates.where((a) => !_isStable(a) && a != pay).firstOrNull;
  }
  final sameNetwork = candidates.where(
    (a) => _isStable(a) && (a.parentId ?? a) == network,
  );
  return sameNetwork.firstOrNull ??
      candidates.where((a) => _isStable(a) && a != pay).firstOrNull;
}
