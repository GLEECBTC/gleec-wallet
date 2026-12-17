import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var reducedMotionChannel: FlutterMethodChannel?
  private var reducedMotionObserver: NSObjectProtocol?
  private var deviceControlsChannel: FlutterMethodChannel?
  private var credentialVault: WalletCredentialVault?
  private var passkeyBridge: WalletPasskeyBridge?
  private var backupKeychainStore: WalletBackupKeychainStore?
  private var googleDriveAuth: GoogleDriveAuthBridge?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerReducedMotion(messenger: flutterViewController.engine.binaryMessenger)
    registerDeviceControls(messenger: flutterViewController.engine.binaryMessenger)
    credentialVault = WalletCredentialVault(messenger: flutterViewController.engine.binaryMessenger)
    passkeyBridge = WalletPasskeyBridge(messenger: flutterViewController.engine.binaryMessenger)
    backupKeychainStore = WalletBackupKeychainStore(messenger: flutterViewController.engine.binaryMessenger)
    googleDriveAuth = GoogleDriveAuthBridge(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }

  deinit {
    if let observer = reducedMotionObserver {
      NSWorkspace.shared.notificationCenter.removeObserver(observer)
    }
  }

  /// Reports System Settings > Accessibility > Display > Reduce motion, which
  /// the Flutter engine does not pass to the app on macOS.
  private func registerReducedMotion(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "gleec/reduced-motion", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      if call.method == "get" {
        result(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    reducedMotionObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
      object: nil,
      queue: .main
    ) { _ in
      channel.invokeMethod(
        "changed", arguments: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }
    reducedMotionChannel = channel
  }

  /// Asks macOS to leave this window out of captures while a recovery phrase
  /// or private key is shown. Best effort: on macOS 15 and later, capture
  /// that uses ScreenCaptureKit can still include the window. Also copies
  /// those secrets to the pasteboard.
  private func registerDeviceControls(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "gleec.wallet/device_controls", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      let args = call.arguments as? [String: Any]
      switch call.method {
      case "protectFromCapture":
        let on = args?["on"] as? Bool ?? false
        self?.sharingType = on ? .none : .readOnly
        result(nil)
      case "copySecret":
        guard let text = args?["text"] as? String else {
          result(FlutterError(code: "invalid_arguments", message: "copySecret needs text", details: nil))
          return
        }
        result(SecretPasteboard.copy(
          text,
          sensitive: args?["sensitive"] as? Bool ?? false,
          localOnly: args?["localOnly"] as? Bool ?? false))
      case "clearSecret":
        result(SecretPasteboard.clear(ifUnchangedSince: args?["token"] as? Int))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    deviceControlsChannel = channel
  }
}

private enum SecretPasteboard {
  // nspasteboard.org markers: clipboard managers that follow them neither
  // show nor keep data marked concealed or transient.
  private static let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
  private static let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

  static func copy(_ text: String, sensitive: Bool, localOnly: Bool) -> Int {
    let pasteboard = NSPasteboard.general
    pasteboard.prepareForNewContents(with: localOnly ? .currentHostOnly : [])
    pasteboard.setString(text, forType: .string)
    if sensitive {
      pasteboard.setData(Data(), forType: concealed)
      pasteboard.setData(Data(), forType: transient)
    }
    return pasteboard.changeCount
  }

  static func clear(ifUnchangedSince changeCount: Int?) -> String {
    let pasteboard = NSPasteboard.general
    guard let changeCount, pasteboard.changeCount == changeCount else { return "left" }
    pasteboard.clearContents()
    return "cleared"
  }
}
