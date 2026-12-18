// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:web_dex/common/screen.dart';
import 'package:web_dex/main.dart' as app;
import 'package:web_dex/views/common/header/actions/account_switcher.dart';

import '../../helpers/accept_alpha_warning.dart';
import '../../helpers/restore_wallet.dart';

Future<void> testImportWallet(WidgetTester tester) async {
  const walletName = 'my-wallet-restored';
  await restoreWalletWithSeed(
    tester,
    seed: 'my-custom-seed',
    walletName: walletName,
    password: 'Y7!m9pQ2rV4#sT6z',
  );
  if (!isMobile) {
    expect(find.widgetWithText(AccountSwitcher, walletName), findsOneWidget);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Run Wallet Import tests:', (WidgetTester tester) async {
    tester.testTextInput.register();
    await app.main();
    await tester.pumpAndSettle();
    print('ACCEPT ALPHA WARNING');
    await acceptAlphaWarning(tester);
    await testImportWallet(tester);
    await tester.pumpAndSettle();

    print('END WALLET IMPORT TESTS');
  }, semanticsEnabled: false);
}
