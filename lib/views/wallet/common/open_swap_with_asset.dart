import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:web_dex/bloc/taker_form/taker_bloc.dart';
import 'package:web_dex/bloc/taker_form/taker_event.dart';
import 'package:web_dex/bloc/trading_status/trading_status_bloc.dart';
import 'package:web_dex/model/coin.dart';
import 'package:web_dex/model/main_menu_value.dart';
import 'package:web_dex/router/state/routing_state.dart';
import 'package:web_dex/shared/swap/routed_swap_chains.dart';
import 'package:web_dex/shared/swap/swap_services.dart';

/// Whether Swap can pay with [coin] anywhere. Wallet-only binds the order
/// book, not routes, so TRX and TRC-20 tokens qualify through routes alone.
bool swapCanPayWith(Coin coin) =>
    !coin.walletOnly || isRoutedSwapCandidate(coin.id);

/// Whether to offer [openSwapWithAsset] for [coin] here, by the Swap form's
/// rule: a route needs only this location's permission, while the order book
/// also applies its trading policy.
bool canOpenSwapWithAsset(TradingStatusState trading, Coin coin) =>
    (!coin.walletOnly && trading.canTradeAssets([coin.id])) ||
    (isRoutedSwapCandidate(coin.id) && trading.isTradingPermitted([coin.id]));

/// Opens Swap paying with [coin]. Advanced's taker form is seeded too, so
/// switching to it keeps the choice, unless the coin is wallet-only.
void openSwapWithAsset(BuildContext context, Coin coin) {
  context.read<SwapServices>().requestIntent((
    pay: coin.abbr,
    receive: null,
    amount: null,
    fiat: false,
  ));
  context.read<TakerBloc>().add(TakerSetSellCoin(coin));
  routingState.selectedMenu = MainMenuValue.dex;
}
