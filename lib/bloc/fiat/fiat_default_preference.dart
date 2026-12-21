import 'package:komodo_cex_market_data/komodo_cex_market_data.dart'
    as market_data;
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:web_dex/services/storage/base_storage.dart';
import 'package:web_dex/shared/constants.dart';

/// [rawValue] as the code of a fiat currency the app knows, or null.
String? normalizeDefaultFiatPreferenceValue(String? rawValue) {
  if (rawValue == null) {
    return null;
  }

  final trimmed = rawValue.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  final resolved = market_data.FiatCurrency.fromString(trimmed);
  return resolved?.symbol;
}

/// The fiat currency the buyer last paid in, kept in the app's storage.
class StoredFiatPreference implements FiatPreferenceStore {
  /// Keeps the currency in [storage].
  const StoredFiatPreference(this._storage);

  final BaseStorage _storage;

  @override
  Future<String?> fiatCode() async {
    final stored = await _storage.read(defaultFiatPreferenceKey);
    if (stored is! String) return null;
    final code = stored.trim().toUpperCase();
    return code.isEmpty ? null : code;
  }

  @override
  Future<void> saveFiatCode(String code) async {
    await _storage.write(defaultFiatPreferenceKey, code);
  }
}
