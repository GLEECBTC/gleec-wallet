import 'package:easy_localization/easy_localization.dart';
import 'package:komodo_ui/komodo_ui.dart' show FiatOnrampStrings;
import 'package:web_dex/generated/codegen_loader.g.dart';

/// The Buy page's texts, from the app's translations.
class WalletFiatOnrampStrings extends FiatOnrampStrings {
  /// The texts in the app's current language.
  const WalletFiatOnrampStrings();

  @override
  String get amountLabel => LocaleKeys.fiatOnrampAmountLabel.tr();

  @override
  String get changeCurrency => LocaleKeys.fiatOnrampChangeCurrency.tr();

  @override
  String youGetAbout(String amount) =>
      LocaleKeys.fiatOnrampYouGetAbout.tr(args: [amount]);

  @override
  String get gettingPrices => LocaleKeys.fiatOnrampGettingPrices.tr();

  @override
  String assetOnNetwork(String symbol, String network) =>
      LocaleKeys.fiatOnrampAssetOnNetwork.tr(args: [symbol, network]);

  @override
  String get deliveredToWallet => LocaleKeys.fiatOnrampDeliveredToWallet.tr();

  @override
  String get chooseAsset => LocaleKeys.fiatOnrampChooseAsset.tr();

  @override
  String get chooseCurrency => LocaleKeys.fiatOnrampChooseCurrency.tr();

  @override
  String get search => LocaleKeys.search.tr();

  @override
  String get receiveAddress => LocaleKeys.fiatOnrampReceiveAddress.tr();

  @override
  String get chooseAddress => LocaleKeys.fiatOnrampChooseAddress.tr();

  @override
  String get copyAddress => LocaleKeys.fiatOnrampCopyAddress.tr();

  @override
  String get providerSection => LocaleKeys.fiatOnrampProviderSection.tr();

  @override
  String get feesIncluded => LocaleKeys.fiatOnrampFeesIncluded.tr();

  @override
  String get bestOffer => LocaleKeys.bestOffer.tr();

  @override
  String belowBest(String percent) =>
      LocaleKeys.fiatOnrampBelowBest.tr(args: [percent]);

  @override
  String partnerNotice(String provider) =>
      LocaleKeys.fiatOnrampPartnerNotice.tr(args: [provider]);

  @override
  String continueWith(String provider) =>
      LocaleKeys.fiatOnrampContinueWith.tr(args: [provider]);

  @override
  String get continueLabel => LocaleKeys.continueText.tr();

  @override
  String get notAvailableEverywhere =>
      LocaleKeys.fiatOnrampNotAvailableEverywhere.tr();

  @override
  String get amountInvalid => LocaleKeys.enterAmount.tr();

  @override
  String amountBelowMinimum(String minimum) =>
      LocaleKeys.fiatOnrampAmountBelowMinimum.tr(args: [minimum]);

  @override
  String amountAboveMaximum(String maximum) =>
      LocaleKeys.fiatOnrampAmountAboveMaximum.tr(args: [maximum]);

  @override
  String get unavailable => LocaleKeys.fiatProviderUnavailable.tr();

  @override
  String get temporarilyUnavailable =>
      LocaleKeys.fiatOnrampTemporarilyUnavailable.tr();

  @override
  String get noAddress => LocaleKeys.fiatOnrampNoAddress.tr();

  @override
  String get retry => LocaleKeys.tryAgain.tr();

  @override
  String orderOpened(String provider) =>
      LocaleKeys.fiatOnrampOrderOpened.tr(args: [provider]);

  @override
  String get openCheckout => LocaleKeys.fiatOnrampOpenCheckout.tr();

  @override
  String get orderPendingPayment =>
      LocaleKeys.fiatOnrampOrderPendingPayment.tr();

  @override
  String get orderInProgress => LocaleKeys.fiatOnrampOrderInProgress.tr();

  @override
  String get orderSucceeded => LocaleKeys.fiatOnrampOrderSucceeded.tr();

  @override
  String get orderFailed => LocaleKeys.fiatOnrampOrderFailed.tr();

  @override
  String orderReconnecting(String provider) =>
      LocaleKeys.fiatOnrampOrderReconnecting.tr(args: [provider]);

  @override
  String orderMayBeOutOfDate(String provider) =>
      LocaleKeys.fiatOnrampOrderMayBeOutOfDate.tr(args: [provider]);

  @override
  String orderNotTracked(String provider) =>
      LocaleKeys.fiatOnrampOrderNotTracked.tr(args: [provider]);

  @override
  String orderUnconfirmed(String provider) =>
      LocaleKeys.fiatOnrampOrderUnconfirmed.tr(args: [provider]);

  @override
  String get buyAgain => LocaleKeys.fiatOnrampBuyAgain.tr();

  @override
  String get openingCheckout => LocaleKeys.fiatOnrampOpeningCheckout.tr();
}
