// The analyzer does not treat test_units as tests, so resetScreenType's
// @visibleForTesting reads as a violation here.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/version_info/version_info_bloc.dart';
import 'package:web_dex/common/screen.dart';
import 'package:web_dex/model/settings_menu_value.dart';
import 'package:web_dex/views/settings/widgets/general_settings/app_version_number.dart';
import 'package:web_dex/views/settings/widgets/settings_menu/settings_menu.dart';

import '../../tests/wallet/wallet_home/wallet_home_harness.dart';

class _VersionInfo extends Cubit<VersionInfoState> implements VersionInfoBloc {
  _VersionInfo()
    : super(
        const VersionInfoLoaded(
          appVersion: '0.11.0',
          commitHash: 'de51582e8',
          buildDate: '2026-12-15',
          apiCommitHash: 'bbe81f87',
          bundledCoinsCommit: '43c696e9',
          currentCoinsCommit: '43c696e9',
          latestCoinsCommit: '43c696e9',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The phone's Settings root, as tall as [height] leaves it.
Future<void> _pump(WidgetTester tester, double height) async {
  tester.view.physicalSize = Size(390, height);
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
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (_) =>
                FakeWalletHomeAuth(AuthBlocState.loggedIn(walletHomeUser())),
          ),
          BlocProvider<VersionInfoBloc>(create: (_) => _VersionInfo()),
        ],
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: Scaffold(
              body: AppPaletteScope(
                child: Column(
                  children: [
                    Flexible(
                      child: SettingsMenu(
                        selectedMenu: SettingsMenuValue.none,
                        onMenuSelect: (_) {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initWalletHomeLocalization);
  setUp(resetScreenType);

  testWidgets('a short screen scrolls to the version instead of overflowing', (
    tester,
  ) async {
    await _pump(tester, 420);

    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(AppVersionNumber)).bottom,
      lessThanOrEqualTo(420),
    );
  });

  testWidgets('a tall screen keeps the version at the bottom', (tester) async {
    await _pump(tester, 1400);

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(AppVersionNumber)).bottom, 1400);
  });
}
