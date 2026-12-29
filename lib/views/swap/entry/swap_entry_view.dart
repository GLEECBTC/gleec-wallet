import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/trading_status/trading_status_bloc.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_bloc.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_event.dart';
import 'package:web_dex/bloc/unified_swap/unified_swap_state.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/shared/swap/swap_catalog.dart';
import 'package:web_dex/shared/swap/swap_networks.dart';
import 'package:web_dex/shared/swap/swap_quote.dart';
import 'package:web_dex/shared/swap/swap_quote_failure.dart';
import 'package:web_dex/shared/swap/swap_services.dart';
import 'package:web_dex/shared/swap/swap_tickers.dart';
import 'package:web_dex/views/swap/common/swap_card_pair.dart';
import 'package:web_dex/views/swap/common/swap_copy.dart';
import 'package:web_dex/views/swap/common/swap_format.dart';
import 'package:web_dex/views/swap/common/swap_links.dart';
import 'package:web_dex/views/swap/common/swap_palette.dart';
import 'package:web_dex/views/swap/common/swap_widgets.dart';
import 'package:web_dex/views/swap/entry/swap_amount_cards.dart';
import 'package:web_dex/views/swap/entry/swap_offer_alternatives.dart';
import 'package:web_dex/views/swap/entry/swap_quote_strip.dart';
import 'package:web_dex/views/swap/entry/swap_sign_in.dart';
import 'package:web_dex/views/swap/pickers/swap_asset_picker.dart';
import 'package:web_dex/views/swap/pickers/swap_options_sheet.dart';
import 'package:web_dex/views/swap/motion/swap_motion.dart';

part 'swap_entry_messages.dart';
part 'swap_entry_offers.dart';
part 'swap_entry_feedback.dart';

/// The swap form: what to pay, what to receive, and the best way to do it.
class SwapEntryView extends StatefulWidget {
  const SwapEntryView({
    this.panelOpen = false,
    this.onConnectWallet,
    super.key,
  });

  /// Whether the review is open beside the form, on a wide screen.
  final bool panelOpen;

  /// Connects a wallet when none is signed in. Opens the app's wallet
  /// manager when null; tests pass their own, as it needs the whole app.
  final VoidCallback? onConnectWallet;

  @override
  State<SwapEntryView> createState() => _SwapEntryViewState();
}

class _SwapEntryViewState extends State<SwapEntryView> {
  UnifiedSwapBloc get _bloc => context.read<UnifiedSwapBloc>();
  SwapServices get _services => context.read<SwapServices>();

  /// Editing while the review panel is open closes the review first: the
  /// numbers it asks consent to are about to change.
  void _edit(UnifiedSwapEvent event) {
    if (_bloc.state.view == UnifiedSwapView.review) {
      _bloc.add(const UnifiedSwapReviewClosed());
    }
    _bloc.add(event);
  }

  bool _isBlocked(AssetId asset) {
    try {
      final status = context.read<TradingStatusBloc>().state;
      return status is TradingStatusLoadSuccess &&
          status.disallowedAssets.contains(asset);
    } on Object {
      return false;
    }
  }

  Future<void> _pick(SwapPickerSide side) async {
    final state = _bloc.state;
    final chosen = await showSwapAssetPicker(
      context: context,
      side: side,
      bloc: _bloc,
      selected: side == SwapPickerSide.pay ? state.pay : state.receive,
      other: side == SwapPickerSide.pay ? state.receive : state.pay,
      services: _services,
      isBlocked: _isBlocked,
    );
    if (chosen == null || !mounted) return;
    _edit(
      side == SwapPickerSide.pay
          ? UnifiedSwapPayAssetChanged(chosen)
          : UnifiedSwapReceiveAssetChanged(chosen),
    );
  }

  void _retryPreparation() => _bloc.add(const UnifiedSwapPreparationRetried());

  void _retryAvailability() =>
      context.read<TradingStatusBloc>().add(TradingStatusCheckRequested());

  void _openWalletManager() => unawaited(connectWalletFromSwap(context));

  @override
  Widget build(BuildContext context) {
    return BlocListener<UnifiedSwapBloc, UnifiedSwapState>(
      listenWhen: _maxEnded,
      listener: (context, state) =>
          swapAnnounce(context, _maxAnnouncement(state.maxApplied)),
      child: _form(),
    );
  }

  /// Whether Max just ended on its own: its answer landed, or none came and
  /// the whole balance stayed. Whatever else drops a Max still asking
  /// changes the pair, the wallet or the amount at the same time. Pricing
  /// the Max again, as each refresh does, is news only when its amount or
  /// its source changes.
  bool _maxEnded(UnifiedSwapState previous, UnifiedSwapState current) {
    final max = current.maxApplied;
    if (max != null) {
      final before = previous.maxApplied;
      return before == null ||
          before.amount != max.amount ||
          before.source != max.source;
    }
    return previous.checkingMax &&
        !current.checkingMax &&
        current.pay == previous.pay &&
        current.receive == previous.receive &&
        current.signedIn == previous.signedIn &&
        current.inputText == previous.inputText &&
        current.amountMode == previous.amountMode;
  }

  Widget _form() {
    return BlocConsumer<UnifiedSwapBloc, UnifiedSwapState>(
      listenWhen: (previous, current) =>
          previous.evaluation != current.evaluation,
      listener: (context, state) {
        if (state.evaluation == SwapEvaluationStatus.ready) {
          swapAnnounce(context, LocaleKeys.swapAnnounceReady.tr());
        }
      },
      builder: (context, state) {
        final networks = _services.networks();
        final pay = state.pay;
        final receive = state.receive;
        final price = pay == null ? null : _services.usdPrice(pay);
        final compact = SwapGeometry.isCompact(context);
        // The review beside the form has new terms. The form's figures are
        // the ones it replaced, so they must not read as current.
        final stale =
            widget.panelOpen &&
            state.review?.status == SwapReviewStatus.materialUpdate;

        final cards = Semantics(
          container: true,
          explicitChildNodes: true,
          child: SwapCardPair(
            gap: compact ? 12 : 24,
            top: Semantics(
              sortKey: const OrdinalSortKey(0),
              child: SwapPayCard(
                state: state,
                network: pay == null ? null : SwapFormat.network(pay, networks),
                tokenAmount: _bloc.amountOf(state),
                usdPrice: price,
                onAmountChanged: (text) =>
                    _edit(UnifiedSwapAmountChanged(text)),
                onModeToggled: () =>
                    _edit(const UnifiedSwapAmountModeToggled()),
                onMax: () {
                  _edit(const UnifiedSwapMaxRequested());
                  // With nothing to receive the whole balance fills at once;
                  // otherwise Max is announced when its answer lands.
                  if (receive == null) {
                    swapAnnounce(
                      context,
                      LocaleKeys.swapAnnounceWholeBalance.tr(),
                    );
                  }
                },
                onPickAsset: () => _pick(SwapPickerSide.pay),
                onSubmitted: () {
                  if (_bloc.state.canReview) {
                    _bloc.add(const UnifiedSwapReviewOpened());
                  }
                },
              ),
            ),
            bottom: Semantics(
              sortKey: const OrdinalSortKey(2),
              child: SwapReceiveCard(
                state: state,
                previousEstimate: stale,
                network: receive == null
                    ? null
                    : SwapFormat.network(receive, networks),
                onPickAsset: () => _pick(SwapPickerSide.receive),
              ),
            ),
            switcher: Semantics(
              sortKey: const OrdinalSortKey(1),
              child: SwapSwitchButton(
                onPressed: pay == null && receive == null
                    ? null
                    : () {
                        _edit(const UnifiedSwapSidesSwitched());
                        swapAnnounce(
                          context,
                          LocaleKeys.swapAnnounceSwitched.tr(),
                        );
                      },
              ),
            ),
          ),
        );

        return SwapScreen(
          // A phone keeps the main action pinned above the keyboard and the
          // bottom of the screen; a wider window pins it once the form runs
          // past the bottom.
          child: SwapActionLayout(
            pinned: SwapGeometry.pinsAction(context),
            action: widget.panelOpen ? null : _primaryAction(context, state),
            builder: (context, inlineAction) => SwapColumn(
              padding: compact
                  ? const EdgeInsets.fromLTRB(16, 16, 16, 20)
                  : const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The selected tab already names the screen.
                  SwapPageHeading(title: LocaleKeys.swap.tr(), visible: false),
                  if (!state.tradingEnabled) ...[
                    _EntryAvailability(state: state),
                    const SizedBox(height: 10),
                  ],
                  cards,
                  // Under the cards it explains, and above the figures the
                  // review may take away, so their going moves nothing.
                  if (widget.panelOpen)
                    SwapHelperLine(
                      text: LocaleKeys.swapReviewPanelNote.tr(),
                      liveRegion: false,
                    ),
                  _EntryQuoteArea(
                    state: state,
                    lines: _lines(state, stale: stale),
                    stale: stale,
                    onCompare: () => showSwapOptionsSheet(context, _bloc),
                  ),
                  if (inlineAction != null) ...[
                    const SizedBox(height: 14),
                    inlineAction,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _primaryAction(BuildContext context, UnifiedSwapState state) {
    final (label, onPressed, busy) = _cta(state);
    return SwapButton(
      key: const Key('swap-primary-action'),
      label: label,
      onPressed: onPressed,
      busy: busy,
    );
  }

  (String, VoidCallback?, bool) _cta(UnifiedSwapState state) {
    if (!state.tradingEnabled) {
      if (state.hardwareWallet) {
        return (LocaleKeys.swapCtaUnavailable.tr(), null, false);
      }
      if (state.tradingStatusLoading) {
        return ('swapAvailabilityChecking'.tr(), null, true);
      }
      if (state.tradingStatusUnavailable) {
        return (LocaleKeys.tryAgain.tr(), _retryAvailability, false);
      }
      return (LocaleKeys.tradingDisabled.tr(), null, false);
    }
    if (state.pay == null) {
      return (
        LocaleKeys.swapCtaSelectAsset.tr(),
        () => _pick(SwapPickerSide.pay),
        false,
      );
    }
    if (state.receive == null) {
      return (
        LocaleKeys.swapCtaSelectAsset.tr(),
        () => _pick(SwapPickerSide.receive),
        false,
      );
    }
    final issue = state.issue;
    if (issue == SwapFormIssue.pairUnsupported ||
        issue == SwapFormIssue.sameAsset) {
      return (
        LocaleKeys.swapCtaChooseAnother.tr(),
        () => _pick(_sideToChange(state)),
        false,
      );
    }
    // Before connecting a wallet too: one would not bring an offer.
    if (issue == SwapFormIssue.noOffers) {
      return (
        LocaleKeys.swapCtaChooseAnother.tr(),
        () => _pick(_offerSideToChange(state)),
        false,
      );
    }
    final connect = (
      LocaleKeys.swapCtaConnectWallet.tr(),
      widget.onConnectWallet ?? _openWalletManager,
      false,
    );
    // Signed out, connecting takes the review's place. A price that expired
    // or could not be checked is still offered again.
    if (!state.signedIn &&
        state.evaluation != SwapEvaluationStatus.expired &&
        state.evaluation != SwapEvaluationStatus.failed) {
      return connect;
    }
    if (state.preparingAssets) {
      return ('swapPreparingAssets'.tr(), null, true);
    }
    if (state.preparationFailedAsset != null ||
        issue == SwapFormIssue.assetInactive) {
      return (LocaleKeys.tryAgain.tr(), _retryPreparation, false);
    }
    if (issue == SwapFormIssue.amountMissing) {
      return (LocaleKeys.swapCtaEnterAmount.tr(), null, false);
    }
    if (state.fundingFailedAsset != null) {
      return (
        LocaleKeys.tryAgain.tr(),
        () => _bloc.add(const UnifiedSwapBalancesRefreshed()),
        false,
      );
    }
    final short = _shortOf(state);
    final review = short == null
        ? LocaleKeys.swapCtaReview.tr()
        : LocaleKeys.swapCtaNotEnough.tr(args: [short]);
    if (issue != null && !issue.stillPriced) return (review, null, false);

    switch (state.evaluation) {
      case SwapEvaluationStatus.idle || SwapEvaluationStatus.checking:
        return (LocaleKeys.swapCtaChecking.tr(), null, true);
      case SwapEvaluationStatus.expired:
        return (
          LocaleKeys.swapCtaRefresh.tr(),
          () => _bloc.add(const UnifiedSwapEvaluationRequested()),
          false,
        );
      case SwapEvaluationStatus.failed:
        final failure = state.failure;
        if (failure == null) {
          return (
            LocaleKeys.tryAgain.tr(),
            () => _bloc.add(const UnifiedSwapEvaluationRequested()),
            false,
          );
        }
        final copy = _failureCopy(state, failure);
        return switch (copy.action) {
          SwapEntryAction.retry => (
            LocaleKeys.tryAgain.tr(),
            () => _bloc.add(const UnifiedSwapEvaluationRequested()),
            false,
          ),
          SwapEntryAction.activate => (
            LocaleKeys.tryAgain.tr(),
            _retryPreparation,
            false,
          ),
          SwapEntryAction.chooseAnother => (
            LocaleKeys.swapCtaChooseAnother.tr(),
            () => _pick(SwapPickerSide.receive),
            false,
          ),
          SwapEntryAction.wait => (
            LocaleKeys.tryAgain.tr(),
            (state.rateLimitedUntil?.isAfter(DateTime.now()) ?? false)
                ? null
                : () => _bloc.add(const UnifiedSwapEvaluationRequested()),
            false,
          ),
          SwapEntryAction.connect => connect,
          SwapEntryAction.useAmount => (
            LocaleKeys.swapCtaUseAmount.tr(
              args: [
                SwapFormat.tokens(copy.amount!, SwapFormat.ticker(state.pay!)),
              ],
            ),
            () => _bloc.add(UnifiedSwapAmountSuggested(copy.amount!)),
            false,
          ),
          SwapEntryAction.none => (review, null, false),
        };
      case SwapEvaluationStatus.ready:
        if (state.selectedQuote == null) {
          return (
            LocaleKeys.swapCtaSelectOption.tr(),
            () => showSwapOptionsSheet(context, _bloc),
            false,
          );
        }
        if (!state.fundingReady && state.issue == null && state.signedIn) {
          return ('swapCheckingFunds'.tr(), null, true);
        }
        return (
          review,
          state.canReview
              ? () => _bloc.add(const UnifiedSwapReviewOpened())
              : null,
          false,
        );
    }
  }

  /// The side to change: the pay side when nothing here swaps its asset, as
  /// no other asset to receive would help; else the receive side.
  SwapPickerSide _sideToChange(UnifiedSwapState state) {
    final support = state.pairSupport;
    return support?.gap == SwapPairGap.notTradable &&
            support?.limitingAsset == state.pay
        ? SwapPickerSide.pay
        : SwapPickerSide.receive;
  }

  /// The ticker the wallet is short of, when that is what stops the swap.
  String? _shortOf(UnifiedSwapState state) {
    final pay = state.pay;
    if (pay == null) return null;
    return switch (state.issue) {
      SwapFormIssue.insufficient => SwapFormat.ticker(pay),
      SwapFormIssue.insufficientForFees || SwapFormIssue.noFeeBalance =>
        SwapFormat.ticker(state.insufficientFeeAsset ?? pay.parentId ?? pay),
      _ => null,
    };
  }
}
