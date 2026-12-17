import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:web_dex/services/device/win32_window.dart';
import 'package:win32/win32.dart' as win32;

/// The Win32 window calls, or null anywhere but Windows: they resolve
/// user32.dll and kernel32.dll on first use.
Win32WindowApi? win32WindowApi() =>
    Platform.isWindows ? const _Win32WindowApi() : null;

final class _Win32WindowApi implements Win32WindowApi {
  const _Win32WindowApi();

  @override
  int findWindow(String className, {int after = 0}) => using(
    // The desktop as the parent keeps message-only windows out of the search,
    // which a null parent and a null [after] would include.
    (arena) => win32.FindWindowEx(
      win32.GetDesktopWindow(),
      after,
      className.toNativeUtf16(allocator: arena),
      nullptr,
    ),
  );

  @override
  int windowProcessId(int window) => using((arena) {
    final process = arena<Uint32>();
    final thread = win32.GetWindowThreadProcessId(window, process);
    return thread == 0 ? 0 : process.value;
  });

  @override
  int currentProcessId() => win32.GetCurrentProcessId();

  @override
  bool setDisplayAffinity(int window, DisplayAffinity affinity) =>
      win32.SetWindowDisplayAffinity(window, switch (affinity) {
        DisplayAffinity.none => win32.WDA_NONE,
        DisplayAffinity.monitor => win32.WDA_MONITOR,
        DisplayAffinity.excludeFromCapture => win32.WDA_EXCLUDEFROMCAPTURE,
      }) !=
      0;

  @override
  int lastError() => win32.GetLastError();
}
