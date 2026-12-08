import 'swap_test_fixtures.dart';
// test_units is analysed as app code, where the plugins' test mocks warn.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:app_theme/app_theme.dart';
import 'package:easy_localization/easy_localization.dart';
// No public API resets the package's global translations between groups.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/coins_bloc/asset_coin_extension.dart';
import 'package:web_dex/bloc/taker_form/taker_bloc.dart';
import 'package:web_dex/bloc/trading_status/disallowed_feature.dart';
import 'package:web_dex/bloc/trading_status/trading_status_bloc.dart';
import 'package:web_dex/model/coin.dart';
import 'package:web_dex/model/main_menu_value.dart';
import 'package:web_dex/router/state/routing_state.dart';
import 'package:web_dex/shared/swap/swap_execution_registry.dart';
import 'package:web_dex/shared/swap/swap_services.dart';
import 'package:web_dex/views/wallet/common/open_swap_with_asset.dart';
import 'package:web_dex/views/wallet/wallet_page/wallet_home/wallet_asset_actions_sheet.dart';

import 'swap_wiring_coin_fakes.dart';
import 'swap_wiring_fakes.dart';

Coin _active(Asset asset) => asset.toCoin().copyWith(state: CoinState.active);

/// Swap's entry points offer TRX and USDT-TRC20, which only routes take.
void main() {
  final trx = _active(trxAsset);
  final usdt = _active(usdtTrc20Asset);
  final assets = [docAsset, trxAsset, usdtTrc20Asset];
  final permitted = appTradingStatus(assets);
  final restricted = appTradingStatus(assets, disallowedAssets: {trxAsset.id});

  group('Swap entry rule', () {
    test('routes take the coins the order book refuses', () {
      for (final coin in [trx, usdt]) {
        expect(permitted.canTradeAssets([coin.id]), isFalse, reason: coin.abbr);
        expect(swapCanPayWith(coin), isTrue, reason: coin.abbr);
        expect(
          canOpenSwapWithAsset(permitted, coin),
          isTrue,
          reason: coin.abbr,
        );
      }
      expect(canOpenSwapWithAsset(permitted, _active(docAsset)), isTrue);
    });

    test('a route keeps the location rules', () {
      expect(canOpenSwapWithAsset(restricted, trx), isFalse);
      expect(canOpenSwapWithAsset(restricted, usdt), isTrue);
      final tradingOff = TradingStatusLoadSuccess(
        disallowedFeatures: {DisallowedFeature.trading},
      );
      for (final trading in [tradingOff, TradingStatusLoadInProgress()]) {
        expect(canOpenSwapWithAsset(trading, usdt), isFalse);
      }
    });

    test('a wallet-only coin no route takes stays out of Swap', () {
      final walletOnly = _active(docAsset).copyWith(walletOnly: true);

      expect(swapCanPayWith(walletOnly), isFalse);
      expect(canOpenSwapWithAsset(permitted, walletOnly), isFalse);
    });
  });

  group('Wallet home long-press Swap', () {
    late SwapExecutionRegistry registry;
    late FakeSwapServices services;
    late MainMenuValue previousMenu;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
    });

    setUp(() {
      previousMenu = routingState.selectedMenu;
      registry = testSwapRegistry(
        executors: const [],
        inFlight: () async => const [],
      );
      services = FakeSwapServices(registry);
    });

    tearDown(() async {
      routingState.selectedMenu = previousMenu;
      await registry.dispose();
      Localization.load(const Locale('en'));
    });

    Future<void> longPress(
      WidgetTester tester,
      Coin coin, {
      TradingStatusState? tradingStatus,
    }) async {
      final user = softwareUser();
      final auth = FakeAuthBloc(AuthBlocState.loggedIn(user));
      final trading = FakeTradingStatusBloc(tradingStatus ?? permitted);
      addTearDown(auth.close);
      addTearDown(trading.close);
      await pumpLocalized(
        tester,
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<KomodoDefiSdk>.value(
              value: CoinPageSdk(user, assets: assets),
            ),
            RepositoryProvider<SwapServices>.value(value: services),
            RepositoryProvider<TakerBloc>.value(value: RecordingTakerBloc()),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<TradingStatusBloc>.value(value: trading),
            ],
            // The sheet's route opens under the providers, as in the app.
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showWalletAssetActions(context, coin),
                    child: const Text('long-press'),
                  ),
                ),
              ),
            ),
          ),
        ),
        theme: theme.global.light,
      );
      await tester.tap(find.text('long-press'));
      await tester.pumpAndSettle();
    }

    final swapAction = find.byKey(const Key('wallet-asset-action-swap'));

    for (final coin in [trx, usdt]) {
      testWidgets('Swap opens paying with ${coin.abbr}', (tester) async {
        routingState.selectedMenu = MainMenuValue.wallet;
        await longPress(tester, coin);

        await tester.tap(swapAction);
        await tester.pumpAndSettle();

        expect(services.requestedIntents, [
          (pay: coin.abbr, receive: null, amount: null, fiat: false),
        ]);
        expect(routingState.selectedMenu, MainMenuValue.dex);
      });
    }

    testWidgets('Swap is disabled where TRX is restricted', (tester) async {
      await longPress(tester, trx, tradingStatus: restricted);

      final tile = tester.widget<ListTile>(
        find.descendant(of: swapAction, matching: find.byType(ListTile)),
      );
      expect(tile.enabled, isFalse);
    });
  });
}
