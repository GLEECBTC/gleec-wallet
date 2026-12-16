// Password AutoFill on a phone: the system shows its sheet, and on iOS a Face
// ID check, while the app is inactive, then types the saved password into the
// focused field before the app is active again.
// ignore_for_file: invalid_use_of_visible_for_testing_member
// ignore_for_file: invalid_use_of_protected_member

import 'package:easy_localization/easy_localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/security_settings/security_settings_bloc.dart';
import 'package:web_dex/model/wallet.dart';
import 'package:web_dex/services/wallet_access/unlock_coordinator.dart';
import 'package:web_dex/services/wallet_access/wallet_access_service.dart';
import 'package:web_dex/services/wallet_access/wallet_lock_policy.dart';
import 'package:web_dex/services/wallet_access/wallet_operation_gate.dart';
import 'package:web_dex/views/common/wallet_access/app_lock_boundary.dart';
import 'package:web_dex/views/common/wallet_access/wallet_access_boundary.dart';
import 'package:web_dex/views/common/wallet_password_dialog/password_dialog_content.dart';
import 'package:web_dex/views/settings/widgets/security_settings/password_update_page.dart';

import '../../../support/legal_onboarding_harness.dart';
import '../../../support/wallet_access_ui_fixture.dart';

const _handheld = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
});
const _saved = TextEditingValue(
  text: 'saved-password',
  selection: TextSelection.collapsed(offset: 14),
);
const _cover = Key('wallet-privacy-cover');

/// A wallet whose password the user types, or AutoFill types for them.
class _TypedPassword extends AccessibilityAccess {
  @override
  Future<WalletAccessStatus> status({WalletId? walletId}) async =>
      const WalletAccessStatus(
        entryId: 'accessibility-entry',
        protection: CredentialProtection.authenticationBound,
        hasManagedCredential: false,
        requiresAuthentication: true,
        generatedPassword: true,
      );

  @override
  Future<String> authorize({
    required WalletId walletId,
    String? password,
    String reason = 'Unlock your wallet',
  }) async {
    authorized.add(password);
    return 'synthetic-a11y-password';
  }
}

/// The platform's order for AutoFill: inactive, the typed value, resumed.
/// [coordinator] follows the lifecycle as the lock boundary would drive it.
Future<void> _autofill(
  WidgetTester tester, {
  WalletUnlockCoordinator? coordinator,
  void Function()? whileInactive,
}) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  coordinator?.inactive();
  // The coordinator publishes asynchronously; the cover is built a frame on.
  await tester.pump();
  await tester.pump();
  whileInactive?.call();
  tester.testTextInput.updateEditingValue(_saved);
  await tester.pump();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  coordinator?.resume();
  await tester.pumpAndSettle();
}

Future<void> _pumpBoundary(
  WidgetTester tester,
  WalletUnlockCoordinator coordinator, {
  Widget? authenticationContent,
  required Widget home,
}) async {
  addTearDown(
    () => tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => AppLockBoundary(
        coordinator: coordinator,
        onUnlock: () {},
        authenticationContent: authenticationContent,
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

Widget _passwordField(Key key, TextEditingController controller) =>
    AutofillGroup(
      child: TextField(
        key: key,
        controller: controller,
        autofocus: true,
        obscureText: true,
        autofillHints: const [AutofillHints.password],
      ),
    );

/// Pumps [page] for the signed-in test wallet, whose password is typed.
Future<_TypedPassword> _pumpSignedIn(WidgetTester tester, Widget page) async {
  final access = _TypedPassword();
  addTearDown(access.unlockCoordinator.dispose);
  final security = AccessibilitySecurity();
  addTearDown(security.close);
  final harness = LegalFormHarness();
  harness.auth.emit(AuthBlocState.loggedIn(accessibilityUser()));
  await harness.pump(
    tester,
    RepositoryProvider<WalletAccessService>.value(
      value: access,
      child: BlocProvider<SecuritySettingsBloc>.value(
        value: security,
        child: page,
      ),
    ),
    size: const Size(800, 1100),
    scrollable: false,
  );
  await tester.pumpAndSettle();
  return access;
}

Finder _passwordFields() => find.byWidgetPredicate(
  (widget) => widget is EditableText && widget.obscureText,
);

List<String> _typedPasswords(WidgetTester tester) => [
  for (final field in tester.widgetList<EditableText>(_passwordFields()))
    field.controller.text,
];

Future<void> _typeInEveryPasswordField(WidgetTester tester) async {
  final count = _passwordFields().evaluate().length;
  expect(count, greaterThan(0));
  for (var i = 0; i < count; i++) {
    await tester.enterText(_passwordFields().at(i), 'typed-by-hand');
  }
  await tester.pump();
}

Future<void> _moveThrough(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// The rule every password form follows: going inactive, as iOS does for
/// AutoFill and its Face ID check, wipes what was typed only on Android;
/// really leaving the app wipes it on both.
Future<void> _expectTypedPasswordRule(WidgetTester tester) async {
  addTearDown(
    () => tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );
  await _typeInEveryPasswordField(tester);
  final typed = _typedPasswords(tester);
  expect(typed, everyElement('typed-by-hand'));

  await _moveThrough(tester, const [
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);
  final android = defaultTargetPlatform == TargetPlatform.android;
  expect(
    _typedPasswords(tester),
    android ? everyElement(isEmpty) : typed,
    reason: 'inactive on ${defaultTargetPlatform.name}',
  );

  await _typeInEveryPasswordField(tester);
  await _moveThrough(tester, const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);
  expect(_typedPasswords(tester), everyElement(isEmpty), reason: 'left');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  tearDown(() => Localization.load(const Locale('en')));

  test('only Android wipes a typed password when the app goes inactive', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        lifecycleDiscardsTypedPassword(AppLifecycleState.inactive),
        platform == TargetPlatform.android,
        reason: platform.name,
      );
      expect(
        lifecycleDiscardsTypedPassword(AppLifecycleState.resumed),
        isFalse,
      );
      for (final away in [
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.detached,
      ]) {
        expect(lifecycleDiscardsTypedPassword(away), isTrue);
      }
    }
  });

  testWidgets('a saved password reaches the unlock form', (tester) async {
    final coordinator = WalletUnlockCoordinator(
      operationGate: WalletOperationGate(),
    );
    addTearDown(coordinator.dispose);
    coordinator.attachWallet('a', requiresAuthentication: true);
    final password = TextEditingController();
    addTearDown(password.dispose);
    const field = Key('unlock-password');
    await _pumpBoundary(
      tester,
      coordinator,
      authenticationContent: _passwordField(field, password),
      home: const Scaffold(body: Text('Sensitive balance')),
    );
    expect(tester.testTextInput.hasAnyClients, isTrue);

    await _autofill(
      tester,
      whileInactive: () {
        // Covered, yet the form stays mounted with its field focused.
        expect(find.byKey(_cover), findsOneWidget);
        expect(find.byKey(field), findsOneWidget);
        expect(tester.testTextInput.hasAnyClients, isTrue);
      },
    );
    expect(find.byKey(_cover), findsNothing);
    expect(password.text, 'saved-password');
    expect(coordinator.state.isLocked, isTrue);
  }, variant: _handheld);

  testWidgets('a saved password reaches a dialog over the wallet', (
    tester,
  ) async {
    final coordinator = WalletUnlockCoordinator(
      operationGate: WalletOperationGate(),
    );
    addTearDown(coordinator.dispose);
    coordinator.attachWallet(
      'a',
      requiresAuthentication: true,
      authenticated: true,
    );
    final password = TextEditingController();
    addTearDown(password.dispose);
    const field = Key('dialog-password');
    await _pumpBoundary(
      tester,
      coordinator,
      home: const Scaffold(body: Text('Sensitive balance')),
    );
    showDialog<void>(
      context: tester.element(find.text('Sensitive balance')),
      builder: (_) => AlertDialog(content: _passwordField(field, password)),
    );
    await tester.pumpAndSettle();
    expect(tester.testTextInput.hasAnyClients, isTrue);

    await _autofill(
      tester,
      whileInactive: () {
        expect(find.byKey(_cover), findsOneWidget);
        expect(tester.testTextInput.hasAnyClients, isTrue);
      },
    );
    expect(password.text, 'saved-password');
    expect(coordinator.state.isLocked, isFalse);
  }, variant: _handheld);

  testWidgets('Confirm wallet access submits a password AutoFill typed', (
    tester,
  ) async {
    final access = _TypedPassword();
    addTearDown(access.unlockCoordinator.dispose);
    final harness = LegalFormHarness();
    harness.auth.emit(AuthBlocState.loggedIn(accessibilityUser()));
    await harness.pump(
      tester,
      RepositoryProvider<WalletAccessService>.value(
        value: access,
        child: PasswordDialogContentWithLoading(
          wallet: accessibilityUser().wallet,
          onPasswordValidated: (_) async => true,
          onComplete: (_) {},
          onCancel: () {},
        ),
      ),
      disableAnimations: true,
    );
    await tester.pumpAndSettle();
    const field = Key('confirmation-showing-operation');
    await tester.tap(find.byKey(field));
    await tester.pump();

    await _autofill(tester, coordinator: access.unlockCoordinator);
    final input = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(field),
        matching: find.byType(EditableText),
      ),
    );
    expect(input.controller.text, 'saved-password');
    await tester.tap(find.widgetWithText(UiPrimaryButton, 'continueText'.tr()));
    await tester.pumpAndSettle();
    expect(access.authorized, ['saved-password']);
  }, variant: _handheld);

  group('a typed password follows the lifecycle rule in', () {
    testWidgets('Confirm wallet access', (tester) async {
      await _pumpSignedIn(
        tester,
        PasswordDialogContentWithLoading(
          wallet: accessibilityUser().wallet,
          onPasswordValidated: (_) async => true,
          onComplete: (_) {},
          onCancel: () {},
        ),
      );
      await _expectTypedPasswordRule(tester);
    }, variant: _handheld);

    testWidgets('the lock screen', (tester) async {
      final access = _TypedPassword();
      addTearDown(access.unlockCoordinator.dispose);
      access.unlockCoordinator.attachWallet(
        'accessibility-entry',
        requiresAuthentication: true,
      );
      final harness = LegalFormHarness();
      harness.auth.emit(AuthBlocState.loggedIn(accessibilityUser()));
      await harness.pump(
        tester,
        RepositoryProvider<WalletAccessService>.value(
          value: access,
          child: const SizedBox(
            height: 650,
            child: WalletAccessBoundary(child: Text('Wallet contents')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wallet-lock-password')), findsOneWidget);
      await _expectTypedPasswordRule(tester);
      expect(access.unlockCoordinator.state.isLocked, isTrue);
    }, variant: _handheld);

    testWidgets('Change password', (tester) async {
      await _pumpSignedIn(tester, const PasswordUpdatePage());
      expect(_passwordFields(), findsNWidgets(3));
      await _expectTypedPasswordRule(tester);
    }, variant: _handheld);
  });
}
