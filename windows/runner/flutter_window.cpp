#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>
#include <utility>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Whether Settings > Accessibility > Visual effects > Animation effects is off.
bool ReadReducedMotion() {
  BOOL animations = TRUE;
  if (!SystemParametersInfo(SPI_GETCLIENTAREAANIMATION, 0, &animations, 0)) {
    return false;
  }
  return animations == FALSE;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {
  Destroy();
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    flutter_controller_.reset();
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  credential_vault_ = std::make_unique<CredentialVaultChannel>(
      GetHandle(), flutter_controller_->engine()->messenger());
  passkey_ = std::make_unique<PasskeyChannel>(
      GetHandle(), flutter_controller_->engine()->messenger());
  reduced_motion_ = ReadReducedMotion();
  reduced_motion_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "gleec/reduced-motion",
          &flutter::StandardMethodCodec::GetInstance());
  reduced_motion_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "get") {
          result->Success(flutter::EncodableValue(reduced_motion_));
        } else {
          result->NotImplemented();
        }
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  // Stop forwarding window messages as soon as shutdown begins. Destroying a
  // channel or the controller can synchronously dispatch more Win32 messages.
  auto controller = std::move(flutter_controller_);
  // The channels send through the engine's messenger, so they go first.
  passkey_.reset();
  credential_vault_.reset();
  if (reduced_motion_channel_) {
    reduced_motion_channel_->SetMethodCallHandler(nullptr);
    reduced_motion_channel_.reset();
  }
  controller.reset();

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // A session lock reaches both: the passkey channel cancels and passes it on.
  if (passkey_ && passkey_->HandleMessage(message, wparam)) {
    return 0;
  }
  if (credential_vault_ && credential_vault_->HandleMessage(message, wparam)) {
    return 0;
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
    case WM_SETTINGCHANGE: {
      const bool reduced = ReadReducedMotion();
      if (reduced != reduced_motion_) {
        reduced_motion_ = reduced;
        if (reduced_motion_channel_) {
          reduced_motion_channel_->InvokeMethod(
              "changed", std::make_unique<flutter::EncodableValue>(reduced));
        }
      }
      break;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
