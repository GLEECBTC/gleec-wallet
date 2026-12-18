import Flutter
import UIKit
import UniformTypeIdentifiers

/// Keeps the screen on while a move code is shown, opens the app's page in
/// Settings, for example after the camera was refused, reports screen
/// captures while a recovery phrase or private key is shown, and copies those
/// secrets to the pasteboard.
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
      case "copySecret":
        let args = call.arguments as? [String: Any]
        guard let text = args?["text"] as? String else {
          result(FlutterError(code: "invalid_arguments", message: "copySecret needs text", details: nil))
          return
        }
        result(SecretPasteboard.copy(
          text,
          localOnly: args?["localOnly"] as? Bool ?? false,
          expiresAfterMs: args?["expiresAfterMs"] as? Int))
      case "clearSecret":
        let token = (call.arguments as? [String: Any])?["token"] as? Int
        result(SecretPasteboard.clear(ifUnchangedSince: token))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    captureChannel = FlutterEventChannel(name: "gleec.wallet/screen_capture", binaryMessenger: messenger)
    captureChannel.setStreamHandler(captureEvents)
  }
}

/// Compares the change count and never reads the pasteboard, which would
/// show the paste notice.
private enum SecretPasteboard {
  static func copy(_ text: String, localOnly: Bool, expiresAfterMs: Int?) -> Int {
    var options: [UIPasteboard.OptionsKey: Any] = [:]
    if localOnly { options[.localOnly] = true }
    // The system removes the copy then, even if the app is suspended or has
    // quit. A newer copy is not affected.
    if let expiresAfterMs, expiresAfterMs > 0 {
      options[.expirationDate] = Date().addingTimeInterval(Double(expiresAfterMs) / 1000)
    }
    let pasteboard = UIPasteboard.general
    pasteboard.setItems([[UTType.utf8PlainText.identifier: text]], options: options)
    return pasteboard.changeCount
  }

  static func clear(ifUnchangedSince changeCount: Int?) -> String {
    // UIKit only brings the count up to date when the app is active again,
    // so in the background it could still match after another app copied.
    // The expiration date removes the copy there instead.
    guard let changeCount, UIApplication.shared.applicationState == .active else { return "left" }
    let pasteboard = UIPasteboard.general
    guard pasteboard.changeCount == changeCount else { return "left" }
    pasteboard.items = []
    return "cleared"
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
