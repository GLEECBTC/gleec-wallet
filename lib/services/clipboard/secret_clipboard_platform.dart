import 'package:flutter/services.dart';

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

  /// False while another app holds the clipboard open.
  bool open();

  bool empty();

  void close();
}

/// Windows: copies through Flutter, which can't mark the copy, so clipboard
/// history and cloud clipboard, when turned on, still keep it.
final class WindowsSecretClipboard implements SecretClipboardPlatform {
  const WindowsSecretClipboard(
    this._api, {
    this._plainCopy = _copyPlainText,
    this.busyRetries = 4,
    this.busyDelay = const Duration(milliseconds: 50),
  });

  final WindowsClipboardApi _api;
  final Future<void> Function(String text) _plainCopy;

  /// How many times to try again while another app holds the clipboard open.
  final int busyRetries;
  final Duration busyDelay;

  @override
  Future<Object?> write(String secret, {required Duration expiresAfter}) async {
    await _plainCopy(secret);
    final sequence = _api.sequenceNumber();
    return sequence == 0 ? null : sequence;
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
