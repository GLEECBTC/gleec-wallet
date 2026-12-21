// The analyzer does not recognize this repository's test_units directory.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/bloc/fiat/stored_fiat_orders.dart';
import 'package:web_dex/services/storage/app_storage.dart';
import 'package:web_dex/services/storage/base_storage.dart';

FiatOrder _order(String id) => FiatOrder.opened(
  FiatCheckout(
    providerId: 'transak',
    providerName: 'Transak',
    orderId: id,
    url: Uri.parse('https://global.transak.com?apiKey=key&sessionId=s'),
    trackingRef: 'key_$id',
  ),
  DateTime.utc(2026, 12, 21, 15),
).reported(FiatOrderStatus.pendingPayment, DateTime.utc(2026, 12, 21, 16));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group("A wallet's fiat orders in the app's storage", () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    tearDown(() => SharedPreferences.setMockInitialValues({}));

    test('read back as the order book wrote them', () async {
      final orders = StoredFiatOrders(AppStorage());
      final kept = [
        for (final order in [_order('order-2'), _order('order-1')])
          order.toJson(),
      ];

      await orders.write('wallet-a', kept);

      expect(await orders.read('wallet-a'), kept);
    });

    test('are kept apart for each wallet', () async {
      final orders = StoredFiatOrders(AppStorage());

      await orders.write('wallet-a', [_order('order-a').toJson()]);
      await orders.write('wallet-b:hash', [_order('order-b').toJson()]);

      expect((await orders.read('wallet-a')).single['id'], 'order-a');
      expect((await orders.read('wallet-b:hash')).single['id'], 'order-b');
      expect(await orders.read('wallet-c'), isEmpty);
    });

    test('leave nothing behind once none are left', () async {
      final storage = _FakeStorage();
      final orders = StoredFiatOrders(storage);
      await orders.write('wallet-a', [_order('order-1').toJson()]);

      await orders.write('wallet-a', const []);

      expect(storage.values, isEmpty);
      expect(await orders.read('wallet-a'), isEmpty);
    });
  });

  group('Reading fiat orders', () {
    test('accepts orders kept as JSON text', () async {
      final orders = StoredFiatOrders(
        _FakeStorage({
          StoredFiatOrders.keyFor('wallet-a'): '[{"id": "order-1"}]',
        }),
      );

      expect(await orders.read('wallet-a'), [
        {'id': 'order-1'},
      ]);
    });

    test('skips entries that are no order', () async {
      final orders = StoredFiatOrders(
        _FakeStorage({
          StoredFiatOrders.keyFor('wallet-a'): [
            'order-1',
            {'id': 'order-2'},
          ],
        }),
      );

      expect(await orders.read('wallet-a'), [
        {'id': 'order-2'},
      ]);
    });

    test('fails on a value that is no list, for the book to report', () {
      final orders = StoredFiatOrders(
        _FakeStorage({StoredFiatOrders.keyFor('wallet-a'): 42}),
      );

      expect(orders.read('wallet-a'), throwsFormatException);
    });

    // The book logs the error, and an order's reference lets anyone follow
    // it.
    for (final (label, stored) in [
      ('text that is no JSON', '[{"trackingRef": "key_order-1"'),
      ('a value that is no list', {'trackingRef': 'key_order-1'}),
    ]) {
      test('fails on $label without quoting it', () async {
        final orders = StoredFiatOrders(
          _FakeStorage({StoredFiatOrders.keyFor('wallet-a'): stored}),
        );

        final error = await orders
            .read('wallet-a')
            .then<Object?>((_) => null, onError: (Object error) => error);

        expect(error, isFormatException);
        expect((error! as FormatException).source, isNull);
        expect('$error', isNot(contains('key_order-1')));
      });
    }
  });

  test('Writing fiat orders fails when the storage refuses them, for the '
      'book to report', () {
    final orders = StoredFiatOrders(_FakeStorage.refusing());

    expect(
      orders.write('wallet-a', [_order('order-1').toJson()]),
      throwsStateError,
    );
  });
}

class _FakeStorage implements BaseStorage {
  _FakeStorage([Map<String, Object?>? values])
    : values = {...?values},
      refuses = false;

  /// A storage that refuses every write, as the app's storage does when
  /// the platform fails.
  _FakeStorage.refusing() : values = {}, refuses = true;

  final Map<String, Object?> values;
  final bool refuses;

  @override
  Future<bool> delete(String key) async => values.remove(key) != null;

  @override
  Future<dynamic> read(String key) async => values[key];

  @override
  Future<bool> write(String key, dynamic data) async {
    if (refuses) return false;
    values[key] = data;
    return true;
  }
}
