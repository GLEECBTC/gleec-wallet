import Flutter
import UIKit

/// Keeps the screen on while a move code is shown, opens the app's page in
/// Settings, for example after the camera was refused, and reports screen
/// captures while a recovery phrase or private key is shown.
final class DeviceControlsBridge {
  private let channel: FlutterMethodChannel
  private let captureChannel: FlutterEventChannel
  private let captureEvents = ScreenCaptureEvents()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "gleec.wallet/device_controls", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "keepScreenOn":
        let on = (call.arguments as? [String: Any])?["on"] as? Bool ?? false
        DispatchQueue.main.async {
          UIApplication.shared.isIdleTimerDisabled = on
          result(nil)
        }
      case "openSettings":
        DispatchQueue.main.async {
          guard let url = URL(string: UIApplication.openSettingsURLString) else {
            result(false)
            return
          }
          UIApplication.shared.open(url) { opened in result(opened) }
        }
      case "protectFromCapture":
        // iOS has no public API that keeps an app out of a screenshot. The
        // app hides secrets from recordings instead, and warns after a
        // screenshot, using the events below.
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    captureChannel = FlutterEventChannel(name: "gleec.wallet/screen_capture", binaryMessenger: messenger)
    captureChannel.setStreamHandler(captureEvents)
  }
}

/// Sends "recording" or "stopped" when a screen starts or stops being
/// recorded, mirrored or shared, the current state first, and "screenshot"
/// after the user takes a screenshot.
final class ScreenCaptureEvents: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var observers: [NSObjectProtocol] = []

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    let center = NotificationCenter.default
    observers = [
      center.addObserver(
        forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
      ) { [weak self] _ in self?.sendCaptureState() },
      center.addObserver(
        forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main
      ) { [weak self] _ in self?.sink?("screenshot") },
    ]
    sendCaptureState()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
    observers = []
    sink = nil
    return nil
  }

  private func sendCaptureState() {
    let captured = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.screen }
      .contains { $0.isCaptured }
    sink?(captured ? "recording" : "stopped")
  }
}
