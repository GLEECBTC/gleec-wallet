import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:komodo_ui/komodo_ui.dart' show FiatOnrampView;
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/coins_bloc/coins_repo.dart';
import 'package:web_dex/bloc/fiat/fiat_default_preference.dart';
import 'package:web_dex/bloc/fiat/fiat_onramp_config.dart';
import 'package:web_dex/bloc/fiat/wallet_fiat_onramp_wallet.dart';
import 'package:web_dex/bloc/trading_status/trading_status_service.dart';
import 'package:web_dex/common/screen.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/router/state/fiat_state.dart';
import 'package:web_dex/router/state/routing_state.dart';
import 'package:web_dex/services/storage/get_storage.dart';
import 'package:web_dex/shared/widgets/connect_wallet/connect_wallet_wrapper.dart';
import 'package:web_dex/views/common/pages/page_layout.dart';
import 'package:web_dex/views/dex/entity_details/trading_details.dart';
import 'package:web_dex/views/fiat/fiat_action_tab.dart';
import 'package:web_dex/views/fiat/fiat_icon.dart';
import 'package:web_dex/views/fiat/wallet_fiat_onramp_strings.dart';
import 'package:web_dex/views/wallets_manager/wallets_manager_events_factory.dart';

/// Buy crypto with fiat: the SDK's on-ramp, with the wallet's tabs, texts,
/// currency icons and sign-in.
class FiatPage extends StatefulWidget {
  const FiatPage() : super(key: const Key('fiat-page'));

  @override
  State<FiatPage> createState() => _FiatPageState();
}

class _FiatPageState extends State<FiatPage> {
  late final FiatOnrampBloc _onramp;
  bool _showSwap = false;

  @override
  void initState() {
    super.initState();
    final sdk = context.read<KomodoDefiSdk>();
    _onramp =
        FiatOnrampBloc(
          repository: context.read<FiatOnrampRepository>(),
          wallet: WalletFiatOnrampWallet(
            sdk: sdk,
            coinsRepo: context.read<CoinsRepo>(),
            tradingStatus: context.read<TradingStatusService>(),
          ),
          preferences: StoredFiatPreference(getStorage()),
          initialAmount: '100',
        )..add(
          FiatOnrampStarted(
            signedIn: context.read<AuthBloc>().state.isSignedIn,
            initialAsset: fiatDefaultAsset(sdk),
          ),
        );
    routingState.fiatState.addListener(_onRouteChange);
  }

  @override
  void dispose() {
    routingState.fiatState.removeListener(_onRouteChange);
    unawaited(_onramp.close());
    super.dispose();
  }

  void _onRouteChange() {
    setState(() {
      _showSwap = routingState.fiatState.action == FiatAction.tradingDetails;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPaletteScope(
      child: BlocListener<AuthBloc, AuthBlocState>(
        // Each wallet has its own addresses: report every switch.
        listenWhen: (previous, current) =>
            previous.currentUser?.walletId != current.currentUser?.walletId,
        listener: (context, state) =>
            _onramp.add(FiatOnrampSignInChanged(signedIn: state.isSignedIn)),
        child: _showSwap
            ? TradingDetails(uuid: routingState.fiatState.uuid)
            : FiatPageLayout(onramp: _onramp),
      ),
    );
  }
}

/// The Buy and Sell tabs, over the purchase.
class FiatPageLayout extends StatefulWidget {
  const FiatPageLayout({required this.onramp, super.key});

  /// The purchase, which the page owns.
  final FiatOnrampBloc onramp;

  @override
  State<FiatPageLayout> createState() => _FiatPageLayoutState();
}

class _FiatPageLayoutState extends State<FiatPageLayout> {
  static const _buyTab = 0;

  final _scrollController = ScrollController();
  int _tab = _buyTab;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageLayout(
      content: Expanded(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 650),
          margin: isMobile ? const EdgeInsets.only(top: 14) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Column(
              children: [
                FiatActionTabBar(
                  currentTabIndex: _tab,
                  onTabClick: (tab) => setState(() => _tab = tab),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _tab == _buyTab
                      ? _BuyView(
                          onramp: widget.onramp,
                          scrollController: _scrollController,
                        )
                      : Center(child: Text(LocaleKeys.comingSoon.tr())),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuyView extends StatelessWidget {
  const _BuyView({required this.onramp, required this.scrollController});

  final FiatOnrampBloc onramp;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return DexScrollbar(
      isMobile: isMobile,
      scrollController: scrollController,
      child: FiatOnrampView(
        key: const Key('fiat-onramp-view'),
        bloc: onramp,
        strings: const WalletFiatOnrampStrings(),
        fiatIconBuilder: (context, code) => FiatIcon(symbol: code),
        submitWrapper: (context, button) => ConnectWalletWrapper(
          key: const Key('connect-wallet-fiat-form'),
          eventType: WalletsManagerEventType.fiat,
          child: button,
        ),
        scrollController: scrollController,
        padding: const EdgeInsets.only(bottom: 24),
      ),
    );
  }
}
