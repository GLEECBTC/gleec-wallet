import 'dart:convert';

import 'package:komodo_defi_types/komodo_defi_type_utils.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:web_dex/services/storage/base_storage.dart';

/// Each wallet's on-ramp orders, kept in the app's storage.
class StoredFiatOrders implements FiatOrderStore {
  /// Keeps the orders in [storage].
  const StoredFiatOrders(this._storage);

  final BaseStorage _storage;

  /// The storage key of the orders of the wallet [walletKey].
  static String keyFor(String walletKey) => 'fiat_orders_v1:$walletKey';

  /// Its errors leave out what was stored: the orders' references let
  /// anyone follow them.
  @override
  Future<List<JsonMap>> read(String walletKey) async {
    var stored = await _storage.read(keyFor(walletKey));
    // The app's storage decodes JSON text; other storage may keep it as is.
    if (stored is String) stored = _decode(stored);
    if (stored == null) return const [];
    if (stored is! List) {
      throw const FormatException('Fiat orders are not a list');
    }
    return [
      for (final order in stored)
        if (order is Map) JsonMap.from(order),
    ];
  }

  static Object? _decode(String stored) {
    try {
      return jsonDecode(stored);
    } on FormatException {
      // Its message would quote the text.
      throw const FormatException('Fiat orders are not JSON');
    }
  }

  @override
  Future<void> write(String walletKey, List<JsonMap> orders) async {
    final key = keyFor(walletKey);
    if (orders.isEmpty) {
      await _storage.delete(key);
    } else if (!await _storage.write(key, orders)) {
      throw StateError('The storage refused the fiat orders');
    }
  }
}
