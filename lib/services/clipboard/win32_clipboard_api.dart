import 'dart:io';

import 'package:web_dex/services/clipboard/secret_clipboard_platform.dart';
import 'package:win32/win32.dart' as win32;

/// The Win32 clipboard calls, or null anywhere but Windows: they resolve
/// user32.dll on first use.
WindowsClipboardApi? win32ClipboardApi() =>
    Platform.isWindows ? const _Win32ClipboardApi() : null;

final class _Win32ClipboardApi implements WindowsClipboardApi {
  const _Win32ClipboardApi();

  @override
  int sequenceNumber() => win32.GetClipboardSequenceNumber();

  @override
  bool open() => win32.OpenClipboard(win32.NULL) != 0;

  @override
  bool empty() => win32.EmptyClipboard() != 0;

  @override
  void close() => win32.CloseClipboard();
}
