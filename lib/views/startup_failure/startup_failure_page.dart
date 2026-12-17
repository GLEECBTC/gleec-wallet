import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/services/initializer/startup_failure.dart';
import 'package:web_dex/shared/widgets/notice_banner.dart';
import 'package:web_dex/views/startup_failure/startup_failure_support.dart';

/// Says that the wallet could not start, what the user can do about it and
/// how to reach support.
class StartupFailurePage extends StatelessWidget {
  const StartupFailurePage({
    required this.failure,
    this.onRetry,
    this.isWeb = kIsWeb,
    this.support = const StartupSupport(),
    super.key,
  });

  final StartupFailure failure;

  /// Starts the app over. Only the web can, by reloading the page: both the
  /// wallet engine and the SDK keep a failed start, and a failed SDK cannot
  /// be disposed, so an installed app is reopened instead. Without it the
  /// page says so.
  final VoidCallback? onRetry;

  /// Whether the app runs in a browser, where wallets live in site data.
  final bool isWeb;

  final StartupSupport support;

  @override
  Widget build(BuildContext context) {
    final copy = _StartupFailureCopy(
      failure.stage,
      isWeb: isWeb,
      canRetry: onRetry != null,
    );
    return AppPaletteScope(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FailureIcon(),
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      child: Text(
                        LocaleKeys.startupFailureTitle.tr(),
                        style: AppText.title(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(copy.message, style: AppText.body(context)),
                    const SizedBox(height: 8),
                    Text(copy.nextStep, style: AppText.body(context)),
                    const SizedBox(height: 20),
                    NoticeBanner(
                      icon: Icons.warning_amber_rounded,
                      child: Text(copy.keepWallets),
                    ),
                    const SizedBox(height: 24),
                    _StartupFailureActions(
                      onRetry: onRetry,
                      onContactSupport: () =>
                          support.contact(context, message: copy.message),
                      supportAddress: support.address,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The words for a failure at [stage]. The engine message names where the
/// engine runs, and the advice follows what the user can do here.
final class _StartupFailureCopy {
  _StartupFailureCopy(
    StartupStage stage, {
    required bool isWeb,
    required bool canRetry,
  }) : message = switch (stage) {
         StartupStage.walletEngine when isWeb =>
           LocaleKeys.startupFailureEngineMessageWeb.tr(),
         StartupStage.walletEngine =>
           LocaleKeys.startupFailureEngineMessage.tr(),
         StartupStage.app => LocaleKeys.startupFailureAppMessage.tr(),
       },
       nextStep = switch (stage) {
         _ when canRetry => LocaleKeys.startupFailureRetryNextStep.tr(),
         StartupStage.walletEngine =>
           LocaleKeys.startupFailureEngineNextStep.tr(),
         StartupStage.app => LocaleKeys.startupFailureAppNextStep.tr(),
       },
       keepWallets = isWeb
           ? LocaleKeys.startupFailureKeepWalletsWeb.tr()
           : LocaleKeys.startupFailureKeepWallets.tr();

  final String message;
  final String nextStep;

  /// Warns against the fix that deletes wallets: uninstalling the app, or
  /// clearing the site's data in a browser.
  final String keepWallets;
}

class _FailureIcon extends StatelessWidget {
  const _FailureIcon();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.dangerBg,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Icon(
              Icons.error_outline_rounded,
              size: 32,
              color: palette.danger,
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupFailureActions extends StatelessWidget {
  const _StartupFailureActions({
    required this.onRetry,
    required this.onContactSupport,
    required this.supportAddress,
  });

  final VoidCallback? onRetry;
  final VoidCallback onContactSupport;
  final String supportAddress;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    final contactLabel = LocaleKeys.startupFailureContactSupport.tr();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (retry != null) ...[
          UiPrimaryButton(
            text: LocaleKeys.tryAgain.tr(),
            onPressed: retry,
            expandForText: true,
          ),
          const SizedBox(height: 12),
          UiSecondaryButton(text: contactLabel, onPressed: onContactSupport),
        ] else
          UiPrimaryButton(
            text: contactLabel,
            onPressed: onContactSupport,
            expandForText: true,
          ),
        const SizedBox(height: 12),
        // The address stays readable for when no email app opens.
        SelectableText(
          LocaleKeys.startupFailureSupportAddress.tr(args: [supportAddress]),
          textAlign: TextAlign.center,
          style: AppText.small(context),
        ),
      ],
    );
  }
}
