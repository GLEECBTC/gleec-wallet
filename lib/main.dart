import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWasm, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:komodo_cex_market_data/komodo_cex_market_data.dart';
import 'package:komodo_legacy_wallet_migration/komodo_legacy_wallet_migration.dart';
import 'package:komodo_defi_sdk/komodo_defi_sdk.dart';
import 'package:komodo_fiat_onramp/komodo_fiat_onramp.dart'
    show FiatOnrampRepository;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:web_dex/analytics/frame_timing_recorder.dart';
import 'package:web_dex/analytics/wallet_load_timeline.dart';
import 'package:web_dex/analytics/widgets/analytics_lifecycle_handler.dart';
import 'package:web_dex/app_config/app_config.dart';
import 'package:web_dex/app_config/package_information.dart';
import 'package:web_dex/bloc/analytics/analytics_repo.dart';
import 'package:web_dex/bloc/app_bloc_observer.dart';
import 'package:web_dex/bloc/app_bloc_root.dart' deferred as app_bloc_root;
import 'package:web_dex/bloc/auth_bloc/auth_bloc.dart';
import 'package:web_dex/bloc/cex_market_data/cex_market_data.dart';
import 'package:web_dex/bloc/cex_market_data/mockup/performance_mode.dart';
import 'package:web_dex/bloc/coins_bloc/coins_repo.dart';
import 'package:web_dex/bloc/fiat/fiat_onramp_config.dart';
import 'package:web_dex/bloc/settings/settings_repository.dart';
import 'package:web_dex/bloc/trading_status/trading_status_repository.dart';
import 'package:web_dex/bloc/trading_status/trading_status_service.dart';
import 'package:web_dex/blocs/wallets_repository.dart';
import 'package:web_dex/mm2/mm2.dart';
import 'package:web_dex/mm2/mm2_api/mm2_api.dart';
import 'package:web_dex/shared/trading/trading_asset_policy.dart';
import 'package:web_dex/model/stored_settings.dart';
import 'package:web_dex/performance_analytics/performance_analytics.dart';
import 'package:web_dex/sdk/widgets/window_close_handler.dart';
import 'package:web_dex/services/arrr_activation/arrr_activation_service.dart';
import 'package:web_dex/services/fd_monitor_service.dart';
import 'package:web_dex/services/feedback/app_feedback_wrapper.dart';
import 'package:web_dex/services/file_loader/legacy_export_residue.dart';
import 'package:web_dex/services/legal_documents/legal_documents_repository.dart';
import 'package:web_dex/services/logger/get_logger.dart';
import 'package:web_dex/services/initializer/legacy_app_settings_migration_service.dart';
import 'package:web_dex/services/initializer/app_error_handling.dart';
import 'package:web_dex/services/initializer/startup_failure.dart';
import 'package:web_dex/services/storage/get_storage.dart';
import 'package:web_dex/services/wallet_access/wallet_access_service.dart';
import 'package:web_dex/services/device/device_controls.dart';
import 'package:web_dex/services/device/windows_device_controls.dart';
import 'package:web_dex/shared/screenshot/capture_protected.dart';
import 'package:web_dex/services/wallet_backup/passkey_backup_types.dart';
import 'package:web_dex/services/wallet_move/wallet_move_types.dart';
import 'package:web_dex/services/wallet_transfer/wallet_transfer_config.dart';
import 'package:web_dex/services/wallet_transfer/wallet_transfer_services.dart';
import 'package:web_dex/shared/constants.dart';
import 'package:web_dex/shared/screenshot/screenshot_sensitivity.dart';
import 'package:web_dex/shared/utils/platform_tuner.dart';
import 'package:web_dex/shared/utils/utils.dart';
import 'package:web_dex/shared/utils/window/window.dart';
import 'package:web_dex/views/startup_failure/startup_failure_app.dart';

part 'services/initializer/app_bootstrapper.dart';

PerformanceMode? _appDemoPerformanceMode;

PerformanceMode? get appDemoPerformanceMode =>
    _appDemoPerformanceMode ?? _getPerformanceModeFromUrl();

Future<void> main() => runWalletApp();

/// The normal app bootstrap, with injectable legal hosting for browser QA.
Future<void> runWalletApp({LegalDocumentsRepository? legalDocuments}) async {
  /// Starts everything the wallet needs and returns its root widget.
  Future<Widget> prepareApp() async {
    WalletLoadTimeline.instance.markProcessStart();
    usePathUrlStrategy();
    WidgetsFlutterBinding.ensureInitialized();
    Bloc.observer = AppBlocObserver();
    PerformanceAnalytics.init();
    initFrameTimingCapture();
    if (kIsWeb) {
      log(tronGaslessBuildPolicyMarker, path: 'GasFree build policy').ignore();
    }

    // Foundational dependencies / setup - everything else builds on these 3.
    // The current focus is migrating mm2Api to the new sdk, so that the sdk
    // is the only/primary API/repository for KDF
    final KomodoDefiSdk komodoDefiSdk = await startWalletEngine(mm2.initialize);

    // Note: SDK debug logging is now controlled by the diagnostic logging toggle
    // in Settings. The flags are initialized in SettingsBloc from stored settings.

    final tradingPolicy = TradingAssetPolicy(
      assetOf: (id) {
        for (final asset in komodoDefiSdk.assets.available.values) {
          if (asset.id.id == id) return asset;
        }
        return null;
      },
      solanaCapabilities: () => komodoDefiSdk.solanaCapabilities,
    );
    final mm2Api = Mm2Api(
      mm2: mm2,
      sdk: komodoDefiSdk,
      tradingPolicy: tradingPolicy,
    );
    // Sparkline is dependent on Hive initialization, so we pass it on to the
    // bootstrapper here
    final sparklineRepository = SparklineRepository.defaultInstance();
    final legacyNativeWalletMigration = KomodoLegacyWalletMigration();
    await AppBootstrapper.instance.ensureInitialized(
      komodoDefiSdk,
      mm2Api,
      sparklineRepository,
      legacyNativeWalletMigration: legacyNativeWalletMigration,
    );

    final tradingStatusRepository = TradingStatusRepository(komodoDefiSdk);
    final tradingStatusService = TradingStatusService(
      tradingStatusRepository,
      activationPolicy: komodoDefiSdk.activationPolicy,
    );
    // Keep startup responsive while the SDK's loading policy defers activation.
    // Consumers observe policy changes and resume eligible work after lookup.
    unawaited(
      tradingStatusService.initialize().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        // `initialize()` swallows fetch failures itself, so reaching here means
        // the watcher setup failed - worth a line, not worth a crash.
        log('Trading status initialization failed: $error').ignore();
      }),
    );
    final arrrActivationService = ArrrActivationService(komodoDefiSdk, mm2);

    final coinsRepo = CoinsRepo(
      kdfSdk: komodoDefiSdk,
      mm2: mm2,
      tradingStatusService: tradingStatusService,
      arrrActivationService: arrrActivationService,
    );
    final walletAccess = WalletAccessService(
      sdk: komodoDefiSdk,
      storage: getStorage(),
    );
    await walletAccess.initialize();
    const transferConfig = WalletTransferConfig.fromEnvironment;
    final transfer = createWalletTransferServices(
      config: transferConfig,
      storage: getStorage(),
    );
    final walletsRepository = WalletsRepository(
      komodoDefiSdk,
      mm2Api,
      getStorage(),
      legacyNativeWalletMigration: legacyNativeWalletMigration,
      walletAccess: walletAccess,
    );
    final deviceControls = platformDeviceControls();

    // Start FD monitoring on iOS (works in both Debug and Release).
    // A diagnostic, so it is bounded and never awaited: a method channel that
    // does not answer must not hold the first frame.
    if (PlatformTuner.isIOS) {
      unawaited(_startFdMonitor());
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      WalletLoadTimeline.instance.mark(WalletLoadMark.appFirstFrame);
    });

    return _localized(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: komodoDefiSdk),
          RepositoryProvider.value(value: mm2Api),
          RepositoryProvider.value(value: arrrActivationService),
          RepositoryProvider.value(value: coinsRepo),
          RepositoryProvider.value(value: walletsRepository),
          RepositoryProvider.value(value: walletAccess),
          RepositoryProvider<WalletTransferConfig>.value(value: transferConfig),
          if (transfer.move case final move?) ...[
            RepositoryProvider<WalletMoveProtocol>.value(value: move),
            RepositoryProvider<DeviceControls>.value(value: deviceControls),
          ],
          if (transfer.backup case final backup?)
            RepositoryProvider<PasskeyBackupController>.value(value: backup),
          RepositoryProvider<CaptureProtection>(
            create: (_) => CaptureProtection(deviceControls),
            dispose: (protection) => protection.dispose(),
          ),
          RepositoryProvider.value(value: sparklineRepository),
          RepositoryProvider.value(value: tradingStatusRepository),
          RepositoryProvider.value(value: tradingStatusService),
          RepositoryProvider<LegalDocumentsRepository>(
            create: (_) => legalDocuments ?? LegalDocumentsRepository(),
            dispose: (repository) => repository.dispose(),
          ),
          // Created at start, so that the signed-in wallet's open orders are
          // followed whatever page is open.
          RepositoryProvider<FiatOnrampRepository>(
            create: (_) => createFiatOnrampRepository(
              sdk: komodoDefiSdk,
              storage: getStorage(),
            ),
            lazy: false,
            dispose: (repository) => unawaited(repository.dispose()),
          ),
        ],
        child: const MyApp(),
      ),
    );
  }

  await runWithAppErrorHandling(
    () => runWalletOrStartupFailure(
      prepare: prepareApp,
      failureApp: _startupFailureApp,
    ),
    isTestMode: isTestMode,
    onError: catchUnhandledExceptions,
  );
}

/// The app's translations around [child], for the wallet and for the startup
/// failure screen. [startLocale] stands in for a saved language that could
/// not be read.
Widget _localized(Widget child, {Locale? startLocale}) => EasyLocalization(
  supportedLocales: localeList,
  fallbackLocale: localeList.first,
  startLocale: startLocale,
  useFallbackTranslations: true,
  useOnlyLangCode: true,
  path: '$assetsPath/translations',
  child: child,
);

/// Shown instead of the wallet when startup fails. On the web it can start
/// the app over by reloading the page; see [StartupFailureApp.onRetry].
Future<Widget> _startupFailureApp(StartupFailure failure) async {
  WidgetsFlutterBinding.ensureInitialized();
  return _localized(
    StartupFailureApp(
      failure: failure,
      onRetry: kIsWeb ? () => unawaited(hardReloadPage()) : null,
    ),
    startLocale: await _loadSavedLanguage(),
  );
}

/// Loads the saved language, which the bootstrapper may not have reached.
/// [EasyLocalization] needs it, or a start language when it cannot be read,
/// which this returns. Bounded: the failure screen must not wait on it.
Future<Locale?> _loadSavedLanguage() async {
  try {
    await EasyLocalization.ensureInitialized().timeout(
      const Duration(seconds: 2),
    );
    return null;
  } on Object {
    return localeList.first;
  }
}

/// iOS file-descriptor monitoring. Bounded so a silent method channel costs a
/// log line rather than the startup path it used to sit on.
Future<void> _startFdMonitor() async {
  try {
    final result = await FdMonitorService()
        .start(intervalSeconds: 60.0)
        .timeout(const Duration(seconds: 2));
    if (result['success'] == true) {
      log(
        'FD Monitor started successfully in ${kDebugMode ? "DEBUG" : "RELEASE"} mode',
      ).ignore();
    } else {
      log('FD Monitor failed to start: ${result['message']}').ignore();
    }
  } on TimeoutException {
    log('FD Monitor did not start within 2s; continuing without it').ignore();
  } catch (e) {
    log('Failed to start FD Monitor: $e').ignore();
  }
}

void catchUnhandledExceptions(Object error, StackTrace? stack) {
  log('Uncaught exception: $error.\n$stack');
  if (isTestMode) {
    debugPrintStack(stackTrace: stack, label: error.toString(), maxFrames: 100);
  }

  // Rethrow the error if it has a stacktrace (valid, traceable error)
  // async errors from the sdk are not traceable so do not rethrow them.
  if (!isTestMode && stack != null && stack.toString().isNotEmpty) {
    Error.throwWithStackTrace(error, stack);
  }
}

PerformanceMode? _getPerformanceModeFromUrl() {
  String? maybeEnvPerformanceMode;

  maybeEnvPerformanceMode = const bool.hasEnvironment('DEMO_MODE_PERFORMANCE')
      ? const String.fromEnvironment('DEMO_MODE_PERFORMANCE')
      : null;

  if (kIsWeb) {
    final uri = Uri.base;
    maybeEnvPerformanceMode =
        uri.queryParameters['demo_mode_performance'] ?? maybeEnvPerformanceMode;
  }

  switch (maybeEnvPerformanceMode) {
    case 'good':
      return PerformanceMode.good;
    case 'mediocre':
      return PerformanceMode.mediocre;
    case 'very_bad':
      return PerformanceMode.veryBad;
    default:
      return null;
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _sensitivityController = ScreenshotSensitivityController();
  LegalDocumentsRepository? _legalDocuments;
  Locale? _lastLoggedLocale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = context.locale;
    if (locale != _lastLoggedLocale) {
      _lastLoggedLocale = locale;
      debugPrint('[Localization] Selected locale: ${locale.toLanguageTag()}');
    }
    final repository = context.read<LegalDocumentsRepository>();
    if (!identical(repository, _legalDocuments)) {
      _legalDocuments = repository;
      unawaited(repository.refreshConsentDocuments());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_legalDocuments?.refreshConsentDocuments());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sensitivityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final komodoDefiSdk = RepositoryProvider.of<KomodoDefiSdk>(context);
    final walletsRepository = RepositoryProvider.of<WalletsRepository>(context);
    final tradingStatusService = RepositoryProvider.of<TradingStatusService>(
      context,
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) {
            final bloc = AuthBloc(
              komodoDefiSdk,
              walletsRepository,
              SettingsRepository(),
              tradingStatusService,
              walletAccessService: context.read<WalletAccessService?>(),
            );
            bloc.add(const AuthLifecycleCheckRequested());
            return bloc;
          },
        ),
      ],
      child: ScreenshotSensitivity(
        controller: _sensitivityController,
        child: AppFeedbackWrapper(
          child: AnalyticsLifecycleHandler(
            child: WindowCloseHandler(
              child: app_bloc_root.AppBlocRoot(
                storedPrefs: _storedSettings!,
                komodoDefiSdk: komodoDefiSdk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
