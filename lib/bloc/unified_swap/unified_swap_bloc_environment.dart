part of 'unified_swap_bloc.dart';

/// Where the form is shown, who is signed in, and what the wallet holds.
extension _UnifiedSwapEnvironment on UnifiedSwapBloc {
  bool get _present => _visible && _foreground;

  Future<void> _onVisibilityChanged(
    UnifiedSwapVisibilityChanged event,
    Emitter<UnifiedSwapState> emit,
  ) async {
    final wasPresent = _present;
    _visible = event.visible;
    if (!_visible && !_startInDoubt) {
      // Switching tabs keeps this BLoC alive but removes the confirming form.
      // Revoke preparation without treating an engine dispatch as cancelled.
      // Read before the bump, which ends the legal wait it would report.
      final preparing =
          _waitingForLegalSubmission ||
          state.review?.status == SwapReviewStatus.revalidating;
      _startVersion++;
      if (preparing) {
        emit(state.copyWith(view: UnifiedSwapView.form, clearReview: true));
      }
    }
    await _onPresenceChanged(emit, wasPresent: wasPresent);
  }

  Future<void> _onForegroundChanged(
    UnifiedSwapForegroundChanged event,
    Emitter<UnifiedSwapState> emit,
  ) async {
    final wasPresent = _present;
    _foreground = event.foreground;
    await _onPresenceChanged(emit, wasPresent: wasPresent);
  }

  Future<void> _onPresenceChanged(
    Emitter<UnifiedSwapState> emit, {
    required bool wasPresent,
  }) async {
    if (!_present) {
      _refresh?.cancel();
      _offersWatch?.cancel();
      return;
    }
    _onShown();
    // Funds may have moved while the form was away.
    if (!wasPresent) await _reloadBalances(emit);
  }

  /// [_loadBalances], pricing the form if the balances lift what stopped
  /// it being priced.
  Future<void> _reloadBalances(
    Emitter<UnifiedSwapState> emit, {
    bool immediate = true,
  }) async {
    final blocked = !state.canRequestPrice;
    await _loadBalances(emit);
    if (blocked && state.view == UnifiedSwapView.form) {
      _scheduleEvaluation(immediate: immediate);
    }
  }

  void _onShown() {
    if (state.view != UnifiedSwapView.form) return;
    if (state.issue == SwapFormIssue.noOffers || _offersUnknown(state)) {
      add(const UnifiedSwapOffersRequested(quiet: true));
      return;
    }
    final quote = state.selectedQuote;
    final stale =
        state.evaluation == SwapEvaluationStatus.expired ||
        (quote != null && quote.isExpiredAt(_now()));
    if (stale && _keepsFresh) {
      add(const UnifiedSwapEvaluationRequested());
    } else if (quote == null && state.evaluation == SwapEvaluationStatus.idle) {
      // Left unpriced while away, as by a session that began meanwhile.
      _scheduleEvaluation(immediate: true, quiet: true);
    } else {
      _armTimers(quote, shownAgain: true);
    }
  }

  Future<void> _onSessionInvalidated(
    UnifiedSwapSessionInvalidated event,
    Emitter<UnifiedSwapState> emit,
  ) async {
    if (_closing || isClosed || emit.isDone) return;
    _invalidate();
    final epoch = ++_walletEpoch;
    // A preparation under way read the session this replaces.
    _preparationVersion++;
    _startVersion++;
    _legalVersion++;
    _legalSubmissionVersion = null;
    _reviewSubmission = null;
    _quoteScope = Object();
    _resolvedSpendDecimals.clear();
    // This is a different wallet context, not cancellation of the old engine
    // operation. The registry owns recovery; none of its prior UI belongs here.
    emit(
      _validated(
        state.copyWith(
          view: UnifiedSwapView.form,
          clearReview: true,
          clearActiveExecution: true,
          clearQuotes: true,
          clearSelectedId: true,
          clearFailure: true,
          clearMaxApplied: true,
          checkingMax: false,
          // Still due from the first catalog read while the assets load.
          preparingAssets: state.loadingAssets ? null : false,
          clearPreparationFailure: true,
          clearBalance: true,
          clearFeeBalance: true,
          clearPayAddress: true,
          clearReceiveAddress: true,
          evaluation: SwapEvaluationStatus.idle,
          structuralNotice: false,
          sessionReady: _registry.acceptsSubmissions,
        ),
      ),
    );
    if (state.loadingAssets) {
      // The first catalog read prepares the pair once it lands, reading again
      // for this session if it began for the last one.
      if (!_catalogLoading) add(const UnifiedSwapStarted());
      return;
    }
    // The unit too: a sign-in's own preparation, cut short by its session
    // arriving, was still choosing one for the empty field.
    await _preparePair(
      emit,
      chooseMode: state.inputText.isEmpty,
      automatic: true,
    );
    if (_closing || emit.isDone || epoch != _walletEpoch) return;
    if (_present) add(const UnifiedSwapOffersRequested(quiet: true));
  }

  Future<void> _onCapabilitiesChanged(
    UnifiedSwapCapabilitiesChanged event,
    Emitter<UnifiedSwapState> emit,
  ) async {
    if (event.tradingEnabled == state.tradingEnabled &&
        event.tradingStatusLoading == state.tradingStatusLoading &&
        event.tradingStatusUnavailable == state.tradingStatusUnavailable &&
        event.clockValid == state.clockValid &&
        event.signedIn == state.signedIn &&
        event.hardwareWallet == state.hardwareWallet) {
      return;
    }
    final signingChanged = event.signedIn != state.signedIn;
    final becameAllowed = !state.tradingEnabled && event.tradingEnabled;
    if (!signingChanged) {
      // Periodic policy refreshes must not discard the accepted snapshot.
      // Start stays disabled through pending or unavailable lookups. Only a
      // resolved restriction returns to the form. Never hide an unanswered
      // engine start.
      final pauseReview =
          !event.tradingEnabled &&
          (event.tradingStatusLoading || event.tradingStatusUnavailable) &&
          !event.hardwareWallet &&
          state.view == UnifiedSwapView.review &&
          !_startInDoubt;
      final leaveReview =
          !event.tradingEnabled &&
          !pauseReview &&
          state.view == UnifiedSwapView.review &&
          !_startInDoubt;
      if (leaveReview || pauseReview) _startVersion++;
      emit(
        state.copyWith(
          tradingEnabled: event.tradingEnabled,
          tradingStatusLoading: event.tradingStatusLoading,
          tradingStatusUnavailable: event.tradingStatusUnavailable,
          clockValid: event.clockValid,
          hardwareWallet: event.hardwareWallet,
          view: leaveReview ? UnifiedSwapView.form : null,
          clearReview: leaveReview,
          // An interrupted re-price must not resume a prior Start request
          // when policy becomes ready; require an explicit refresh instead.
          review:
              pauseReview &&
                  state.review?.status == SwapReviewStatus.revalidating
              ? state.review!.copyWith(status: SwapReviewStatus.expired)
              : null,
        ),
      );
    } else {
      // Signed-out looks have no fees; signed-in quotes and balances are that
      // wallet's. A start in doubt keeps its review: its answer must be seen.
      _invalidate();
      _walletEpoch++;
      _preparationVersion++;
      _amountModeVersion++;
      _quoteScope = Object();
      _fiatDraft = null;
      _resolvedSpendDecimals.clear();
      final leaveReview =
          state.view == UnifiedSwapView.review && !_startInDoubt;
      if (leaveReview) _startVersion++;
      emit(
        _validated(
          state.copyWith(
            tradingEnabled: event.tradingEnabled,
            tradingStatusLoading: event.tradingStatusLoading,
            tradingStatusUnavailable: event.tradingStatusUnavailable,
            clockValid: event.clockValid,
            signedIn: event.signedIn,
            hardwareWallet: event.hardwareWallet,
            view: leaveReview ? UnifiedSwapView.form : null,
            clearReview: leaveReview,
            evaluation: SwapEvaluationStatus.idle,
            clearQuotes: true,
            clearSelectedId: true,
            clearFailure: true,
            clearMaxApplied: true,
            checkingMax: false,
            preparingAssets: false,
            clearPreparationFailure: true,
            clearBalance: true,
            clearFeeBalance: true,
            clearPayAddress: true,
            clearReceiveAddress: true,
          ),
        ),
      );
      await _preparePair(emit, chooseMode: state.inputText.isEmpty);
    }
    if (!signingChanged && becameAllowed && state.inactiveAsset != null) {
      await _preparePair(emit, chooseMode: state.inputText.isEmpty);
    }
    if (event.tradingEnabled &&
        state.view == UnifiedSwapView.form &&
        _present &&
        (signingChanged || _now().difference(_lastInteraction) < _idleLimit)) {
      // Signing in makes the wallet's own orders known, and those are no
      // counterparty.
      add(const UnifiedSwapOffersRequested(quiet: true));
      final quote = state.selectedQuote;
      if (quote != null) {
        // Resume the quote's existing clock. The refresh timer checks idle,
        // visibility and backoff, and marks any request as automatic.
        _armTimers(quote, shownAgain: true);
      } else if (state.evaluation == SwapEvaluationStatus.idle) {
        // A lookup may have blocked the first price. A recovery must never
        // count as a user interaction or retry a failed quote on its own.
        _scheduleEvaluation(immediate: true, quiet: true);
      }
    }
  }

  Future<void> _onBalancesRefreshed(
    UnifiedSwapBalancesRefreshed event,
    Emitter<UnifiedSwapState> emit,
  ) {
    // When gas arrives, resume the blocked quote just as on returning to the form.
    if (state.issue == SwapFormIssue.noFeeBalance) return _reloadBalances(emit);
    return _loadBalances(emit);
  }

  Future<void> _loadBalances(Emitter<UnifiedSwapState> emit) async {
    final readVersion = ++_balanceReadVersion;
    final pay = state.pay;
    if (pay == null) {
      emit(state.copyWith(clearBalance: true, clearFeeBalance: true));
      return;
    }
    final epoch = _walletEpoch;
    final preparation = _preparationVersion;
    final held = await _heldOf(pay, quote: state.selectedQuote);
    if (preparation != _preparationVersion ||
        readVersion != _balanceReadVersion) {
      return;
    }
    _showHeld(emit, pay, epoch, held);
    _requestMissingFunding();
  }

  /// A quote can name a fee coin outside the selected pair (for example a
  /// provider fee). Read it when that quote becomes selected, before review.
  void _requestMissingFunding() {
    final quote = state.selectedQuote;
    if (!state.signedIn ||
        quote == null ||
        state.view != UnifiedSwapView.form ||
        state.preparationFailedAsset != null) {
      return;
    }
    final unread = quote.fundingAssets.where(
      (asset) => state.fundingBalances[asset] == null,
    );
    if (unread.isNotEmpty) {
      add(const UnifiedSwapBalancesRefreshed());
    }
  }

  Future<_Held> _heldOf(AssetId asset, {SwapQuote? quote}) async {
    final receive = quote?.to ?? state.receive;
    final assets = <AssetId>{
      asset,
      if (asset.parentId != null) asset.parentId!,
      if (receive != null) receive,
      if (receive?.parentId != null) receive!.parentId!,
      ...?quote?.fundingAssets,
    }.toList();
    final readings = await Future.wait(assets.map(_read));
    final funding = Map<AssetId, Decimal?>.fromIterables(assets, readings);
    return (
      balance: funding[asset],
      feeBalance: funding[asset.parentId],
      fundingBalances: Map<AssetId, Decimal?>.unmodifiable(funding),
    );
  }

  void _showHeld(
    Emitter<UnifiedSwapState> emit,
    AssetId pay,
    int epoch,
    _Held held,
  ) {
    if (_closing ||
        isClosed ||
        emit.isDone ||
        state.pay != pay ||
        epoch != _walletEpoch)
      return;
    if (state.balance != held.balance || state.feeBalance != held.feeBalance) {
      _quoteScope = Object();
    }
    final unknownBase =
        held.balance == null ||
        (pay.parentId != null && held.feeBalance == null);
    final unknownAsset = unknownBase
        ? pay
        : state.selectedQuote?.fundingAssets
              .where((asset) => held.fundingBalances[asset] == null)
              .firstOrNull;
    final previousFailure = state.preparationFailedAsset;
    // TRX has arrived for a TRC-20 sale priced without it: drop that
    // preview, and any reply still on its way, and ask for a firm price.
    final funded =
        state.view == UnifiedSwapView.form &&
        state.issue == SwapFormIssue.noFeeBalance &&
        state.canEstimateWithoutGas &&
        (held.feeBalance ?? Decimal.zero) > Decimal.zero;
    if (funded) _invalidate();
    emit(
      _validated(
        state.copyWith(
          clearQuotes: funded,
          clearSelectedId: funded,
          clearFailure: funded,
          evaluation: funded ? SwapEvaluationStatus.idle : null,
          preparationFailedAsset: unknownAsset,
          clearPreparationFailure:
              unknownAsset == null &&
              (previousFailure == pay ||
                  held.fundingBalances.containsKey(previousFailure)) &&
              state.payAddress != null &&
              state.receiveAddress != null,
          balance: held.balance,
          clearBalance: held.balance == null,
          feeBalance: held.feeBalance,
          fundingBalances: held.fundingBalances,
          clearFeeBalance: held.feeBalance == null,
        ),
      ),
    );
    if (funded) _scheduleEvaluation(immediate: true);
  }

  Future<Decimal?> _read(AssetId asset) async {
    try {
      return await _spendableBalance(asset).timeout(_evaluationTimeout);
    } on Object {
      return null;
    }
  }

  Future<void> _loadAddresses(Emitter<UnifiedSwapState> emit) async {
    final pay = state.pay;
    final receive = state.receive;
    final epoch = _walletEpoch;
    final preparation = _preparationVersion;
    final readings = await Future.wait([
      pay == null ? Future<String?>.value() : _address(pay),
      receive == null ? Future<String?>.value() : _address(receive),
    ]);
    final payAddress = readings[0];
    final receiveAddress = readings[1];
    if (_closing || isClosed || emit.isDone) return;
    if (preparation != _preparationVersion) return;
    if (state.pay != pay || state.receive != receive) return;
    if (epoch != _walletEpoch) return;
    emit(
      state.copyWith(
        payAddress: payAddress,
        clearPayAddress: payAddress == null,
        receiveAddress: receiveAddress,
        clearReceiveAddress: receiveAddress == null,
      ),
    );
  }

  Future<String?> _address(AssetId asset) async {
    try {
      final address = await _addressOf(asset).timeout(_evaluationTimeout);
      return address == null || address.trim().isEmpty ? null : address;
    } on Object {
      return null;
    }
  }
}
