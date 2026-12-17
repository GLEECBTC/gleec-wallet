import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
// Reset translations after this test, as the other suites expect.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_local_auth/komodo_defi_local_auth.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/model/main_menu_value.dart';
import 'package:web_dex/router/navigators/app_router_delegate.dart';
import 'package:web_dex/router/routes.dart';
import 'package:web_dex/router/state/routing_state.dart';
import 'package:web_dex/views/common/wallet_password_dialog/mnemonic_prompt.dart';
import 'package:web_dex/views/common/wallet_password_dialog/password_dialog_content.dart';
import 'package:web_dex/views/common/wallet_password_dialog/wallet_password_dialog.dart';

import '../../../helpers/runtime_auth_fixture.dart';

const _phrase = 'synthetic recovery phrase';

class _AuthBloc extends Cubit<AuthBlocState> implements AuthBloc {
  _AuthBloc(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends Fake
    with RuntimeAuthFixture
    implements KomodoDefiLocalAuth {
  _Auth(this.activeUser);

  KdfUser activeUser;
  int mnemonicCalls = 0;

  void replace(KdfUser user) {
    activeUser = user;
    runtimeSessions.observe(user);
  }

  @override
  Stream<int> get authGenerationChanges => const Stream.empty();

  @override
  Future<KdfUser?> get currentUser async => activeUser;

  @override
  Future<Mnemonic> getMnemonicPlainText(String password) async {
    mnemonicCalls++;
    return Mnemonic.plaintext(_phrase);
  }
}

class _Sdk extends Fake implements KomodoDefiSdk {
  _Sdk(this.auth);

  @override
  final KomodoDefiLocalAuth auth;
}

class _NoTranslations extends AssetLoader {
  const _NoTranslations();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

KdfUser _user(String hash) => KdfUser(
  walletId: WalletId.withPubkeyHash(
    'prompt wallet',
    const AuthOptions(derivationMethod: DerivationMethod.hdWallet),
    hash,
  ),
  isBip39Seed: true,
  metadata: const {'type': 'hdwallet'},
);

typedef _Page = ({_Auth auth, BuildContext context});

/// A signed-in page whose [BuildContext] opens the prompts.
Future<_Page> _pumpPage(WidgetTester tester) async {
  final auth = _Auth(_user('first-hash'));
  final bloc = _AuthBloc(AuthBlocState.loggedIn(auth.activeUser));
  addTearDown(bloc.close);
  final previousRouting = routingState;
  routingState = RoutingState();
  addTearDown(() => routingState = previousRouting);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  late BuildContext page;
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const _NoTranslations(),
      child: Builder(
        builder: (context) => RepositoryProvider<KomodoDefiSdk>.value(
          value: _Sdk(auth),
          child: BlocProvider<AuthBloc>.value(
            value: bloc,
            child: MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    page = context;
                    return const Text('page');
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (auth: auth, context: page);
}

PasswordDialogContent _prompt(WidgetTester tester) =>
    tester.widget<PasswordDialogContent>(find.byType(PasswordDialogContent));

/// What the platform sends for its Back button or gesture.
Future<void> _back(WidgetTester tester) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        const MethodCall('popRoute'),
      ),
      (_) {},
    );

void main() {
  setUpAll(() async {
    // The analyzer does not recognize the test_units directory as test code.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  tearDown(() => Localization.load(const Locale('en')));

  group('walletPasswordDialog', () {
    testWidgets('returns the password as soon as the prompt closes', (
      tester,
    ) async {
      final page = await _pumpPage(tester);
      final results = <String?>[];
      bool? openWhenAuthorized;
      unawaited(
        walletPasswordDialog(
          page.context,
          onAuthorized: () => openWhenAuthorized = find
              .byType(PasswordDialogContent)
              .evaluate()
              .isNotEmpty,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      _prompt(tester).onSuccess('synthetic password');
      // No time passes: nothing waits on a timer.
      await tester.pump();
      expect(results, ['synthetic password']);
      expect(openWhenAuthorized, isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(PasswordDialogContent), findsNothing);
    });

    testWidgets('returns nothing as soon as the prompt is cancelled', (
      tester,
    ) async {
      final page = await _pumpPage(tester);
      final results = <String?>[];
      var authorized = 0;
      unawaited(
        walletPasswordDialog(
          page.context,
          onAuthorized: () => authorized++,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      _prompt(tester).onCancel();
      await tester.pump();
      expect(results, [null]);
      expect(authorized, 0);
    });

    testWidgets(
      'Back closes the prompt and stays on the page, which ignores browser '
      'navigation only while the prompt is open',
      (tester) async {
        final page = await _pumpPage(tester);
        final router = AppRouterDelegate();
        addTearDown(router.dispose);
        routingState.selectedMenu = MainMenuValue.settings;
        final results = <String?>[];
        unawaited(walletPasswordDialog(page.context).then(results.add));
        await tester.pumpAndSettle();

        // A history change in the browser, such as its Back button.
        expect(routingState.isBrowserNavigationBlocked, isTrue);
        await router.setNewRoutePath(DexRoutePath.dex());
        expect(routingState.selectedMenu, MainMenuValue.settings);

        await _back(tester);
        await tester.pumpAndSettle();
        expect(find.byType(PasswordDialogContent), findsNothing);
        expect(find.text('page'), findsOneWidget);
        expect(results, [null]);
        expect(routingState.isBrowserNavigationBlocked, isFalse);
        await router.setNewRoutePath(DexRoutePath.dex());
        expect(routingState.selectedMenu, MainMenuValue.dex);
      },
    );
  });

  group('walletPasswordDialogWithLoading', () {
    for (final success in [true, false]) {
      testWidgets('returns $success as soon as the operation closes it', (
        tester,
      ) async {
        final page = await _pumpPage(tester);
        final results = <bool>[];
        unawaited(
          walletPasswordDialogWithLoading(
            page.context,
            onPasswordValidated: (_) async => success,
          ).then(results.add),
        );
        await tester.pumpAndSettle();

        tester
            .widget<PasswordDialogContentWithLoading>(
              find.byType(PasswordDialogContentWithLoading),
            )
            .onComplete(success);
        await tester.pump();
        expect(results, [success]);
      });
    }
  });

  group('promptForPlaintextMnemonic', () {
    testWidgets('reads the phrase for the session it is given', (tester) async {
      final page = await _pumpPage(tester);
      final session = await page.auth.captureSessionContext();
      final results = <String?>[];
      var authorized = 0;
      unawaited(
        promptForPlaintextMnemonic(
          page.context,
          session: session,
          isCurrent: () => true,
          onAuthorized: () => authorized++,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      _prompt(tester).onSuccess('synthetic password');
      await tester.pumpAndSettle();
      expect(results, [_phrase]);
      expect(page.auth.mnemonicCalls, 1);
      expect(authorized, 1);
    });

    testWidgets('refuses once the session changes during the prompt', (
      tester,
    ) async {
      final page = await _pumpPage(tester);
      final session = await page.auth.captureSessionContext();
      final results = <String?>[];
      unawaited(
        promptForPlaintextMnemonic(
          page.context,
          session: session,
          isCurrent: () => true,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      page.auth.replace(_user('second-hash'));
      _prompt(tester).onSuccess('synthetic password');
      await tester.pumpAndSettle();
      expect(results, [null]);
      expect(page.auth.mnemonicCalls, 0);
    });

    testWidgets('asks for nothing once the session has changed', (
      tester,
    ) async {
      final page = await _pumpPage(tester);
      final session = await page.auth.captureSessionContext();
      page.auth.replace(_user('second-hash'));
      final results = <String?>[];
      unawaited(
        promptForPlaintextMnemonic(
          page.context,
          session: session,
          isCurrent: () => true,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PasswordDialogContent), findsNothing);
      expect(results, [null]);
      expect(page.auth.mnemonicCalls, 0);
    });

    testWidgets('reads nothing once its caller is interrupted', (tester) async {
      final page = await _pumpPage(tester);
      final session = await page.auth.captureSessionContext();
      var current = true;
      final results = <String?>[];
      unawaited(
        promptForPlaintextMnemonic(
          page.context,
          session: session,
          isCurrent: () => current,
        ).then(results.add),
      );
      await tester.pumpAndSettle();

      // Accepted, then interrupted before the phrase is read.
      _prompt(tester).onSuccess('synthetic password');
      current = false;
      await tester.pumpAndSettle();
      expect(results, [null]);
      expect(page.auth.mnemonicCalls, 0);
    });
  });
}
