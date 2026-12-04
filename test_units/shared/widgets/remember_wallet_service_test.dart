import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/shared/widgets/remember_wallet_service.dart';

void main() {
  test('sign-out resets remembered wallet presentation for the session', () {
    RememberWalletService.resetOnLogout();
    addTearDown(RememberWalletService.resetOnLogout);
    expect(RememberWalletService.hasShownRememberMeDialogThisSession, isFalse);
    expect(RememberWalletService.hasBeenLoggedInThisSession, isFalse);
    RememberWalletService.trackUserLoggedIn();
    expect(RememberWalletService.hasBeenLoggedInThisSession, isTrue);
    RememberWalletService.resetOnLogout();
    expect(RememberWalletService.hasShownRememberMeDialogThisSession, isFalse);
    expect(RememberWalletService.hasBeenLoggedInThisSession, isFalse);
  });
}
