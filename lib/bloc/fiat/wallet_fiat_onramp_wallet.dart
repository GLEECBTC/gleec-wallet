import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart'
    show ConstantBackoff, retry;
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:web_dex/app_config/app_config.dart' show excludedAssetList;
import 'package:web_dex/bloc/coins_bloc/coins_repo.dart';
import 'package:web_dex/bloc/trading_status/trading_status_service.dart';

/// The wallet as the fiat on-ramp sees it: what it can receive, and where.
class WalletFiatOnrampWallet implements FiatOnrampWallet {
  /// Reads assets and addresses from [sdk], activating an asset through
  /// [coinsRepo] before its addresses are read, and leaves out the assets
  /// [tradingStatus] blocks.
  WalletFiatOnrampWallet({
    required this._sdk,
    required this._coinsRepo,
    required this._tradingStatus,
    this._pubkeysMaxAttempts = 20,
    this._pubkeysRetryDelay = const Duration(milliseconds: 500),
  });

  final KomodoDefiSdk _sdk;
  final CoinsRepo _coinsRepo;
  final TradingStatusService _tradingStatus;
  final int _pubkeysMaxAttempts;
  final Duration _pubkeysRetryDelay;

  /// Every asset the wallet supports, less those it never offers and those
  /// blocked where the buyer is, by name.
  @override
  Future<List<Asset>> assets() async {
    final assets = _tradingStatus.filterAllowedAssets([
      for (final asset in _sdk.assets.available.values)
        if (!excludedAssetList.contains(asset.id.id)) asset,
    ]);
    return assets..sort(
      (a, b) => a.id.name.toLowerCase().compareTo(b.id.name.toLowerCase()),
    );
  }

  @override
  Future<AssetPubkeys> addressesFor(Asset asset) async {
    // Through CoinsRepo, so that the coins list hears of the activation.
    await _coinsRepo.activateAssetsSync([asset]);
    return _sdk.pubkeys.lastKnown(asset.id) ??
        await retry<AssetPubkeys>(
          () => _sdk.pubkeys.getPubkeys(asset),
          maxAttempts: _pubkeysMaxAttempts,
          backoffStrategy: ConstantBackoff(delay: _pubkeysRetryDelay),
        );
  }
}
