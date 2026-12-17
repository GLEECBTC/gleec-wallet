import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/services/device/device_controls.dart';
import 'package:web_dex/services/device/win32_window.dart';

import 'win32_window_api_stub.dart'
    if (dart.library.ffi) 'win32_window_api.dart';

/// The device controls for this platform: the runner's channel, except that
/// Windows protects from capture in Dart, as its runner has no handler.
DeviceControls platformDeviceControls({
  bool isWeb = kIsWeb,
  TargetPlatform? platform,
  Win32WindowApi? Function() windowApi = win32WindowApi,
}) {
  const channel = MethodChannelDeviceControls();
  if (isWeb || (platform ?? defaultTargetPlatform) != TargetPlatform.windows) {
    return channel;
  }
  return switch (windowApi()) {
    final api? => WindowsDeviceControls(channel, api),
    // Off Windows, as in a test that only pretends to be Windows.
    null => channel,
  };
}

/// Windows: keeps this app's window out of captures through Win32, and
/// leaves everything else to the channel.
final class WindowsDeviceControls implements DeviceControls {
  const WindowsDeviceControls(this._channel, this._windows);

  final DeviceControls _channel;
  final Win32WindowApi _windows;

  static final _log = Logger('WindowsDeviceControls');

  @override
  Future<void> protectFromCapture(bool on) async {
    try {
      _protect(on);
    } on Object catch (error) {
      _log.warning('Could not set capture protection: ${error.runtimeType}');
    }
  }

  void _protect(bool on) {
    final window = findRunnerWindow(_windows);
    if (window == null) {
      _log.warning('No app window to set capture protection on');
      return;
    }
    if (!on) {
      _setAffinity(window, DisplayAffinity.none);
      return;
    }
    if (_windows.setDisplayAffinity(
      window,
      DisplayAffinity.excludeFromCapture,
    )) {
      return;
    }
    _log.warning(
      'Windows refused to leave the window out of captures: '
      'error ${_windows.lastError()}',
    );
    // Captures then show the window black.
    _setAffinity(window, DisplayAffinity.monitor);
  }

  void _setAffinity(int window, DisplayAffinity affinity) {
    if (_windows.setDisplayAffinity(window, affinity)) return;
    _log.warning(
      'Windows refused display affinity ${affinity.name}: '
      'error ${_windows.lastError()}',
    );
  }

  @override
  Future<void> keepScreenOn(bool on) => _channel.keepScreenOn(on);

  @override
  Future<bool> openAppSettings() => _channel.openAppSettings();

  @override
  Stream<ScreenCaptureEvent> get screenCapture => _channel.screenCapture;
}
