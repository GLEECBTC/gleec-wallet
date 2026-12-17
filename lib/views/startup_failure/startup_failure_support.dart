import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:web_dex/app_config/app_config.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';

/// Reaches support from the startup failure screen: an email to the app's
/// support address that says what failed and on which build.
class StartupSupport {
  const StartupSupport({
    this.launch = _launchEmail,
    this.installedBuild = _readInstalledBuild,
  });

  /// Opens [Uri] in the email app; false when nothing opened.
  final Future<bool> Function(Uri uri) launch;

  /// The app version and build, or null when they cannot be read.
  final Future<String?> Function() installedBuild;

  /// The address the app's support link writes to.
  String get address => discordSupportChannelUrl.path;

  /// Drafts the email, with [message] as the problem. Says where to write
  /// instead when no email app opens.
  Future<void> contact(BuildContext context, {required String message}) async {
    final build = await installedBuild();
    final body = [
      message,
      if (build != null)
        LocaleKeys.startupFailureSupportVersion.tr(
          namedArgs: {'version': build, 'platform': _platformName},
        ),
    ].join('\n\n');
    final email = Uri(
      scheme: 'mailto',
      path: address,
      query:
          'subject=${Uri.encodeComponent(LocaleKeys.startupFailureTitle.tr())}'
          '&body=${Uri.encodeComponent(body)}',
    );
    var opened = false;
    try {
      opened = await launch(email);
    } on Object {
      opened = false;
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          LocaleKeys.startupFailureSupportUnavailable.tr(args: [address]),
        ),
      ),
    );
  }
}

String get _platformName => kIsWeb ? 'web' : defaultTargetPlatform.name;

// No `canLaunchUrl` first: Android 11+ answers false for mailto: unless the
// manifest declares it, while the launch itself works.
Future<bool> _launchEmail(Uri uri) => launchUrl(uri);

Future<String?> _readInstalledBuild() async {
  try {
    final info = await PackageInfo.fromPlatform().timeout(
      const Duration(seconds: 2),
    );
    const commit = String.fromEnvironment('COMMIT_HASH');
    final version = info.buildNumber.isEmpty
        ? info.version
        : '${info.version}+${info.buildNumber}';
    return commit.isEmpty ? version : '$version ($commit)';
  } on Object {
    return null;
  }
}
