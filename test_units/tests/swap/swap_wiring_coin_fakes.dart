import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komodo_defi_local_auth/komodo_defi_local_auth.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
// The SDK does not export the asset manager's type.
// ignore: implementation_imports
import 'package:komodo_defi_sdk/src/assets/asset_manager.dart'
    show AssetManager;
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/bloc/analytics/analytics_event.dart';
import 'package:web_dex/bloc/analytics/analytics_bloc.dart';
import 'package:web_dex/bloc/cex_market_data/portfolio_growth/portfolio_growth_repository.dart';
import 'package:web_dex/bloc/cex_market_data/profit_loss/profit_loss_repository.dart';
import 'package:web_dex/bloc/coins_bloc/coins_bloc.dart';
import 'package:web_dex/bloc/taker_form/taker_bloc.dart';
import 'package:web_dex/bloc/taker_form/taker_event.dart';
import 'package:web_dex/bloc/trading_status/trading_status_bloc.dart';
import 'package:web_dex/bloc/transaction_history/transaction_history_bloc.dart';
import 'package:web_dex/bloc/transaction_history/transaction_history_state.dart';
import 'package:web_dex/shared/trading/trading_asset_policy.dart';

/// DOC, a test-network UTXO coin.
final docAsset = Asset.fromJson(const {
  'coin': 'DOC',
  'type': 'Smart Chain',
  'name': 'Doc',
  'fname': 'Doc',
  'wallet_only': false,
  'mm2': 1,
  'chain_id': 141,
  'decimals': 8,
  'is_testnet': true,
  'required_confirmations': 1,
  'derivation_path': "m/44'/141'/0'",
  'protocol': {'type': 'UTXO'},
});

/// A wallet-only coin on a network routes serve. Like DOC it is on a test
/// network, so its page's charts settle at once.
final walletOnlySepoliaAsset = Asset.fromJson(const {
  'coin': 'SEPOLIAETH',
  'type': 'ETH',
  // Short enough for the phone page's title in the test font.
  'name': 'Sep',
  'fname': 'Sep',
  'wallet_only': true,
  'mm2': 1,
  'chain_id': 11155111,
  'is_testnet': true,
  'required_confirmations': 3,
  'derivation_path': "m/44'/60'",
  'protocol': {
    'type': 'ETH',
    'protocol_data': {'chain_id': 11155111},
  },
  'swap_contract_address': '0x0000000000000000000000000000000000000001',
  'fallback_swap_contract': '0x0000000000000000000000000000000000000001',
  'nodes': <Map<String, dynamic>>[],
});

/// TRX, wallet-only in the coins config, as the order book sees it.
final trxAsset = Asset.fromJson(const {
  'coin': 'TRX',
  'type': 'TRX',
  'name': 'TRON',
  'fname': 'TRON',
  'wallet_only': true,
  'mm2': 1,
  'decimals': 6,
  'derivation_path': "m/44'/195'",
  'protocol': {
    'type': 'TRX',
    'protocol_data': {'network': 'Mainnet'},
  },
  'nodes': <Map<String, dynamic>>[],
}, knownIds: const {});

/// USDT-TRC20, which the order book also refuses as GasFree custody-backed.
final usdtTrc20Asset = Asset.fromJson(
  const {
    'coin': 'USDT-TRC20',
    'type': 'TRC-20',
    'name': 'Tether',
    'fname': 'Tether',
    'wallet_only': true,
    'mm2': 1,
    'decimals': 6,
    'derivation_path': "m/44'/195'",
    'contract_address': 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t',
    'parent_coin': 'TRX',
    'protocol': {
      'type': 'TRC20',
      'protocol_data': {
        'platform': 'TRX',
        'contract_address': 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t',
      },
    },
    'nodes': <Map<String, dynamic>>[],
  },
  knownIds: {trxAsset.id},
);

/// Trading as the app sets it up, its policy reading [assets]' config, so the
/// order book refuses wallet-only coins.
TradingStatusLoadSuccess appTradingStatus(
  Iterable<Asset> assets, {
  Set<AssetId>? disallowedAssets,
}) {
  final catalog = {for (final asset in assets) asset.id.id: asset};
  return TradingStatusLoadSuccess(
    disallowedAssets: disallowedAssets,
    tradingPolicy: TradingAssetPolicy(assetOf: (id) => catalog[id]),
  );
}

/// What a coin page reads from the SDK: one signed-in wallet holding
/// [assets], [docAsset] unless given, with no price.
class CoinPageSdk implements KomodoDefiSdk {
  CoinPageSdk(KdfUser user, {Iterable<Asset>? assets})
    : auth = _CoinPageAuth(user),
      assets = _KnownAssets(assets ?? [docAsset]);

  @override
  final KomodoDefiLocalAuth auth;

  @override
  final BalanceManager balances = _OneCoin();

  @override
  final MarketDataManager marketData = _NoPrices();

  @override
  final AssetManager assets;

  @override
  final ActivatedAssetsCache activatedAssetsCache = _NothingActive();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CoinPageAuth implements KomodoDefiLocalAuth {
  _CoinPageAuth(this.user);

  final KdfUser user;

  @override
  Future<KdfUser?> get currentUser async => user;

  @override
  Stream<KdfUser?> watchCurrentUser() => Stream.value(user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OneCoin implements BalanceManager {
  static final _balance = BalanceInfo(
    total: Decimal.one,
    spendable: Decimal.one,
    unspendable: Decimal.zero,
  );

  @override
  BalanceInfo? lastKnown(AssetId assetId) => _balance;

  @override
  Future<BalanceInfo> getBalance(
    AssetId assetId, {
    bool forceRefresh = false,
  }) async => _balance;

  @override
  Stream<BalanceInfo> watchBalance(
    AssetId assetId, {
    bool activateIfNeeded = true,
  }) => Stream.value(_balance);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoPrices implements MarketDataManager {
  @override
  Decimal? priceIfKnown(
    AssetId assetId, {
    DateTime? priceDate,
    QuoteCurrency quoteCurrency = Stablecoin.usdt,
  }) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _KnownAssets implements AssetManager {
  _KnownAssets(Iterable<Asset> assets)
    : available = {for (final asset in assets) asset.id: asset};

  @override
  final Map<AssetId, Asset> available;

  @override
  Set<Asset> findAssetsByConfigId(String ticker) => {
    for (final asset in available.values)
      if (asset.id.id == ticker) asset,
  };

  @override
  Asset? fromId(AssetId id) => available[id];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NothingActive implements ActivatedAssetsCache {
  @override
  Future<Set<AssetId>> getActivatedAssetIds({
    bool forceRefresh = false,
  }) async => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Analytics that drops every event.
class SilentAnalytics implements AnalyticsBloc {
  @override
  void add(AnalyticsEvent event) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NoGrowthCharts implements PortfolioGrowthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NoProfitLoss implements ProfitLossRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCoinsBloc extends Cubit<CoinsState> implements CoinsBloc {
  FakeCoinsBloc() : super(CoinsState.initial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeTransactionHistoryBloc extends Cubit<TransactionHistoryState>
    implements TransactionHistoryBloc {
  FakeTransactionHistoryBloc()
    : super(
        const TransactionHistoryState(
          transactions: [],
          loading: false,
          error: null,
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The full trading form's bloc, recording what it is asked to do.
class RecordingTakerBloc implements TakerBloc {
  final List<TakerEvent> events = [];

  @override
  void add(TakerEvent event) => events.add(event);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
