/// The class of the runner's top-level window
/// (`windows/runner/win32_window.cpp`). Every app built on Flutter's Windows
/// runner uses it, so the class alone doesn't identify this app's window.
const runnerWindowClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

/// What captures of the screen show of a window.
enum DisplayAffinity {
  /// The window as it is: `WDA_NONE`.
  none,

  /// The window black: `WDA_MONITOR`.
  monitor,

  /// Nothing of the window: `WDA_EXCLUDEFROMCAPTURE`. Windows 10 before
  /// version 2004 treats it as [monitor].
  excludeFromCapture,
}

/// The Win32 calls that find this app's window and set what captures show.
abstract interface class Win32WindowApi {
  /// The next top-level window of [className] after [after], or 0 when there
  /// is none. An [after] of 0 starts from the first.
  int findWindow(String className, {int after = 0});

  /// The id of the process that created [window]; 0 when it is gone.
  int windowProcessId(int window);

  int currentProcessId();

  /// False when Windows refused it.
  bool setDisplayAffinity(int window, DisplayAffinity affinity);

  /// The error code of the call that just failed.
  int lastError();
}

/// More windows of [runnerWindowClass] than anyone runs. It ends the search
/// should the windows keep changing order while it runs.
const _maxRunnerWindows = 256;

/// This process's runner window, or null when it can't be found.
int? findRunnerWindow(Win32WindowApi api) {
  final process = api.currentProcessId();
  var window = 0;
  for (var seen = 0; seen < _maxRunnerWindows; seen++) {
    window = api.findWindow(runnerWindowClass, after: window);
    if (window == 0) return null;
    if (api.windowProcessId(window) == process) return window;
  }
  return null;
}
