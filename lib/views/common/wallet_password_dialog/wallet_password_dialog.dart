import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/dispatchers/popup_dispatcher.dart';
import 'package:web_dex/model/wallet.dart';
import 'package:web_dex/views/common/wallet_password_dialog/password_dialog_content.dart';
import 'package:web_dex/shared/screenshot/screenshot_sensitivity.dart';

// Wide enough for the title on one line; the dialog still narrows to fit a
// small screen.
const double _authorizationDialogWidth = 320;

/// Shows the wallet password dialog and returns the password, or null if it
/// was cancelled or dismissed. It returns as soon as the dialog closes.
///
/// [onAuthorized] runs when the password is accepted, while the dialog is
/// still open, so a caller can tie what follows to that moment rather than
/// to the dialog closing.
Future<String?> walletPasswordDialog(
  BuildContext context, {
  Wallet? wallet,
  bool passwordOnly = false,
  VoidCallback? onAuthorized,
}) async {
  final currentWallet = context.read<AuthBloc>().state.currentUser?.wallet;
  wallet ??= currentWallet;
  late final PopupDispatcher popupManager;
  void close() => popupManager.close();
  String? password;

  popupManager = PopupDispatcher(
    context: context,
    width: _authorizationDialogWidth,
    popupContent: ScreenshotSensitive(
      child: PasswordDialogContent(
        wallet: wallet,
        passwordOnly: passwordOnly,
        onSuccess: (String pass) {
          onAuthorized?.call();
          password = pass;
          close();
        },
        onCancel: close,
      ),
    ),
  );

  // Completes when the dialog closes: by its buttons, the barrier or Back.
  await popupManager.show();
  return password;
}

/// Shows password dialog with loading state for custom operations.
///
/// This dialog stays open during the operation process and shows
/// a loading indicator. The [onPasswordValidated] callback is called with
/// the validated password and should return a Future that completes when
/// the operation is finished. Returns as soon as the dialog closes.
Future<bool> walletPasswordDialogWithLoading(
  BuildContext context, {
  required Future<bool> Function(String password) onPasswordValidated,
  Wallet? wallet,
  String? loadingTitle,
  String? loadingMessage,
  String? operationFailedMessage,
  String passwordFieldKey = 'confirmation-showing-operation',
}) async {
  final currentWallet = context.read<AuthBloc>().state.currentUser?.wallet;
  wallet ??= currentWallet;
  late final PopupDispatcher popupManager;
  void close() => popupManager.close();
  bool operationSuccessful = false;

  popupManager = PopupDispatcher(
    context: context,
    width: _authorizationDialogWidth,
    popupContent: ScreenshotSensitive(
      child: PasswordDialogContentWithLoading(
        wallet: wallet,
        onPasswordValidated: onPasswordValidated,
        onComplete: (bool success) {
          operationSuccessful = success;
          close();
        },
        onCancel: close,
        loadingTitle: loadingTitle,
        loadingMessage: loadingMessage,
        operationFailedMessage: operationFailedMessage,
        passwordFieldKey: passwordFieldKey,
      ),
    ),
  );

  await popupManager.show();
  return operationSuccessful;
}
