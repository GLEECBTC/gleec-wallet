import 'package:web_dex/services/device/win32_window.dart';

/// Win32 as seen from process [process]: the runner-class [windows] in the
/// order Windows lists them, each with the process that created it.
class FakeWin32Windows implements Win32WindowApi {
  FakeWin32Windows({this.process = 42, Map<int, int>? windows})
    : windows = windows ?? {};

  final int process;
  final Map<int, int> windows;

  /// Affinities Windows refuses.
  final refused = <DisplayAffinity>{};

  /// Every affinity asked for, refused or not.
  final affinities = <(int window, DisplayAffinity affinity)>[];

  int searches = 0;

  @override
  int findWindow(String className, {int after = 0}) {
    searches++;
    if (className != runnerWindowClass) return 0;
    if (after != 0 && !windows.containsKey(after)) return 0;
    final handles = windows.keys.toList();
    // indexOf(0) is -1, so an [after] of 0 starts from the first.
    final next = handles.indexOf(after) + 1;
    return next < handles.length ? handles[next] : 0;
  }

  @override
  int windowProcessId(int window) => windows[window] ?? 0;

  @override
  int currentProcessId() => process;

  @override
  bool setDisplayAffinity(int window, DisplayAffinity affinity) {
    affinities.add((window, affinity));
    return !refused.contains(affinity);
  }

  @override
  int lastError() => 87;
}
