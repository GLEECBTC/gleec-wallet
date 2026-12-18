import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:web_dex/app_config/app_config.dart' show excludedAssetList;
import 'package:web_dex/bloc/fiat/wallet_fiat_onramp_wallet.dart';
import 'package:web_dex/bloc/trading_status/trading_status_service.dart';

import '../swap/swap_src_sdk_fakes.dart';
import '../swap/swap_test_fixtures.dart';

void main() {
  late SrcSdk sdk;
  late SrcCoinsRepo coins;
  late _FakeTradingStatus tradingStatus;

  final bitcoin = assetFor(
    assetOf('BTC-segwit', name: 'Bitcoin', subClass: CoinSubClass.utxo),
  );
  final litecoin = assetFor(
    assetOf('LTC-segwit', name: 'litecoin', subClass: CoinSubClass.utxo),
  );
  final bitcoinKeys = pubkeysOf(bitcoin.id, [keyOf('bc1q-address')]);

  WalletFiatOnrampWallet wallet() => WalletFiatOnrampWallet(
    sdk: sdk,
    coinsRepo: coins,
    tradingStatus: tradingStatus,
    pubkeysMaxAttempts: 2,
    pubkeysRetryDelay: Duration.zero,
  );

  setUp(() {
    sdk = SrcSdk();
    coins = SrcCoinsRepo();
    tradingStatus = _FakeTradingStatus();
  });

  group('The assets the on-ramp offers', () {
    test('are the wallet’s, by name', () async {
      sdk.assets
        ..add(litecoin)
        ..add(bitcoin);

      final assets = await wallet().assets();

      expect(assets.map((asset) => asset.id), [bitcoin.id, litecoin.id]);
    });

    test('leave out those the wallet never offers', () async {
      final excluded = assetFor(assetOf(excludedAssetList.first));
      sdk.assets
        ..add(bitcoin)
        ..add(excluded);

      final assets = await wallet().assets();

      expect(assets.map((asset) => asset.id), [bitcoin.id]);
    });

    test('leave out those blocked where the buyer is', () async {
      sdk.assets
        ..add(bitcoin)
        ..add(litecoin);
      tradingStatus.blocked.add(litecoin.id);

      final assets = await wallet().assets();

      expect(assets.map((asset) => asset.id), [bitcoin.id]);
    });
  });

  group('The receive addresses', () {
    test('activate the asset through the coins repository first', () async {
      sdk.pubkeys.known[bitcoin.id] = bitcoinKeys;

      expect(await wallet().addressesFor(bitcoin), bitcoinKeys);
      expect(coins.activations, [
        [bitcoin],
      ]);
      expect(sdk.pubkeys.fetched, isEmpty, reason: 'the known ones serve');
    });

    test('are fetched when none are known yet', () async {
      sdk.pubkeys.fetchable[bitcoin.id] = bitcoinKeys;

      expect(await wallet().addressesFor(bitcoin), bitcoinKeys);
      expect(sdk.pubkeys.fetched, [bitcoin.id]);
    });

    test('fail with the wallet’s error once the attempts run out', () async {
      await expectLater(
        wallet().addressesFor(bitcoin),
        throwsA(isA<StateError>()),
      );
      expect(sdk.pubkeys.fetched, [bitcoin.id, bitcoin.id]);
    });
  });
}

class _FakeTradingStatus implements TradingStatusService {
  final Set<AssetId> blocked = {};

  @override
  bool isAssetBlocked(AssetId assetId) => blocked.contains(assetId);

  @override
  List<Asset> filterAllowedAssets(List<Asset> assets) =>
      assets.where((asset) => !isAssetBlocked(asset.id)).toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
