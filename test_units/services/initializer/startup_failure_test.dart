// The analyzer does not treat test_units as tests, so
// SharedPreferences.setMockInitialValues reads as a violation here.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_framework/komodo_defi_framework.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/mm2/mm2.dart';
import 'package:web_dex/services/initializer/startup_failure.dart';
import 'package:web_dex/views/startup_failure/startup_failure_app.dart';

final Map<String, dynamic> _english = jsonDecode(
  File('assets/translations/en.json').readAsStringSync(),
) as Map<String, dynamic>;

/// The English text for [key], so a key missing from en.json fails here
/// rather than showing the user its name.
String _en(String key) => _english[key]! as String;

class _EnglishAssetLoader extends AssetLoader {
  const _EnglishAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      _english;
}

Widget _inEnglish(Widget app) => EasyLocalization(
  supportedLocales: const [Locale('en')],
  fallbackLocale: const Locale('en'),
  startLocale: const Locale('en'),
  saveLocale: false,
  path: 'assets/translations',
  assetLoader: const _EnglishAssetLoader(),
  child: app,
);

/// Starts like the real SDK: its bootstrap creates the framework, which loads
/// the bundled engine. The test runner bundles no engine, so the load fails
/// as it did in an iOS archive that had lost the engine's exports.
class _BundledEngineSdk extends Fake implements KomodoDefiSdk {
  int initializeCalls = 0;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    KomodoDefiFramework.create(
      hostConfig: LocalConfig(https: false, rpcPassword: 'unused'),
    );
  }
}

/// Runs startup with [prepare] and returns what it showed and reported.
Future<({Widget? shown, List<Object> reported, List<StartupFailure> failures})>
_start(Future<Widget> Function() prepare) async {
  Widget? shown;
  final reported = <Object>[];
  final failures = <StartupFailure>[];
  await runWalletOrStartupFailure(
    prepare: prepare,
    failureApp: (failure) async {
      failures.add(failure);
      return _inEnglish(StartupFailureApp(failure: failure));
    },
    show: (app) => shown = app,
    report: (error, _) => reported.add(error),
  );
  return (shown: shown, reported: reported, failures: failures);
}

Future<void> _show(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  group('startup failure', () {
    testWidgets('a wallet engine that cannot load shows the failure screen', (
      tester,
    ) async {
      final sdk = _BundledEngineSdk();
      final engine = MM2(sdk: sdk);
      var walletBuilt = false;

      final started = (await tester.runAsync(
        () => _start(() async {
          await startWalletEngine(engine.initialize);
          walletBuilt = true;
          return const SizedBox();
        }),
      ))!;

      // The SDK's real loader refused, with its own message, and that error
      // is still reported as it was before the screen existed.
      expect(sdk.initializeCalls, 1);
      expect(
        started.reported.single.toString(),
        contains('The bundled wallet engine could not be loaded'),
      );
      expect(started.failures.single.stage, StartupStage.walletEngine);
      expect(started.failures.single.error, same(started.reported.single));
      expect(walletBuilt, isFalse);

      await _show(tester, started.shown!);
      expect(find.text(_en('startupFailureTitle')), findsOneWidget);
      expect(find.text(_en('startupFailureEngineMessage')), findsOneWidget);
      expect(find.text(_en('startupFailureEngineNextStep')), findsOneWidget);
      expect(find.text(_en('startupFailureKeepWallets')), findsOneWidget);
      expect(find.text(_en('startupFailureContactSupport')), findsOneWidget);
      // An installed app cannot start over in place: it is reopened.
      expect(find.text(_en('tryAgain')), findsNothing);
    });

    testWidgets('a failure after the engine started shows the app message', (
      tester,
    ) async {
      final failure = StateError('settings could not be read');
      final started = (await tester.runAsync(
        () => _start(() async {
          await startWalletEngine(() async => 'engine');
          throw failure;
        }),
      ))!;

      expect(started.reported, [same(failure)]);
      expect(started.failures.single.stage, StartupStage.app);

      await _show(tester, started.shown!);
      expect(find.text(_en('startupFailureTitle')), findsOneWidget);
      expect(find.text(_en('startupFailureAppMessage')), findsOneWidget);
      expect(find.text(_en('startupFailureAppNextStep')), findsOneWidget);
      expect(find.text(_en('startupFailureEngineMessage')), findsNothing);
    });

    test('a successful start shows the wallet and reports nothing', () async {
      const wallet = SizedBox(key: Key('wallet'));
      final started = await _start(() async {
        await startWalletEngine(() async => 'engine');
        return wallet;
      });

      expect(started.shown, same(wallet));
      expect(started.reported, isEmpty);
      expect(started.failures, isEmpty);
    });

    test('the wallet engine keeps the error and stack it threw', () async {
      final error = StateError('engine refused');
      StackTrace? thrownAt;
      Object? caught;
      StackTrace? caughtAt;
      try {
        await startWalletEngine<void>(() async {
          try {
            throw error;
          } on StateError catch (_, stackTrace) {
            thrownAt = stackTrace;
            rethrow;
          }
        });
      } on Object catch (failure, stackTrace) {
        caught = failure;
        caughtAt = stackTrace;
      }

      expect(caught, isA<StartupFailure>());
      final failure = caught! as StartupFailure;
      expect(failure.stage, StartupStage.walletEngine);
      expect(failure.error, same(error));
      expect(caughtAt.toString(), thrownAt.toString());
    });

    test('the failure is reported after the screen is shown', () async {
      final events = <String>[];
      await runWalletOrStartupFailure(
        prepare: () async => throw StateError('no wallet'),
        failureApp: (_) async => const SizedBox(),
        show: (_) => events.add('shown'),
        report: (_, _) => events.add('reported'),
      );

      expect(events, ['shown', 'reported']);
    });
  });
}
