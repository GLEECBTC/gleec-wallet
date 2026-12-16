import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/coins_bloc/coins_bloc.dart';
import 'package:web_dex/bloc/settings/settings_bloc.dart';
import 'package:web_dex/router/state/wallet_state.dart';
import 'package:web_dex/views/wallet/wallet_page/wallet_home/wallet_asset_picker_sheet.dart';

import 'wallet_home_fake_wallet.dart';
import 'wallet_home_harness.dart';

const _screen = Size(390, 844);
const _navigationBar = 48.0;
const _keyboard = 300.0;

void main() {
  setUpAll(initWalletHomeLocalization);
  group('Wallet asset picker sheet', _sheetCases);
}

/// [count] assets, each holding a balance, so all can be sent.
FakeWallet _wallet(int count) => FakeWallet([
  for (var i = 0; i < count; i++)
    (
      id: 'C$i',
      name: 'Coin $i',
      subClass: CoinSubClass.utxo,
      price: 1,
      change: 0,
      amount: 100.0 - i,
    ),
]);

Future<void> _open(WidgetTester tester, FakeWallet wallet) async {
  tester.view.physicalSize = _screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const WalletHomeEnglishLoader(),
      // As in the app, above the navigator the sheet opens on.
      child: RepositoryProvider<KomodoDefiSdk>.value(
        value: wallet.sdk,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>(create: (_) => FakeWalletHomeAuth(null)),
            BlocProvider<CoinsBloc>(
              create: (_) => FakeWalletCoins(wallet.state),
            ),
            BlocProvider<SettingsBloc>(create: (_) => FakeWalletSettings()),
          ],
          child: Builder(
            builder: (context) => MaterialApp(
              theme: ThemeData.dark(),
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showWalletAssetPicker(
                      context,
                      purpose: CoinQuickAction.send,
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// The lowest edge of any asset row on screen.
double _lastRowBottom(WidgetTester tester) => find
    .byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'wallet-asset-picker-c',
          ),
    )
    .evaluate()
    .map((element) => tester.getBottomLeft(find.byWidget(element.widget)).dy)
    .reduce((a, b) => a > b ? a : b);

void _sheetCases() {
  testWidgets('the last asset clears the navigation bar', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: _navigationBar);
    tester.view.viewPadding = const FakeViewPadding(bottom: _navigationBar);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _open(tester, _wallet(3));

    expect(
      _lastRowBottom(tester),
      lessThanOrEqualTo(_screen.height - _navigationBar),
    );
  });

  testWidgets('the last asset clears the keyboard while searching', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: _navigationBar);
    addTearDown(tester.view.resetViewPadding);
    await _open(tester, _wallet(12));
    expect(find.byKey(const Key('wallet-asset-picker-search')), findsOne);

    // The keyboard covers the navigation bar, which then adds nothing.
    tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wallet-asset-picker-c11')), findsOne);
    expect(
      _lastRowBottom(tester),
      lessThanOrEqualTo(_screen.height - _keyboard),
    );
  });
}
