import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/bloc/fiat/fiat_default_preference.dart';
import 'package:web_dex/services/storage/base_storage.dart';
import 'package:web_dex/shared/constants.dart';

void main() {
  group('The stored fiat preference', () {
    test('reads the currency the buyer last chose', () async {
      final store = StoredFiatPreference(
        _FakeStorage({defaultFiatPreferenceKey: 'EUR'}),
      );

      expect(await store.fiatCode(), 'EUR');
    });

    test('reads a currency the settings migration kept untidily', () async {
      final store = StoredFiatPreference(
        _FakeStorage({defaultFiatPreferenceKey: ' gbp '}),
      );

      expect(await store.fiatCode(), 'GBP');
    });

    test('reads nothing when no currency was kept', () async {
      expect(await StoredFiatPreference(_FakeStorage()).fiatCode(), isNull);
    });

    test('reads nothing from a value that is no currency code', () async {
      for (final value in <Object>[42, '', '   ']) {
        final store = StoredFiatPreference(
          _FakeStorage({defaultFiatPreferenceKey: value}),
        );

        expect(await store.fiatCode(), isNull, reason: '$value');
      }
    });

    test('keeps the currency the buyer chooses', () async {
      final storage = _FakeStorage();

      await StoredFiatPreference(storage).saveFiatCode('CHF');

      expect(storage.values[defaultFiatPreferenceKey], 'CHF');
    });
  });

  group('A fiat preference from the legacy settings', () {
    test('becomes the code of a currency the app knows', () {
      expect(normalizeDefaultFiatPreferenceValue(' eur '), 'EUR');
    });

    test('is dropped when it names no currency', () {
      expect(normalizeDefaultFiatPreferenceValue('XYZ'), isNull);
      expect(normalizeDefaultFiatPreferenceValue('  '), isNull);
      expect(normalizeDefaultFiatPreferenceValue(null), isNull);
    });
  });
}

class _FakeStorage implements BaseStorage {
  _FakeStorage([Map<String, Object?>? values]) : values = {...?values};

  final Map<String, Object?> values;

  @override
  Future<bool> delete(String key) async => values.remove(key) != null;

  @override
  Future<dynamic> read(String key) async => values[key];

  @override
  Future<bool> write(String key, dynamic data) async {
    values[key] = data;
    return true;
  }
}
