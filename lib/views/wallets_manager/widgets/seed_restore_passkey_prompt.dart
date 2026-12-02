import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komodo_defi_types/komodo_defi_types.dart';
import 'package:komodo_ui_kit/komodo_ui_kit.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/services/wallet_access/wallet_access_service.dart';
import 'package:web_dex/shared/widgets/app_dialog.dart';
import 'package:web_dex/views/common/wallet_access/wallet_access_feedback.dart';
import 'package:web_dex/views/common/wallet_password_dialog/wallet_password_dialog.dart';

/// The import form can unmount on login, so its final step uses the root dialog.
Future<void> offerSeedRestorePasskeySetup(
  NavigatorState navigator, {
  required WalletAccessService access,
  required WalletId walletId,
  required String entryId,
}) async {
  if (!kIsWeb) return;
  bool isCurrentWallet(BuildContext context) {
    final user = context.read<AuthBloc>().state.currentUser;
    return user != null &&
        user.walletId == walletId &&
        WalletAccessService.entryId(user) == entryId;
  }

  try {
    final capabilities = await access.capabilities();
    if (!capabilities.available || !capabilities.passkeyCandidate) return;
    final status = await access.status(walletId: walletId);
    if (status.entryId != entryId || status.hasManagedCredential) return;
  } catch (_) {
    // The wallet is already restored. Settings can offer setup later.
    return;
  }
  await WidgetsBinding.instance.endOfFrame;
  final unlock = access.unlockCoordinator.state;
  if (!navigator.mounted ||
      !isCurrentWallet(navigator.context) ||
      unlock.walletEntryId != entryId ||
      !unlock.isForeground ||
      unlock.coversContent) {
    return;
  }

  await AppDialog.show<void>(
    context: navigator.context,
    width: 380,
    barrierDismissible: false,
    useRootNavigator: true,
    child: Builder(
      builder: (context) {
        final route = ModalRoute.of(context);
        return SeedRestorePasskeyPrompt(
          onEnroll: () async {
            if (!isCurrentWallet(context)) return false;
            final password = await walletPasswordDialog(
              context,
              passwordOnly: true,
            );
            if (password == null ||
                !context.mounted ||
                !isCurrentWallet(context)) {
              return false;
            }
            await access.enrollPasskey(walletId: walletId, password: password);
            return true;
          },
          onClose: () {
            if (route == null || !route.isActive) return;
            if (route.isCurrent) {
              navigator.pop();
            } else {
              navigator.removeRoute(route);
            }
          },
        );
      },
    ),
  );
}

class SeedRestorePasskeyPrompt extends StatefulWidget {
  const SeedRestorePasskeyPrompt({
    required this.onEnroll,
    required this.onClose,
    super.key,
  });

  final Future<bool> Function() onEnroll;
  final VoidCallback onClose;

  @override
  State<SeedRestorePasskeyPrompt> createState() =>
      _SeedRestorePasskeyPromptState();
}

class _SeedRestorePasskeyPromptState extends State<SeedRestorePasskeyPrompt> {
  bool _busy = false;
  String? _error;

  Future<void> _enroll() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final enrolled = await widget.onEnroll();
      if (mounted && enrolled) widget.onClose();
    } catch (error) {
      if (!mounted) return;
      final canceled =
          error is WalletAccessException &&
          error.failure == WalletAccessFailure.canceled;
      setState(
        () => _error = canceled
            ? LocaleKeys.authSeedRestorePasskeyCanceled.tr()
            : LocaleKeys.authSeedRestorePasskeyFailed.tr(),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                LocaleKeys.authSeedRestoreComplete.tr(),
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              LocaleKeys.authSeedRestorePasskeyDescription.tr(),
              textAlign: TextAlign.center,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              WalletAccessNotice(text: error, tone: WalletAccessTone.error),
            ],
            const SizedBox(height: 20),
            UiPrimaryButton(
              key: const Key('seed-restore-enroll-passkey'),
              height: 48,
              expandForText: true,
              text: _busy
                  ? LocaleKeys.pleaseWait.tr()
                  : _error != null
                  ? LocaleKeys.tryAgain.tr()
                  : LocaleKeys.authEnablePasskeyUnlock.tr(),
              onPressed: _busy ? null : _enroll,
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('seed-restore-skip-passkey'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurface,
                minimumSize: const Size(0, 48),
              ),
              onPressed: _busy ? null : widget.onClose,
              child: Text(LocaleKeys.authSeedRestoreSkipPasskey.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

@Preview(name: 'Seed restore passkey setup', group: 'Wallet onboarding')
Widget seedRestorePasskeyPreview() => Material(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: SeedRestorePasskeyPrompt(
      onEnroll: () async => false,
      onClose: () {},
    ),
  ),
);
