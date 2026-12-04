// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart'
    show MnemonicValidator;
import 'package:web_dex/common/screen.dart';
import 'package:web_dex/model/wallet.dart';

import '../common/widget_tester_action_extensions.dart';
import '../common/widget_tester_pump_extension.dart';
import 'connect_wallet.dart';
import 'get_funded_wif.dart';

Future<void> restoreWalletToTest(WidgetTester tester) => restoreWalletWithSeed(
  tester,
  seed: getFundedWif(),
  walletName: 'my-wallet',
  password: 'Y7!m9pQ2rV4#sT6z',
);

Future<void> restoreWalletWithSeed(
  WidgetTester tester, {
  required String seed,
  required String walletName,
  required String password,
}) async {
  print('🔍 RESTORE WALLET: Starting wallet restoration test');

  final validator = MnemonicValidator();
  await validator.init();
  final Finder importWalletButton = find.byKey(
    const Key('import-wallet-button'),
  );
  final Finder nameField = find.byKey(const Key('name-wallet-field'));
  final Finder passwordField = find.byKey(const Key('create-password-field'));
  final Finder passwordConfirmField = find.byKey(
    const Key('create-password-field-confirm'),
  );
  final Finder importSeedField = find.byKey(const Key('import-seed-field'));
  final Finder importConfirmButton = find.byKey(
    const Key('confirm-seed-button'),
  );
  final Finder walletsManagerWrapper = find.byKey(
    const Key('wallets-manager-wrapper'),
  );
  final Finder walletTypeDropdown = find.byKey(
    const Key('wallet-import-type-dropdown'),
  );
  final Finder legacyOption = find
      .byWidgetPredicate(
        (widget) =>
            widget is DropdownMenuItem<WalletType> &&
            widget.value == WalletType.iguana,
        description: 'Legacy wallet type option',
      )
      .hitTestable();
  final Finder allowCustomSeedCheckbox = find.byKey(
    const Key('checkbox-custom-seed'),
  );
  final Finder customSeedDialogInput = find.byKey(
    const Key('custom-seed-dialog-input'),
  );
  final Finder customSeedDialogOkButton = find.byKey(
    const Key('custom-seed-dialog-ok-button'),
  );
  const String confirmCustomSeedText = 'I Understand';

  await tester.pumpAndSettle();
  print('🔍 RESTORE WALLET: Connecting wallet');
  isMobile
      ? await tapOnMobileConnectWallet(tester, WalletType.iguana)
      : await tapOnAppBarConnectWallet(tester, WalletType.iguana);

  print('🔍 RESTORE WALLET: Tapping import wallet button');
  await tester.ensureVisible(importWalletButton);
  await tester.tap(importWalletButton);
  await tester.pumpAndSettle();

  print('🔍 RESTORE WALLET: Entering wallet details');
  await tester.tapAndPump(nameField);
  await tester.enterText(nameField, walletName);
  await tester.enterText(importSeedField, seed);
  await tester.pump();

  // The WIF fixture needs Legacy derivation and explicit custom-seed consent.
  // Import keeps the selected wallet type when the recovery phrase changes.
  final isCustomSeed = !validator.validateBip39(seed);

  if (isCustomSeed) {
    print('🔍 RESTORE WALLET: Selecting Legacy for a custom seed');
    await tester.tapAndPump(walletTypeDropdown);
    await tester.tapAndPump(legacyOption);
    await tester.tapAndPump(allowCustomSeedCheckbox);
    await tester.enterText(customSeedDialogInput, confirmCustomSeedText);
    await tester.pumpNFrames(5);
    await tester.tapAndPump(customSeedDialogOkButton);
  }

  print('🔍 RESTORE WALLET: Confirming wallet creation');
  await tester.dragUntilVisible(
    importConfirmButton,
    walletsManagerWrapper,
    const Offset(0, -15),
  );
  await tester.pumpNFrames(10);
  await tester.tapAndPump(importConfirmButton);

  print('🔍 RESTORE WALLET: Setting up password');
  await tester.enterText(passwordField, password);
  await tester.enterText(passwordConfirmField, password);
  await tester.dragUntilVisible(
    importConfirmButton,
    walletsManagerWrapper,
    const Offset(0, -15),
  );
  await tester.pumpNFrames(10);
  await tester.tap(importConfirmButton);

  print('🔍 RESTORE WALLET: Waiting for completion');
  await tester.pumpUntilDisappear(walletsManagerWrapper);
  final skipPasskey = find.byKey(const Key('seed-restore-skip-passkey'));
  if (await tester.pumpUntilFoundOrMissing(
    skipPasskey,
    timeout: const Duration(seconds: 3),
    interval: const Duration(milliseconds: 100),
  )) {
    await tester.tapAndPump(skipPasskey);
  }
  print('🔍 RESTORE WALLET: Wallet restoration completed');
}
