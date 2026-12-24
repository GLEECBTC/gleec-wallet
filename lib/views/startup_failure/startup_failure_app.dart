import 'package:app_theme/app_theme.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:web_dex/app_config/app_config.dart';
import 'package:web_dex/services/initializer/startup_failure.dart';
import 'package:web_dex/services/platform_web_api/platform_web_api.dart';
import 'package:web_dex/views/startup_failure/startup_failure_page.dart';

/// The app when startup failed: [StartupFailurePage] on the app's theme.
///
/// It uses nothing that startup prepares (the wallet engine, settings or
/// repositories), only an [EasyLocalization] above it.
class StartupFailureApp extends StatefulWidget {
  const StartupFailureApp({required this.failure, this.onRetry, super.key});

  final StartupFailure failure;

  /// See [StartupFailurePage.onRetry].
  final VoidCallback? onRetry;

  @override
  State<StartupFailureApp> createState() => _StartupFailureAppState();
}

class _StartupFailureAppState extends State<StartupFailureApp> {
  @override
  void initState() {
    super.initState();
    // A browser keeps the page's own loader up until the app removes it, as
    // the wallet does once it is ready. Elsewhere this does nothing.
    PlatformWebApi().removeElement('loading');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (_) => appTitle,
      debugShowCheckedModeBanner: false,
      // Follows the system: the saved theme is part of the settings that
      // startup did not get to load.
      theme: theme.global.light,
      darkTheme: theme.global.dark,
      locale: context.locale,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      home: StartupFailurePage(
        failure: widget.failure,
        onRetry: widget.onRetry,
      ),
    );
  }
}
