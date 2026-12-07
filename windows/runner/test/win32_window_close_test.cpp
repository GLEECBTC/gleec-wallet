#include "../win32_window.h"

#include <flutter_windows.h>

#include <cstdio>
#include <optional>

// DPI is the only Flutter API used by Win32Window. The test drives real Win32
// windows and messages with a fixed DPI and does not start a Flutter engine.
UINT FlutterDesktopGetDpiForMonitor(HMONITOR) {
  return USER_DEFAULT_SCREEN_DPI;
}

namespace {

class TestWindow : public Win32Window {
 public:
  ~TestWindow() override { Destroy(); }

  bool fail_create = false;
  HWND parent = nullptr;
  HWND child = nullptr;
  int destroy_calls = 0;
  bool windows_alive_at_teardown = false;

 protected:
  bool OnCreate() override {
    parent = GetHandle();
    child = CreateWindowExW(0, L"STATIC", L"", WS_CHILD, 0, 0, 1, 1, parent,
                            nullptr, GetModuleHandle(nullptr), nullptr);
    if (!child) return false;
    SetChildContent(child);
    return !fail_create;
  }

  void OnDestroy() override {
    ++destroy_calls;
    windows_alive_at_teardown = IsWindow(parent) && IsWindow(child);
  }
};

std::optional<WPARAM> TakeQuitMessage() {
  MSG message{};
  // PostQuitMessage produces WM_QUIT after pending window messages are read.
  while (PeekMessage(&message, nullptr, 0, 0, PM_REMOVE)) {
    if (message.message == WM_QUIT) {
      return message.wParam;
    }
    TranslateMessage(&message);
    DispatchMessage(&message);
  }
  return std::nullopt;
}

bool CloseLeavesWindowsAliveUntilRunnerTeardown() {
  TestWindow window;
  if (!window.Create(L"Runner close test", {0, 0}, {100, 100})) return false;
  window.SetQuitOnClose(true);

  SendMessage(window.parent, WM_CLOSE, 0, 0);
  if (TakeQuitMessage() != WPARAM{0} || window.destroy_calls != 0 ||
      !IsWindow(window.parent) || !IsWindow(window.child)) {
    return false;
  }

  window.Destroy();
  window.Destroy();
  return window.destroy_calls == 1 && window.windows_alive_at_teardown &&
         !IsWindow(window.parent) && !IsWindow(window.child) &&
         !TakeQuitMessage();
}

bool ExternalDestroyTearsDownOnce() {
  TestWindow window;
  if (!window.Create(L"Runner destroy test", {0, 0}, {100, 100})) return false;
  window.SetQuitOnClose(true);

  if (!DestroyWindow(window.parent) || TakeQuitMessage() != WPARAM{0}) {
    return false;
  }
  window.Destroy();
  return window.destroy_calls == 1 && window.windows_alive_at_teardown &&
         !IsWindow(window.parent) && !IsWindow(window.child);
}

bool FailedCreateTearsDownPartialWindow() {
  TestWindow window;
  window.fail_create = true;
  return !window.Create(L"Runner create test", {0, 0}, {100, 100}) &&
         window.destroy_calls == 1 && window.windows_alive_at_teardown &&
         !IsWindow(window.parent) && !IsWindow(window.child) &&
         window.GetHandle() == nullptr && !TakeQuitMessage();
}

}  // namespace

int main() {
  if (!CloseLeavesWindowsAliveUntilRunnerTeardown()) {
    std::fputs("WM_CLOSE did not leave windows alive until runner teardown.\n",
               stderr);
    return 1;
  }
  if (!ExternalDestroyTearsDownOnce()) {
    std::fputs("External DestroyWindow did not tear down exactly once.\n", stderr);
    return 1;
  }
  if (!FailedCreateTearsDownPartialWindow()) {
    std::fputs("Failed setup did not clean up the partial window.\n", stderr);
    return 1;
  }
  std::puts("Windows runner close, direct destroy, and failed setup passed.");
  return 0;
}
