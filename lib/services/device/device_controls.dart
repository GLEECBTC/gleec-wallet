import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the system reports about captures of the screen.
enum ScreenCaptureEvent {
  /// The screen is being recorded, mirrored or shared.
  recording,

  /// Recording, mirroring and sharing have stopped.
  stopped,

  /// The user took a screenshot. It is already saved.
  screenshot,
}

/// Small device controls the move and secret screens need. All are best
/// effort: a platform without them simply does nothing.
abstract interface class DeviceControls {
  /// Keeps the screen from locking while a code waits to be scanned or
  /// compared. Always release it when the code goes.
  Future<void> keepScreenOn(bool on);

  /// Opens this app's page in the system Settings, for example to allow the
  /// camera after it was refused. False when it could not be opened.
  Future<bool> openAppSettings();

  /// Keeps the app out of screenshots, screen recordings and the app
  /// switcher while [on]. Android enforces it. macOS asks the window server
  /// and can still be captured on macOS 15 and later. Windows leaves the
  /// window out of captures; before Windows 10 version 2004 they show it
  /// black. iOS has no public API for it: see [screenCapture]. Linux can't:
  /// neither X11 nor Wayland lets an app keep its window out of a capture.
  Future<void> protectFromCapture(bool on);

  /// Recording state, current value first, and screenshots, where the
  /// platform reports them: iOS only. Elsewhere it never emits.
  Stream<ScreenCaptureEvent> get screenCapture;
}

final class MethodChannelDeviceControls implements DeviceControls {
  const MethodChannelDeviceControls({
    MethodChannel channel = const MethodChannel('gleec.wallet/device_controls'),
    EventChannel captureChannel = const EventChannel(
      'gleec.wallet/screen_capture',
    ),
  }) : _channel = channel,
       _captureChannel = captureChannel;

  final MethodChannel _channel;
  final EventChannel _captureChannel;

  @override
  Future<void> keepScreenOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', {'on': on});
    } on Object {
      // The screen may still lock; the code then clears as on a timeout.
    }
  }

  @override
  Future<void> protectFromCapture(bool on) async {
    try {
      await _channel.invokeMethod<void>('protectFromCapture', {'on': on});
    } on Object {
      // Not available here: see [DeviceControls.protectFromCapture].
    }
  }

  @override
  Stream<ScreenCaptureEvent> get screenCapture {
    // Only the iOS runner answers; listening elsewhere reports an error.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return const Stream.empty();
    }
    return _captureChannel
        .receiveBroadcastStream()
        .map(
          (event) => switch (event) {
            'recording' => ScreenCaptureEvent.recording,
            'screenshot' => ScreenCaptureEvent.screenshot,
            _ => ScreenCaptureEvent.stopped,
          },
        )
        .handleError((Object _) {});
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on Object {
      return false;
    }
  }
}
