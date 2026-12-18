import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart';
import 'package:web_dex/services/file_loader/guarded_file_saver.dart';
import 'package:web_dex/services/security/private_key_export_delivery.dart';
import 'package:web_dex/services/security/private_key_export_document.dart';

import 'private_key_export_test_support.dart';

void main() => testPrivateKeyExportDelivery();

void testPrivateKeyExportDelivery() {
  group('Private key export output boundary', () {
    test('copy synchronously rechecks after asynchronous validation', () async {
      var current = true;
      var outputCalls = 0;
      final delivery = PlatformPrivateKeyExportDelivery(
        fileSaver: _FileSaver(),
        copy: (_) async {
          outputCalls++;
        },
      );
      await expectLater(
        delivery.deliver(
          action: PrivateKeyExportAction.copy,
          content: SensitiveString(exportKeySentinel),
          beforeWrite: () async {
            scheduleMicrotask(() => current = false);
          },
          beforeCommit: () {
            if (!current) throw StateError('session changed');
          },
        ),
        throwsStateError,
      );
      expect(outputCalls, 0);
    });

    testWidgets('copy goes through the secret clipboard by default', (
      tester,
    ) async {
      const controls = MethodChannel('gleec.wallet/device_controls');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(controls, (call) async {
        calls.add(call);
        return call.method == 'copySecret' ? 'copy-id' : 'cleared';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(controls, null));
      final plainCopies = <Object?>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') plainCopies.add(call.arguments);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final delivery = PlatformPrivateKeyExportDelivery(
        fileSaver: _FileSaver(),
      );

      await delivery.deliver(
        action: PrivateKeyExportAction.copy,
        content: SensitiveString(exportKeySentinel),
        beforeWrite: () async {},
        beforeCommit: () {},
      );
      expect(plainCopies, isEmpty);
      expect(calls.single.method, 'copySecret');
      expect(calls.single.arguments, containsPair('sensitive', true));

      await tester.pump(const Duration(minutes: 1));
      expect(calls.last.method, 'clearSecret');
    });

    test(
      'download forwards both checks and keeps unconfirmed distinct',
      () async {
        final saver = _FileSaver();
        final order = <String>[];
        final delivery = PlatformPrivateKeyExportDelivery(fileSaver: saver);
        final result = await delivery.deliver(
          action: PrivateKeyExportAction.download,
          content: SensitiveString(exportKeySentinel),
          beforeWrite: () async {
            order.add('async');
          },
          beforeCommit: () {
            order.add('sync');
          },
        );
        expect(order, ['async', 'sync']);
        expect(saver.data, exportKeySentinel);
        expect(result, PrivateKeyExportDeliveryOutcome.unconfirmed);
      },
    );

    test(
      'document exports supported keys and marks TRON assets unavailable',
      () {
        final content = privateKeyExportDocument(exportTestResult());
        final json = jsonDecode(content.value) as Map<String, dynamic>;
        expect(json['format'], 'gleec-private-key-export');
        expect(json['version'], 1);
        expect(json['complete_for_displayed_assets'], isFalse);
        expect(json, isNot(contains('contains_active_address_only')));
        final assets = json['assets'] as List<dynamic>;
        expect(assets[0]['coverage'], {
          'kind': 'offlineHdRange',
          'account_index': 0,
          'start_index': 0,
          'end_index': 10,
          'chain': 'External',
        });
        expect(assets[1]['asset_id']['coin'], 'ETH');
        expect(assets[1]['keys'], hasLength(1));
        for (final asset in assets.skip(2).take(2)) {
          expect(asset['unavailable_reason'], 'unsupportedProtocol');
          expect(asset['keys'], isEmpty);
          expect(asset, isNot(contains('coverage')));
        }
        expect(assets[4]['unavailable_reason'], 'assetUnavailable');
        expect(assets[4]['keys'], isEmpty);
        expect(content.value, contains(exportKeySentinel));
        expect(content.toString(), isNot(contains(exportKeySentinel)));
      },
    );
  });
}

class _FileSaver implements GuardedFileSaver {
  String? data;

  @override
  Future<FileSaveOutcome> save({
    required String fileName,
    required String data,
    required Future<void> Function() beforeWrite,
    required void Function() beforeCommit,
    GuardedDestinationSelector? selectDestination,
  }) async {
    await beforeWrite();
    beforeCommit();
    this.data = data;
    return FileSaveOutcome.unconfirmed;
  }
}
