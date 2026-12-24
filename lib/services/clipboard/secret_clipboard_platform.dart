import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:web_dex/services/device/win32_window.dart';

/// What happened when the wallet tried to clear a secret it had copied.
enum SecretClipboardClear {
  cleared,

  /// The clipboard was left as it is. It holds something newer, or the
  /// system removes the copy itself.
  left,

  /// The platform cannot check yet, for example because the app is not in
  /// front. Ask again when it is.
  deferred,
}

/// How a platform puts a secret on the clipboard, and takes it off again
/// without ever reading the clipboard's contents.
abstract interface class SecretClipboardPlatform {
  /// Puts [secret] on the clipboard, marked as sensitive, kept to this device
  /// and set to expire after [expiresAfter] as far as the backend can.
  /// Returns a token naming this copy for [clear], or null where the backend
  /// cannot tell later whether the clipboard still holds it. Throws when the
  /// copy failed.
  Future<Object?> write(String secret, {required Duration expiresAfter});

  /// Clears the clipboard only if it still holds the copy [token] names.
  Future<SecretClipboardClear> clear(Object token);
}

Future<void> _copyPlainText(String text) =>
    Clipboard.setData(ClipboardData(text: text));

/// Android, iOS and macOS, through the runner's device controls channel.
final class MethodChannelSecretClipboard implements SecretClipboardPlatform {
  const MethodChannelSecretClipboard({
    this._channel = const MethodChannel('gleec.wallet/device_controls'),
    this._plainCopy = _copyPlainText,
  });

  final MethodChannel _channel;
  final Future<void> Function(String text) _plainCopy;

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    try {
      return await _channel.invokeMethod<Object>('copySecret', {
        'text': secret,
        // sensitive: Android 13 and later, macOS. localOnly: iOS, macOS.
        // expiresAfterMs: iOS only; it applies even if the app is suspended.
        'sensitive': true,
        'localOnly': true,
        'expiresAfterMs': expiresAfter.inMilliseconds,
      });
    } on MissingPluginException {
      // The runner of an app that embeds the wallet may not handle copySecret.
      await _plainCopy(secret);
      return null;
    }
  }

  @override
  Future<SecretClipboardClear> clear(Object token) async {
    final outcome = await _channel.invokeMethod<String>('clearSecret', {
      'token': token,
    });
    return switch (outcome) {
      'cleared' => SecretClipboardClear.cleared,
      'deferred' => SecretClipboardClear.deferred,
      _ => SecretClipboardClear.left,
    };
  }
}

/// Web and Linux: a plain copy, never cleared. The web can't mark the copy,
/// or check it later without reading the clipboard; the Linux runner has no
/// copySecret.
final class PlainSecretClipboard implements SecretClipboardPlatform {
  const PlainSecretClipboard({this._plainCopy = _copyPlainText});

  final Future<void> Function(String text) _plainCopy;

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    await _plainCopy(secret);
    return null;
  }

  @override
  Future<SecretClipboardClear> clear(Object token) async =>
      SecretClipboardClear.left;
}

abstract interface class WindowsClipboardApi {
  /// Changes whenever the clipboard's contents change; zero when unreadable.
  int sequenceNumber();

  /// False while another app holds the clipboard open. What is set before
  /// [close] belongs to [owner]. Without one, emptying leaves the clipboard
  /// unowned and nothing can be set.
  bool open([int owner = 0]);

  bool empty();

  void close();

  /// The id of the clipboard format [name]; 0 when it couldn't be registered.
  int registerFormat(String name);

  /// False when Windows refused it.
  bool setText(String text);

  /// Sets [format] to the DWORD [value]; false when Windows refused it.
  bool setDword(int format, int value);
}

/// Windows: writes the copy itself, with the formats that keep it out of
/// clipboard history and cloud clipboard. Where it can't, it copies through
/// Flutter, which can't add them, so history and cloud clipboard, when
/// turned on, still keep that copy.
final class WindowsSecretClipboard implements SecretClipboardPlatform {
  const WindowsSecretClipboard(
    this._api, {
    this._windows,
    this._plainCopy = _copyPlainText,
    this.busyRetries = 4,
    this.busyDelay = const Duration(milliseconds: 50),
  });

  final WindowsClipboardApi _api;

  /// Finds the app's window, which must own the copy.
  final Win32WindowApi? _windows;
  final Future<void> Function(String text) _plainCopy;

  /// How many times to try again while another app holds the clipboard open.
  final int busyRetries;
  final Duration busyDelay;

  /// Formats Windows reads to keep a copy out of clipboard history and cloud
  /// clipboard, each set to a DWORD 0. The first works by being there.
  static const unrecordedFormats = [
    'ExcludeClipboardContentFromMonitorProcessing',
    'CanIncludeInClipboardHistory',
    'CanUploadToCloudClipboard',
  ];

  static final _log = Logger('WindowsSecretClipboard');

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    final failure = await _writeUnrecorded(secret);
    if (failure != null) {
      _log.warning(
        'Could not keep a secret out of clipboard history: $failure',
      );
      await _plainCopy(secret);
    }
    final sequence = _api.sequenceNumber();
    return sequence == 0 ? null : sequence;
  }

  /// Writes [secret] and the [unrecordedFormats] in one open, so nothing that
  /// watches the clipboard sees the text without them. Returns why it
  /// couldn't, or null once written.
  Future<String?> _writeUnrecorded(String secret) async {
    // After OpenClipboard(NULL), EmptyClipboard leaves no owner and
    // SetClipboardData fails.
    final owner = switch (_windows) {
      final windows? => findRunnerWindow(windows),
      null => null,
    };
    if (owner == null) return 'no app window';
    final formats = [
      for (final name in unrecordedFormats) _api.registerFormat(name),
    ];
    if (formats.contains(0)) return 'a format was not registered';
    for (var attempt = 0; !_api.open(owner); attempt++) {
      if (attempt >= busyRetries) return 'the clipboard stayed busy';
      await Future<void>.delayed(busyDelay);
    }
    try {
      if (!_api.empty()) return 'the clipboard was not emptied';
      // The formats go first, so a failure never leaves the text without them.
      for (final format in formats) {
        if (!_api.setDword(format, 0)) return 'a format was refused';
      }
      return _api.setText(secret) ? null : 'the text was refused';
    } finally {
      _api.close();
    }
  }

  @override
  Future<SecretClipboardClear> clear(Object token) async {
    for (var attempt = 0; !_api.open(); attempt++) {
      if (_api.sequenceNumber() != token) return SecretClipboardClear.left;
      if (attempt >= busyRetries) return SecretClipboardClear.deferred;
      await Future<void>.delayed(busyDelay);
    }
    try {
      // Nothing else can change the clipboard while it is open here.
      if (_api.sequenceNumber() != token) return SecretClipboardClear.left;
      return _api.empty()
          ? SecretClipboardClear.cleared
          : SecretClipboardClear.deferred;
    } finally {
      _api.close();
    }
  }
}
