import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/services/clipboard/secret_clipboard.dart';
import 'package:web_dex/services/clipboard/secret_clipboard_platform.dart';
import 'package:web_dex/services/clipboard/win32_clipboard_api.dart';

import '../device/fake_win32_window.dart';

part 'secret_clipboard_windows_cases.dart';

const _channel = MethodChannel('gleec.wallet/device_controls');

class _Win32 implements WindowsClipboardApi {
  int sequence = 7;
  bool unreadable = false;
  int busyFor = 0;
  bool isOpen = false;
  final calls = <String>[];

  /// Calls, as [calls] names them, that Windows refuses.
  final refused = <String>{};
  final _formats = <String, int>{};

  @override
  int sequenceNumber() => unreadable ? 0 : sequence;

  @override
  bool open([int owner = 0]) {
    calls.add(owner == 0 ? 'open' : 'open as $owner');
    if (busyFor > 0) {
      busyFor--;
      return false;
    }
    return isOpen = true;
  }

  @override
  bool empty() => _change('empty');

  @override
  void close() {
    calls.add('close');
    isOpen = false;
  }

  @override
  int registerFormat(String name) {
    calls.add('register $name');
    if (refused.contains('register $name')) return 0;
    return _formats.putIfAbsent(name, () => 0xC000 + _formats.length);
  }

  @override
  bool setText(String text) => _change('set text $text');

  @override
  bool setDword(int format, int value) {
    final name = _formats.entries.firstWhere((e) => e.value == format).key;
    return _change('set $name $value');
  }

  bool _change(String call) {
    calls.add(call);
    expect(isOpen, isTrue);
    if (refused.contains(call)) return false;
    sequence++;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('MethodChannelSecretClipboard', () {
    late List<MethodCall> calls;
    late List<String> plainCopies;
    late SecretClipboardPlatform platform;

    setUp(() {
      calls = [];
      plainCopies = [];
      platform = MethodChannelSecretClipboard(
        plainCopy: (text) async => plainCopies.add(text),
      );
    });
    tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    void answer(Object? Function(MethodCall call) reply) =>
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          return reply(call);
        });

    test('passes the secret with the sensitive flags', () async {
      answer((_) => 'copy-id');

      final token = await platform.write(
        'phrase words',
        expiresAfter: const Duration(minutes: 1),
      );

      expect(token, 'copy-id');
      expect(calls.single.method, 'copySecret');
      expect(calls.single.arguments, {
        'text': 'phrase words',
        'sensitive': true,
        'localOnly': true,
        'expiresAfterMs': 60000,
      });
      expect(plainCopies, isEmpty);
    });

    test('asks to clear with the token the copy returned', () async {
      for (final (reply, outcome) in [
        ('cleared', SecretClipboardClear.cleared),
        ('left', SecretClipboardClear.left),
        ('deferred', SecretClipboardClear.deferred),
        ('something new', SecretClipboardClear.left),
      ]) {
        answer((_) => reply);
        expect(await platform.clear(41), outcome);
        expect(calls.last.method, 'clearSecret');
        expect(calls.last.arguments, {'token': 41});
      }
    });

    test('copies plainly, without a clear, where the runner cannot', () async {
      final token = await platform.write(
        'phrase words',
        expiresAfter: const Duration(minutes: 1),
      );

      expect(token, isNull);
      expect(plainCopies, ['phrase words']);
    });

    test('a failed secret copy is not retried as a plain copy', () async {
      answer((_) => throw PlatformException(code: 'unavailable'));

      await expectLater(
        platform.write(
          'phrase words',
          expiresAfter: const Duration(minutes: 1),
        ),
        throwsA(isA<PlatformException>()),
      );
      expect(plainCopies, isEmpty);
    });
  });

  group('PlainSecretClipboard', () {
    test('copies plainly and never clears', () async {
      final copies = <String>[];
      final platform = PlainSecretClipboard(
        plainCopy: (text) async => copies.add(text),
      );

      expect(
        await platform.write(
          'phrase words',
          expiresAfter: const Duration(minutes: 1),
        ),
        isNull,
      );
      expect(copies, ['phrase words']);
      expect(await platform.clear(1), SecretClipboardClear.left);
    });
  });

  group('WindowsSecretClipboard', () {
    late _Win32 win32;
    late List<String> copies;
    late WindowsSecretClipboard platform;

    setUp(() {
      win32 = _Win32();
      copies = [];
      platform = WindowsSecretClipboard(
        win32,
        plainCopy: (text) async {
          copies.add(text);
          win32.sequence++;
        },
        busyDelay: Duration.zero,
      );
    });

    Future<Object?> copy() => platform.write(
      'phrase words',
      expiresAfter: const Duration(minutes: 1),
    );

    test(
      'empties the clipboard while its sequence number is unchanged',
      () async {
        final token = await copy();
        expect(copies, ['phrase words']);
        expect(token, 8);

        expect(await platform.clear(token!), SecretClipboardClear.cleared);
        expect(win32.calls, ['open', 'empty', 'close']);
      },
    );

    test('never empties a newer copy', () async {
      final token = await copy();
      win32.sequence++;

      expect(await platform.clear(token!), SecretClipboardClear.left);
      expect(win32.calls, ['open', 'close']);
    });

    test('waits while another app holds the clipboard', () async {
      final token = await copy();
      win32.busyFor = 2;

      expect(await platform.clear(token!), SecretClipboardClear.cleared);
      expect(win32.calls, ['open', 'open', 'open', 'empty', 'close']);
    });

    test('defers when the clipboard stays busy', () async {
      final token = await copy();
      win32.busyFor = 100;

      expect(await platform.clear(token!), SecretClipboardClear.deferred);
      expect(win32.calls, List.filled(5, 'open'));
      expect(win32.isOpen, isFalse);
    });

    test('cannot clear later when the sequence number is unreadable', () async {
      win32.unreadable = true;
      expect(await copy(), isNull);
      expect(copies, ['phrase words']);
    });
  });

  _windowsUnrecordedCopyCases();

  group('secretClipboardPlatform', () {
    test('picks the backend for each platform', () {
      expect(secretClipboardPlatform(isWeb: true), isA<PlainSecretClipboard>());
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ]) {
        expect(
          secretClipboardPlatform(isWeb: false, platform: platform),
          isA<MethodChannelSecretClipboard>(),
        );
      }
      expect(
        secretClipboardPlatform(
          isWeb: false,
          platform: TargetPlatform.windows,
          windowsApi: _Win32.new,
        ),
        isA<WindowsSecretClipboard>(),
      );
      // Off Windows, as in a test that only pretends to be Windows.
      expect(
        secretClipboardPlatform(
          isWeb: false,
          platform: TargetPlatform.windows,
          windowsApi: () => null,
        ),
        isA<PlainSecretClipboard>(),
      );
      expect(
        secretClipboardPlatform(isWeb: false, platform: TargetPlatform.linux),
        isA<PlainSecretClipboard>(),
      );
    });

    test('has no Win32 clipboard anywhere but Windows', () {
      expect(win32ClipboardApi(), Platform.isWindows ? isNotNull : isNull);
    });
  });
}
