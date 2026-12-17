import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/services/device/device_controls.dart';
import 'package:web_dex/services/device/win32_window.dart';
import 'package:web_dex/services/device/win32_window_api.dart';
import 'package:web_dex/services/device/windows_device_controls.dart';

import 'fake_win32_window.dart';

const _channel = MethodChannel('gleec.wallet/device_controls');

/// The runner's channel, as far as the Windows controls hand calls to it.
class _Channel implements DeviceControls {
  final calls = <String>[];
  final events = StreamController<ScreenCaptureEvent>.broadcast();

  @override
  Future<void> keepScreenOn(bool on) async => calls.add('keepScreenOn $on');

  @override
  Future<bool> openAppSettings() async {
    calls.add('openAppSettings');
    return true;
  }

  @override
  Future<void> protectFromCapture(bool on) async =>
      calls.add('protectFromCapture $on');

  @override
  Stream<ScreenCaptureEvent> get screenCapture => events.stream;
}

/// Throws where Win32 can't be reached.
class _Unreachable extends FakeWin32Windows {
  _Unreachable() : super(windows: {7: 42});

  @override
  bool setDisplayAffinity(int window, DisplayAffinity affinity) =>
      throw ArgumentError('Failed to lookup symbol');
}

/// Lists a new window of another app on every search.
class _EndlessWindows extends FakeWin32Windows {
  @override
  int findWindow(String className, {int after = 0}) {
    searches++;
    return after + 1;
  }

  @override
  int windowProcessId(int window) => process + 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('findRunnerWindow', () {
    test('finds this process\'s window, not another Flutter app\'s', () {
      final windows = FakeWin32Windows(windows: {100: 7, 200: 42, 300: 42});

      expect(findRunnerWindow(windows), 200);
      expect(windows.searches, 2);
    });

    test('is null when only other apps have a runner window', () {
      final others = FakeWin32Windows(windows: {100: 7});
      final none = FakeWin32Windows();

      expect(findRunnerWindow(others), isNull);
      expect(others.searches, 2);
      expect(findRunnerWindow(none), isNull);
      expect(none.searches, 1);
    });

    test('stops a search that never ends', () {
      final windows = _EndlessWindows();

      expect(findRunnerWindow(windows), isNull);
      expect(windows.searches, lessThanOrEqualTo(256));
    });
  });

  group('WindowsDeviceControls', () {
    late FakeWin32Windows windows;
    late _Channel channel;
    late DeviceControls controls;
    late List<LogRecord> logs;
    late StreamSubscription<LogRecord> logging;

    setUp(() {
      windows = FakeWin32Windows(windows: {100: 7, 200: 42});
      channel = _Channel();
      controls = WindowsDeviceControls(channel, windows);
      logs = [];
      logging = Logger.root.onRecord
          .where((record) => record.loggerName == 'WindowsDeviceControls')
          .listen(logs.add);
    });
    tearDown(() async {
      await logging.cancel();
      await channel.events.close();
    });

    test('keeps this process\'s window out of captures', () async {
      await controls.protectFromCapture(true);

      expect(windows.affinities, [(200, DisplayAffinity.excludeFromCapture)]);
      expect(channel.calls, isEmpty);
      expect(logs, isEmpty);
    });

    test('lets captures show the window again', () async {
      await controls.protectFromCapture(true);
      await controls.protectFromCapture(false);

      expect(windows.affinities, [
        (200, DisplayAffinity.excludeFromCapture),
        (200, DisplayAffinity.none),
      ]);
      expect(channel.calls, isEmpty);
    });

    test(
      'shows the window black when Windows refuses to leave it out',
      () async {
        windows.refused.add(DisplayAffinity.excludeFromCapture);

        await controls.protectFromCapture(true);

        expect(windows.affinities, [
          (200, DisplayAffinity.excludeFromCapture),
          (200, DisplayAffinity.monitor),
        ]);
        expect(logs.single.message, contains('error 87'));
      },
    );

    test('logs when Windows refuses every affinity', () async {
      windows.refused.addAll(DisplayAffinity.values);

      await controls.protectFromCapture(true);
      await controls.protectFromCapture(false);

      expect(windows.affinities, hasLength(3));
      expect(logs, hasLength(3));
    });

    test('sets nothing, and does not throw, without a window', () async {
      windows.windows.remove(200);

      await controls.protectFromCapture(true);
      await controls.protectFromCapture(false);

      expect(windows.affinities, isEmpty);
      expect(channel.calls, isEmpty);
      expect(logs, hasLength(2));
    });

    test('never throws into the screen', () async {
      final unreachable = WindowsDeviceControls(channel, _Unreachable());

      await expectLater(unreachable.protectFromCapture(true), completes);
      expect(logs.single.message, contains('ArgumentError'));
    });

    test('leaves the other controls to the channel', () async {
      await controls.keepScreenOn(true);
      expect(await controls.openAppSettings(), isTrue);
      final events = <ScreenCaptureEvent>[];
      final subscription = controls.screenCapture.listen(events.add);
      channel.events.add(ScreenCaptureEvent.recording);
      await pumpEventQueue();
      await subscription.cancel();

      expect(channel.calls, ['keepScreenOn true', 'openAppSettings']);
      expect(events, [ScreenCaptureEvent.recording]);
      expect(windows.affinities, isEmpty);
    });
  });

  group('platformDeviceControls', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return null;
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    test('uses the runner\'s channel everywhere but Windows', () async {
      expect(
        platformDeviceControls(isWeb: true),
        isA<MethodChannelDeviceControls>(),
      );
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.fuchsia,
      ]) {
        final windows = FakeWin32Windows(windows: {200: 42});
        final controls = platformDeviceControls(
          isWeb: false,
          platform: platform,
          windowApi: () => windows,
        );
        expect(controls, isA<MethodChannelDeviceControls>());

        await controls.protectFromCapture(true);
        expect(windows.affinities, isEmpty);
      }
      expect(calls, hasLength(5));
      for (final call in calls) {
        expect(call.method, 'protectFromCapture');
        expect(call.arguments, {'on': true});
      }
    });

    test('protects from capture through Win32 on Windows', () async {
      final windows = FakeWin32Windows(windows: {200: 42});
      final controls = platformDeviceControls(
        isWeb: false,
        platform: TargetPlatform.windows,
        windowApi: () => windows,
      );
      expect(controls, isA<WindowsDeviceControls>());

      await controls.protectFromCapture(true);
      await controls.keepScreenOn(true);

      expect(windows.affinities, [(200, DisplayAffinity.excludeFromCapture)]);
      expect(calls.map((call) => call.method), ['keepScreenOn']);
    });

    test('uses the channel when Win32 is out of reach', () {
      // Off Windows, as in a test that only pretends to be Windows.
      expect(
        platformDeviceControls(
          isWeb: false,
          platform: TargetPlatform.windows,
          windowApi: () => null,
        ),
        isA<MethodChannelDeviceControls>(),
      );
    });

    test('has no Win32 window calls anywhere but Windows', () {
      expect(win32WindowApi(), Platform.isWindows ? isNotNull : isNull);
    });
  });
}
