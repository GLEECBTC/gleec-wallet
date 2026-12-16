import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/services/clipboard/secret_clipboard.dart';
import 'package:web_dex/services/clipboard/secret_clipboard_platform.dart';

class _DeviceClipboard implements SecretClipboardPlatform {
  String? text;
  int changes = 0;
  bool reachable = true;
  Object? failCopy;
  Object? failClear;
  final expiries = <Duration>[];
  final clears = <Object>[];

  void copyElsewhere(String value) {
    text = value;
    changes++;
  }

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    if (failCopy case final error?) throw error;
    expiries.add(expiresAfter);
    copyElsewhere(secret);
    return changes;
  }

  @override
  Future<SecretClipboardClear> clear(Object token) async {
    clears.add(token);
    if (failClear case final error?) throw error;
    if (!reachable) return SecretClipboardClear.deferred;
    if (token != changes) return SecretClipboardClear.left;
    text = null;
    changes++;
    return SecretClipboardClear.cleared;
  }
}

class _Untracked implements SecretClipboardPlatform {
  final copies = <String>[];
  final clears = <Object>[];

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    copies.add(secret);
    return null;
  }

  @override
  Future<SecretClipboardClear> clear(Object token) async {
    clears.add(token);
    return SecretClipboardClear.left;
  }
}

void _setLifecycle(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

void main() {
  group('SecretClipboard', () {
    late _DeviceClipboard device;
    late SecretClipboard clipboard;

    setUp(() {
      device = _DeviceClipboard();
      clipboard = SecretClipboard(platform: device);
    });

    testWidgets('clears the copy after a minute if nothing else was copied', (
      tester,
    ) async {
      expect(await clipboard.copy('phrase words'), isTrue);
      expect(device.text, 'phrase words');
      expect(device.expiries, [const Duration(minutes: 1)]);

      await tester.pump(const Duration(seconds: 59));
      expect(device.text, 'phrase words');
      expect(device.clears, isEmpty);

      await tester.pump(const Duration(seconds: 1));
      expect(device.clears, [1]);
      expect(device.text, isNull);
    });

    testWidgets('never clears something copied after the secret', (
      tester,
    ) async {
      await clipboard.copy('phrase words');
      await tester.pump(const Duration(seconds: 20));
      device.copyElsewhere('an address');

      await tester.pump(const Duration(seconds: 40));
      expect(device.clears, [1]);
      expect(device.text, 'an address');

      // Nothing is left pending for the old copy.
      await tester.pump(const Duration(minutes: 10));
      expect(device.clears, [1]);
      expect(device.text, 'an address');
    });

    testWidgets('a later secret copy restarts the minute', (tester) async {
      await clipboard.copy('phrase words');
      await tester.pump(const Duration(seconds: 30));
      await clipboard.copy('private key');

      await tester.pump(const Duration(seconds: 30));
      expect(device.clears, isEmpty);
      expect(device.text, 'private key');

      await tester.pump(const Duration(seconds: 30));
      expect(device.clears, [2]);
      expect(device.text, isNull);
    });

    testWidgets('a failed copy keeps the clear pending for the one before', (
      tester,
    ) async {
      await clipboard.copy('phrase words');
      device.failCopy = PlatformException(code: 'unavailable');

      await expectLater(
        clipboard.copy('private key'),
        throwsA(isA<PlatformException>()),
      );
      await tester.pump(const Duration(minutes: 1));
      expect(device.clears, [1]);
      expect(device.text, isNull);
    });

    testWidgets('waits until the app is in front when it cannot check', (
      tester,
    ) async {
      _setLifecycle(tester, AppLifecycleState.resumed);
      await clipboard.copy('phrase words');
      _setLifecycle(tester, AppLifecycleState.inactive);
      device.reachable = false;

      await tester.pump(const Duration(minutes: 1));
      expect(device.clears, [1]);
      expect(device.text, 'phrase words');

      await tester.pump(const Duration(minutes: 30));
      expect(device.clears, [1]);

      device.reachable = true;
      _setLifecycle(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(device.clears, [1, 1]);
      expect(device.text, isNull);
    });

    testWidgets('keeps what was copied while the app was away', (tester) async {
      _setLifecycle(tester, AppLifecycleState.resumed);
      await clipboard.copy('phrase words');
      _setLifecycle(tester, AppLifecycleState.inactive);
      device.reachable = false;
      await tester.pump(const Duration(minutes: 1));

      device.copyElsewhere('a note');
      device.reachable = true;
      _setLifecycle(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(device.clears, [1, 1]);
      expect(device.text, 'a note');

      // The copy is settled: leaving and coming back tries nothing more.
      _setLifecycle(tester, AppLifecycleState.inactive);
      _setLifecycle(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(device.clears, [1, 1]);
    });

    testWidgets('tries again shortly when the app is in front but busy', (
      tester,
    ) async {
      _setLifecycle(tester, AppLifecycleState.resumed);
      await clipboard.copy('phrase words');
      device.reachable = false;
      await tester.pump(const Duration(minutes: 1));
      expect(device.clears, [1]);

      device.reachable = true;
      await tester.pump(const Duration(seconds: 5));
      expect(device.clears, [1, 1]);
      expect(device.text, isNull);
    });

    testWidgets('gives up when the platform fails to clear', (tester) async {
      await clipboard.copy('phrase words');
      device.failClear = PlatformException(code: 'error');

      await tester.pump(const Duration(minutes: 1));
      expect(device.clears, [1]);
      device.failClear = null;
      await tester.pump(const Duration(minutes: 10));
      expect(device.clears, [1]);
    });

    testWidgets('dispose drops the pending clear', (tester) async {
      await clipboard.copy('phrase words');
      clipboard.dispose();

      await tester.pump(const Duration(minutes: 2));
      expect(device.clears, isEmpty);
      expect(device.text, 'phrase words');
    });

    testWidgets('picks the backend for the target platform at each copy', (
      tester,
    ) async {
      const controls = MethodChannel('gleec.wallet/device_controls');
      final messenger = tester.binding.defaultBinaryMessenger;
      final secretCalls = <String>[];
      final plainCopies = <Object?>[];
      messenger.setMockMethodCallHandler(controls, (call) async {
        secretCalls.add(call.method);
        return call.method == 'copySecret' ? 'copy-id' : 'cleared';
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') plainCopies.add(call.arguments);
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(controls, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      final standard = SecretClipboard();

      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        expect(await standard.copy('phrase words'), isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      expect(plainCopies, [
        {'text': 'phrase words'},
      ]);
      expect(secretCalls, isEmpty);

      // Tests run as Android unless they say otherwise.
      expect(await standard.copy('phrase words'), isTrue);
      expect(secretCalls, ['copySecret']);
      await tester.pump(const Duration(minutes: 1));
      expect(secretCalls, ['copySecret', 'clearSecret']);
      expect(plainCopies, hasLength(1));
    });

    testWidgets('schedules nothing where the platform cannot check later', (
      tester,
    ) async {
      final untracked = _Untracked();
      final plain = SecretClipboard(platform: untracked);

      expect(await plain.copy('phrase words'), isFalse);
      expect(untracked.copies, ['phrase words']);
      await tester.pump(const Duration(minutes: 2));
      expect(untracked.clears, isEmpty);
    });
  });
}
