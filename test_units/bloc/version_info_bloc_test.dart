import 'dart:convert';
import 'dart:io';

// No public API loads or resets the package's global translations.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_coin_updates/komodo_coin_updates.dart'
    show AssetRuntimeUpdateConfigRepository;
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_defi_sdk/src/assets/asset_manager.dart';
import 'package:web_dex/bloc/version_info/version_info_bloc.dart';
import 'package:web_dex/mm2/mm2_api/mm2_api.dart';
import 'package:web_dex/shared/widgets/copied_text.dart';
import 'package:web_dex/views/settings/widgets/general_settings/app_version_number.dart';

/// The coins commit the 0.11.0 RC bundled, and the coins master a runtime
/// update had replaced it with when QA read Settings (RC report, F2).
const _bundled = 'b4e3fbfb0d3071a3045ef6bd7d45af6569d5955e';
const _updated = 'd933ca9f9eb4fe3e9a2cc440328ba5a04d180497';
const _laterUpdate = '5e7f00d1c3a2b4e6f8091a2b3c4d5e6f70819203';

const _sdkBuildConfigAsset =
    'packages/komodo_defi_framework/app_build/build_config.json';

String _buildConfig(String coinsCommit) => jsonEncode({
  'coins': {
    'update_commit_on_build': false,
    'bundled_coins_repo_commit': coinsCommit,
    'runtime_updates_enabled': true,
  },
});

/// Serves the SDK build config, or no asset at all.
class _Bundle extends CachingAssetBundle {
  _Bundle([this.buildConfig]);
  final String? buildConfig;

  @override
  Future<ByteData> load(String key) async {
    final config = buildConfig;
    if (key != _sdkBuildConfigAsset || config == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(utf8.encode(config));
  }
}

class _Assets implements AssetManager {
  String? current = _updated;
  String? latest = _updated;

  @override
  Future<String?> get currentCoinsCommit async => current;

  @override
  Future<String?> get latestCoinsCommit async => latest;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sdk implements KomodoDefiSdk {
  _Sdk(this.assets);

  @override
  final AssetManager assets;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Mm2Api implements Mm2Api {
  @override
  Future<String?> version() async => '2.6.0-beta_fd8249c';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Adds [event] and waits for the state it settles on.
Future<VersionInfoLoaded> _settle(
  VersionInfoBloc bloc,
  VersionInfoEvent event,
  bool Function(VersionInfoLoaded state) settled,
) {
  final next = bloc.stream
      .where((state) => state is VersionInfoLoaded)
      .cast<VersionInfoLoaded>()
      .firstWhere(settled)
      .timeout(const Duration(seconds: 5));
  bloc.add(event);
  return next;
}

/// The value the row labelled [label] copies.
String _rowValue(WidgetTester tester, String label) {
  final row = find
      .ancestor(of: find.text(label), matching: find.byType(Wrap))
      .first;
  return tester
      .widget<CopiedTextV2>(
        find.descendant(of: row, matching: find.byType(CopiedTextV2)),
      )
      .copiedValue;
}

void main() {
  group('Coin Assets commits', () {
    late _Assets assets;

    VersionInfoBloc versionInfo(_Bundle bundle) {
      final bloc = VersionInfoBloc(
        mm2Api: _Mm2Api(),
        komodoDefiSdk: _Sdk(assets),
        sdkBuildConfig: AssetRuntimeUpdateConfigRepository(bundle: bundle),
      );
      addTearDown(bloc.close);
      return bloc;
    }

    setUp(() => assets = _Assets());

    test('Bundled stays the build commit after runtime updates', () async {
      final bloc = versionInfo(_Bundle(_buildConfig(_bundled)));

      final loaded = await _settle(
        bloc,
        const LoadVersionInfo(),
        (state) => state.latestCoinsCommit != null,
      );
      expect(loaded.bundledCoinsCommit, 'b4e3fbf');
      expect(loaded.currentCoinsCommit, 'd933ca9');
      expect(loaded.latestCoinsCommit, 'd933ca9');

      assets
        ..current = _laterUpdate
        ..latest = _laterUpdate;
      final polled = await _settle(
        bloc,
        const PollVersionInfo(),
        (state) => state.currentCoinsCommit == '5e7f00d',
      );
      expect(polled.bundledCoinsCommit, 'b4e3fbf');
      expect(polled.latestCoinsCommit, '5e7f00d');
    });

    test('an unreadable build config leaves Bundled empty', () async {
      final loaded = await _settle(
        versionInfo(_Bundle()),
        const LoadVersionInfo(),
        (state) => state.latestCoinsCommit != null,
      );
      expect(loaded.bundledCoinsCommit, isNull);
      expect(loaded.currentCoinsCommit, 'd933ca9');
    });

    test('reads the commit the SDK build config pins', () async {
      final config = File(
        'sdk/packages/komodo_defi_framework/app_build/build_config.json',
      ).readAsStringSync();
      final coins = (jsonDecode(config) as Map<String, dynamic>)['coins'];
      final pinned =
          (coins as Map<String, dynamic>)['bundled_coins_repo_commit']
              as String;
      expect(pinned, matches(RegExp(r'^[0-9a-f]{40}$')));

      final loaded = await _settle(
        versionInfo(_Bundle(config)),
        const LoadVersionInfo(),
        (state) => state.latestCoinsCommit != null,
      );
      expect(loaded.bundledCoinsCommit, pinned.substring(0, 7));
    });
  });

  group('CoinsCommitInfo', () {
    setUp(() {
      final english = jsonDecode(
        File('assets/translations/en.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      Localization.load(
        const Locale('en'),
        translations: Translations(english),
      );
    });
    tearDown(() => Localization.load(const Locale('en')));

    Widget rows(VersionInfoLoaded state) => MaterialApp(
      home: Scaffold(body: CoinsCommitInfo(state: state)),
    );

    testWidgets('labels each commit by its source', (tester) async {
      await tester.pumpWidget(
        rows(
          const VersionInfoLoaded(
            appVersion: '0.11.0',
            commitHash: '6f8d0ef',
            bundledCoinsCommit: 'b4e3fbf',
            currentCoinsCommit: 'd933ca9',
            latestCoinsCommit: '5e7f00d',
          ),
        ),
      );

      expect(_rowValue(tester, 'Bundled:'), 'b4e3fbf');
      expect(_rowValue(tester, 'Active:'), 'd933ca9');
      expect(_rowValue(tester, 'Updated:'), '5e7f00d');
    });

    testWidgets('never shows the active commit as Bundled', (tester) async {
      await tester.pumpWidget(
        rows(
          const VersionInfoLoaded(
            appVersion: '0.11.0',
            commitHash: '6f8d0ef',
            currentCoinsCommit: 'd933ca9',
            latestCoinsCommit: 'd933ca9',
          ),
        ),
      );

      expect(find.text('Bundled:'), findsNothing);
      expect(_rowValue(tester, 'Active:'), 'd933ca9');
    });
  });
}
