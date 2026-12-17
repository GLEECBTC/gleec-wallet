// The analyzer does not treat test_units as tests, so
// SharedPreferences.setMockInitialValues reads as a violation here.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:app_theme/app_theme.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_dex/services/initializer/startup_failure.dart';
import 'package:web_dex/views/startup_failure/startup_failure_page.dart';
import 'package:web_dex/views/startup_failure/startup_failure_support.dart';

final Map<String, dynamic> _english = jsonDecode(
  File('assets/translations/en.json').readAsStringSync(),
) as Map<String, dynamic>;

String _en(String key) => _english[key]! as String;

class _EnglishAssetLoader extends AssetLoader {
  const _EnglishAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      _english;
}

const _engineFailure = StartupFailure(
  StartupStage.walletEngine,
  'engine could not be loaded',
);

Future<void> _pump(WidgetTester tester, StartupFailurePage page) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const _EnglishAssetLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          theme: theme.global.light,
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: page,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Records the email it is asked to open, and opens it when [opens].
final class _EmailApp {
  _EmailApp({this.opens = true});

  final bool opens;
  final drafts = <Uri>[];

  Future<bool> launch(Uri uri) async {
    drafts.add(uri);
    return opens;
  }
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  group('startup failure page', () {
    testWidgets('the web starts over from the page', (tester) async {
      var retries = 0;
      await _pump(
        tester,
        StartupFailurePage(
          failure: _engineFailure,
          isWeb: true,
          onRetry: () => retries++,
        ),
      );

      expect(find.text(_en('startupFailureEngineMessageWeb')), findsOneWidget);
      expect(find.text(_en('startupFailureRetryNextStep')), findsOneWidget);
      expect(find.text(_en('startupFailureKeepWalletsWeb')), findsOneWidget);

      await tester.tap(find.text(_en('tryAgain')));
      await tester.pump();
      expect(retries, 1);
    });

    testWidgets('contact support drafts an email naming the build', (
      tester,
    ) async {
      final email = _EmailApp();
      await _pump(
        tester,
        StartupFailurePage(
          failure: _engineFailure,
          support: StartupSupport(
            launch: email.launch,
            installedBuild: () async => '0.11.1+42 (abc1234)',
          ),
        ),
      );

      expect(
        find.text(
          _en('startupFailureSupportAddress')
              .replaceFirst('{}', 'info@gleec.com'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(_en('startupFailureContactSupport')));
      await tester.pumpAndSettle();

      final draft = email.drafts.single;
      expect(draft.scheme, 'mailto');
      expect(draft.path, 'info@gleec.com');
      expect(draft.queryParameters['subject'], _en('startupFailureTitle'));
      final version = _en('startupFailureSupportVersion')
          .replaceFirst('{version}', '0.11.1+42 (abc1234)')
          .replaceFirst('{platform}', defaultTargetPlatform.name);
      expect(
        draft.queryParameters['body'],
        '${_en('startupFailureEngineMessage')}\n\n$version',
      );
      // Nothing to say when the email app opened.
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('without an email app the page names the address', (
      tester,
    ) async {
      final email = _EmailApp(opens: false);
      await _pump(
        tester,
        StartupFailurePage(
          failure: const StartupFailure(StartupStage.app, 'no settings'),
          support: StartupSupport(
            launch: email.launch,
            installedBuild: () async => null,
          ),
        ),
      );

      await tester.tap(find.text(_en('startupFailureContactSupport')));
      await tester.pumpAndSettle();

      // No version line when the build could not be read.
      expect(
        email.drafts.single.queryParameters['body'],
        _en('startupFailureAppMessage'),
      );
      expect(
        find.text(
          _en('startupFailureSupportUnavailable')
              .replaceFirst('{}', 'info@gleec.com'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a launch that throws is a launch that failed', (tester) async {
      await _pump(
        tester,
        StartupFailurePage(
          failure: _engineFailure,
          support: StartupSupport(
            launch: (_) async => throw StateError('no handler for mailto'),
            installedBuild: () async => null,
          ),
        ),
      );

      await tester.tap(find.text(_en('startupFailureContactSupport')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
