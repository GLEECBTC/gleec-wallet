/// A Linux implementation of `flutter_inappwebview` that registers nothing.
///
/// From 6.2, `flutter_inappwebview` endorses a Linux implementation that needs
/// WPE WebKit to build and to run. The wallet opens web pages in the system
/// browser on Linux, so it depends on this package instead. Flutter then
/// selects it for Linux, builds no native web view code there, and leaves
/// `InAppWebViewPlatform.instance` unset, as before the plugin supported Linux.
library;

/// The Linux plugin class named in this package's pubspec.
abstract final class FlutterInAppWebViewLinuxStub {
  /// Called by Flutter's generated plugin registrant on Linux. Registers
  /// nothing.
  static void registerWith() {}
}
