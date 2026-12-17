import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/services/clipboard/secret_clipboard.dart';
import 'package:web_dex/shared/utils/utils.dart';

/// Copies a recovery phrase or private key through [SecretClipboard]; use
/// [copyToClipBoard] for anything else, such as an address. Returns whether
/// it was copied.
Future<bool> copySecretToClipBoard(
  BuildContext context,
  String secret, {
  SecretClipboard? clipboard,
}) => copyWithFeedback(context, () async {
  final clears = await (clipboard ?? SecretClipboard.standard).copy(secret);
  return clears ? LocaleKeys.copiedSecretClearsSoon.tr() : null;
});
