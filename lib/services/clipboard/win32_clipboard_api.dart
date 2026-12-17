import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:web_dex/services/clipboard/secret_clipboard_platform.dart';
import 'package:win32/win32.dart' as win32;

/// The Win32 clipboard calls, or null anywhere but Windows: they resolve
/// user32.dll and kernel32.dll on first use.
WindowsClipboardApi? win32ClipboardApi() =>
    Platform.isWindows ? const _Win32ClipboardApi() : null;

final class _Win32ClipboardApi implements WindowsClipboardApi {
  const _Win32ClipboardApi();

  @override
  int sequenceNumber() => win32.GetClipboardSequenceNumber();

  @override
  bool open([int owner = win32.NULL]) => win32.OpenClipboard(owner) != 0;

  @override
  bool empty() => win32.EmptyClipboard() != 0;

  @override
  void close() => win32.CloseClipboard();

  @override
  int registerFormat(String name) => using(
    (arena) =>
        win32.RegisterClipboardFormat(name.toNativeUtf16(allocator: arena)),
  );

  @override
  bool setText(String text) {
    final units = text.codeUnits;
    return _setData(
      win32.CF_UNICODETEXT,
      (units.length + 1) * sizeOf<Uint16>(),
      (memory) => memory.cast<Uint16>().asTypedList(units.length + 1)
        ..setAll(0, units)
        ..[units.length] = 0,
    );
  }

  @override
  bool setDword(int format, int value) => _setData(
    format,
    sizeOf<Uint32>(),
    (memory) => memory.cast<Uint32>().value = value,
  );

  /// Puts [bytes] filled by [fill] on the clipboard as [format]. Once the
  /// clipboard accepts the memory it owns it, so it is freed here only when
  /// refused.
  bool _setData(int format, int bytes, void Function(Pointer memory) fill) {
    final handle = win32.GlobalAlloc(win32.GMEM_MOVEABLE, bytes);
    if (handle == nullptr) return false;
    final memory = win32.GlobalLock(handle);
    if (memory == nullptr) {
      win32.GlobalFree(handle);
      return false;
    }
    fill(memory);
    win32.GlobalUnlock(handle);
    if (win32.SetClipboardData(format, handle.address) != 0) return true;
    win32.GlobalFree(handle);
    return false;
  }
}
