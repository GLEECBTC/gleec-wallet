import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:feedback/feedback.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/services/feedback/app_feedback_wrapper.dart';

class _EmptyAssetLoader extends AssetLoader {
  const _EmptyAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

Future<void> _pumpFeedback(WidgetTester tester) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ru')],
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const _EmptyAssetLoader(),
      // Keep feedback above MaterialApp, as it is in the real app.
      child: AppFeedbackWrapper(
        child: Builder(
          builder: (context) => Text(
            '${Localizations.localeOf(context).toLanguageTag()}:'
            '${WidgetsLocalizations.of(context).textDirection.name}:'
            '${FeedbackLocalizations.of(context).submitButtonText}',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AppFeedbackWrapper locale', () {
    testWidgets('renders with the app locale when the system locale is C', (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = const Locale('C');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);

      await _pumpFeedback(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('en:ltr:Submit'), findsOneWidget);
    });

    testWidgets('uses the selected app locale and follows language changes', (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = const Locale('ru');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);

      await _pumpFeedback(tester);
      expect(find.text('en:ltr:Submit'), findsOneWidget);

      final context = tester.element(find.byType(AppFeedbackWrapper));
      await context.setLocale(const Locale('ru'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final feedbackContext = tester.element(find.byType(Text).first);
      expect(Localizations.localeOf(feedbackContext), const Locale('ru'));
      expect(
        WidgetsLocalizations.of(feedbackContext).textDirection,
        TextDirection.ltr,
      );
    });
  });
}
