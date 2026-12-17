import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/services/clipboard/secret_clipboard_platform.dart';
import 'package:web_dex/services/device/win32_window.dart';

import 'package:web_dex/services/device/win32_window_api_stub.dart'
    if (dart.library.ffi) 'package:web_dex/services/device/win32_window_api.dart';

import 'win32_clipboard_api_stub.dart'
    if (dart.library.ffi) 'win32_clipboard_api.dart';

/// Copies recovery phrases and private keys, and clears them again after
/// [clearAfter] unless something newer was copied. Copy every secret
/// through [standard], which lives as long as the app: a clear must outlast
/// the screen that copied, and a new copy replaces the one still pending.
class SecretClipboard {
  SecretClipboard({
    this._platform,
    this.clearAfter = const Duration(minutes: 1),
    this.retryAfter = const Duration(seconds: 5),
  });

  static final standard = SecretClipboard();

  /// When to clear a copied secret; Android waits until the app is back in
  /// front. `copiedSecretClearsSoon` asks the user to paste within a minute.
  final Duration clearAfter;

  /// When to check again after the platform could not check while the app
  /// was in front.
  final Duration retryAfter;

  final SecretClipboardPlatform? _platform;
  _PendingClear? _pending;

  static final _log = Logger('SecretClipboard');

  /// True when a clear is scheduled, false where the platform cannot tell
  /// later whether the clipboard still holds [secret]. Throws when the copy
  /// failed; a clear pending for an earlier copy then stays.
  Future<bool> copy(String secret) async {
    final platform = _platform ?? secretClipboardPlatform();
    final token = await platform.write(secret, expiresAfter: clearAfter);
    _drop();
    if (token == null) return false;
    final pending = _pending = _PendingClear(platform, token);
    pending.timer = Timer(clearAfter, () => unawaited(_clear(pending)));
    return true;
  }

  Future<void> _clear(_PendingClear pending) async {
    if (_pending != pending || pending.busy) return;
    pending
      ..busy = true
      ..timer?.cancel();
    SecretClipboardClear outcome;
    try {
      outcome = await pending.platform.clear(pending.token);
    } on Object catch (error) {
      _log.warning('Could not clear a copied secret: ${error.runtimeType}');
      outcome = SecretClipboardClear.left;
    } finally {
      pending.busy = false;
    }
    if (_pending != pending) return;
    if (outcome != SecretClipboardClear.deferred) {
      _drop();
      return;
    }
    pending.resume ??= AppLifecycleListener(
      onResume: () => unawaited(_clear(pending)),
    );
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      pending.timer = Timer(retryAfter, () => unawaited(_clear(pending)));
    }
  }

  void _drop() {
    _pending?.cancel();
    _pending = null;
  }

  /// Drops the pending clear. The clipboard keeps what it holds.
  void dispose() => _drop();
}

final class _PendingClear {
  _PendingClear(this.platform, this.token);

  final SecretClipboardPlatform platform;
  final Object token;
  Timer? timer;
  AppLifecycleListener? resume;
  bool busy = false;

  void cancel() {
    timer?.cancel();
    resume?.dispose();
  }
}

SecretClipboardPlatform secretClipboardPlatform({
  bool isWeb = kIsWeb,
  TargetPlatform? platform,
  WindowsClipboardApi? Function() windowsApi = win32ClipboardApi,
  Win32WindowApi? Function() windowApi = win32WindowApi,
}) {
  if (isWeb) return const PlainSecretClipboard();
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => const MethodChannelSecretClipboard(),
    TargetPlatform.windows => switch (windowsApi()) {
      final api? => WindowsSecretClipboard(api, windows: windowApi()),
      null => const PlainSecretClipboard(),
    },
    TargetPlatform.linux ||
    TargetPlatform.fuchsia => const PlainSecretClipboard(),
  };
}
