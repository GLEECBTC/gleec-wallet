import 'dart:async';
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/sdk/widgets/window_close_handler.dart';

void main() {
  group('Windows window close', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);

    testWidgets('cancels duplicate close requests and can prompt again', (
      tester,
    ) async {
      await _mount(
        tester,
        () async => fail('Canceled close stopped the engine'),
      );

      final close = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      expect(
        await tester.binding.handleRequestAppExit(),
        AppExitResponse.cancel,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await close, AppExitResponse.cancel);

      final retry = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await retry, AppExitResponse.cancel);
    }, variant: windows);

    testWidgets('approves close once engine disposal has completed', (
      tester,
    ) async {
      final engineStopped = Completer<void>();
      var stops = 0;
      await _mount(tester, () {
        stops++;
        return engineStopped.future;
      });

      AppExitResponse? response;
      final close = tester.binding.handleRequestAppExit().then((result) {
        response = result;
      });
      await tester.pumpAndSettle();
      expect(stops, 0);
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(stops, 1);
      expect(response, isNull);
      expect(
        await tester.binding.handleRequestAppExit(),
        AppExitResponse.cancel,
      );

      engineStopped.complete();
      await close;
      expect(response, AppExitResponse.exit);
      expect(await tester.binding.handleRequestAppExit(), AppExitResponse.exit);
      expect(stops, 1);
      expect(find.byType(AlertDialog), findsNothing);
    }, variant: windows);

    testWidgets('forwards additional-window closes only while mounted', (
      tester,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final pluginCalls = <String>[];
      final exitRequests = <AppExitType>[];
      await _mount(
        tester,
        () async => fail('Exit was canceled'),
        pluginCalls: pluginCalls,
        requestApplicationExit: (type) async {
          exitRequests.add(type);
          return AppExitResponse.cancel;
        },
      );

      Future<void> notifyClose() => messenger.handlePlatformMessage(
        'flutter_window_close_notification',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('onWindowClose'),
        ),
        (_) {},
      );

      await notifyClose();
      await tester.pump();
      expect(exitRequests, [AppExitType.cancelable]);
      expect(pluginCalls, isNot(contains('destroyWindow')));

      await tester.pumpWidget(const SizedBox.shrink());
      await notifyClose();
      await tester.pump();
      expect(exitRequests, [AppExitType.cancelable]);
      expect(pluginCalls, contains('destroyWindow'));
    }, variant: windows);
  });
}

const _closePlugin = MethodChannel('flutter_window_close');

Future<void> _mount(
  WidgetTester tester,
  Future<void> Function() dispose, {
  List<String>? pluginCalls,
  Future<AppExitResponse> Function(AppExitType)? requestApplicationExit,
}) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_closePlugin, (
    call,
  ) async {
    pluginCalls?.add(call.method);
    return null;
  });
  return tester.pumpWidget(
    MaterialApp(
      home: WindowCloseHandler(
        disposeWalletEngine: dispose,
        requestApplicationExit: requestApplicationExit,
        child: const Scaffold(body: Text('Wallet')),
      ),
    ),
  );
}
