import 'dart:async';

import 'package:flutter/widgets.dart';

/// The part of startup that failed. The startup failure screen words its
/// message and its advice by it.
enum StartupStage {
  /// Loading or starting the wallet engine, which everything else needs.
  walletEngine,

  /// Preparing the rest of the app around a running engine.
  app,
}

/// Startup stopped before the wallet could show its first screen.
final class StartupFailure implements Exception {
  const StartupFailure(this.stage, this.error);

  final StartupStage stage;

  /// What was thrown. It is reported as it is and never shown to the user.
  final Object error;

  @override
  String toString() => 'StartupFailure(${stage.name}): $error';
}

/// Runs [start] and attributes anything it throws to the wallet engine.
Future<T> startWalletEngine<T>(Future<T> Function() start) async {
  try {
    return await start();
  } on Object catch (error, stackTrace) {
    Error.throwWithStackTrace(
      StartupFailure(StartupStage.walletEngine, error),
      stackTrace,
    );
  }
}

/// Shows the app that [prepare] builds or, when [prepare] throws, the app that
/// [failureApp] builds for the failure, so a failed start never leaves the
/// launch screen up for good.
///
/// The failure still reaches [report] with the error and stack trace that
/// [prepare] threw. By default that is the current zone's uncaught error
/// handler, which is where a failed start went before this screen existed.
/// [failureApp] must not throw: nothing would replace the launch screen.
Future<void> runWalletOrStartupFailure({
  required Future<Widget> Function() prepare,
  required Future<Widget> Function(StartupFailure failure) failureApp,
  void Function(Widget app) show = runApp,
  void Function(Object error, StackTrace stackTrace)? report,
}) async {
  final Widget app;
  try {
    app = await prepare();
  } on Object catch (error, stackTrace) {
    final failure = error is StartupFailure
        ? error
        : StartupFailure(StartupStage.app, error);
    try {
      show(await failureApp(failure));
    } finally {
      (report ?? Zone.current.handleUncaughtError)(failure.error, stackTrace);
    }
    return;
  }
  show(app);
}
