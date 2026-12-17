import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/services/device/device_controls.dart';
import 'package:web_dex/shared/screenshot/capture_protected.dart';

/// The platform side: what the app asked for, and what it reports.
class _Platform implements DeviceControls {
  final protection = <bool>[];
  final events = StreamController<ScreenCaptureEvent>.broadcast();

  @override
  Future<void> protectFromCapture(bool on) async => protection.add(on);

  @override
  Stream<ScreenCaptureEvent> get screenCapture => events.stream;

  @override
  Future<void> keepScreenOn(bool on) async {}

  @override
  Future<bool> openAppSettings() async => false;
}

const _warning = Key('capture-screenshot-warning');
const _hidden = Key('capture-hidden-while-recording');

/// [screens] secret screens, each showing its index, under one controller.
Future<ValueNotifier<int>> _pump(
  WidgetTester tester,
  _Platform platform, {
  int screens = 1,
  Widget Function(int index)? secret,
}) async {
  final shown = ValueNotifier(screens);
  final protection = CaptureProtection(platform);
  addTearDown(protection.dispose);
  addTearDown(shown.dispose);
  addTearDown(platform.events.close);
  await tester.pumpWidget(
    RepositoryProvider.value(
      value: protection,
      child: MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: shown,
            builder: (context, count, _) => Column(
              children: [
                for (var i = 0; i < count; i++)
                  CaptureProtected(child: secret?.call(i) ?? Text('secret $i')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return shown;
}

void main() {
  testWidgets('protection lasts until the last secret screen closes', (
    tester,
  ) async {
    final platform = _Platform();
    final shown = await _pump(tester, platform, screens: 2);
    expect(platform.protection, [true]);
    expect(platform.events.hasListener, isTrue);

    shown.value = 1;
    await tester.pumpAndSettle();
    expect(platform.protection, [true]);

    shown.value = 0;
    await tester.pumpAndSettle();
    expect(platform.protection, [true, false]);
    expect(platform.events.hasListener, isFalse);
  });

  testWidgets('a secret is hidden while the screen is recorded', (
    tester,
  ) async {
    final platform = _Platform();
    await _pump(tester, platform);
    expect(find.text('secret 0'), findsOneWidget);

    platform.events.add(ScreenCaptureEvent.recording);
    await tester.pumpAndSettle();
    expect(find.text('secret 0'), findsNothing);
    expect(find.byKey(_hidden), findsOneWidget);

    platform.events.add(ScreenCaptureEvent.stopped);
    await tester.pumpAndSettle();
    expect(find.text('secret 0'), findsOneWidget);
    expect(find.byKey(_hidden), findsNothing);
  });

  testWidgets('words typed on a secret screen survive a recording', (
    tester,
  ) async {
    final platform = _Platform();
    await _pump(
      tester,
      platform,
      secret: (_) => const TextField(key: Key('word')),
    );
    await tester.enterText(find.byKey(const Key('word')), 'abandon');

    platform.events.add(ScreenCaptureEvent.recording);
    await tester.pumpAndSettle();
    expect(find.text('abandon'), findsNothing);
    expect(find.text('abandon', skipOffstage: false), findsOneWidget);

    platform.events.add(ScreenCaptureEvent.stopped);
    await tester.pumpAndSettle();
    expect(find.text('abandon'), findsOneWidget);
  });

  testWidgets('each screenshot of a secret brings one warning', (tester) async {
    final platform = _Platform();
    await _pump(tester, platform, screens: 2);

    platform.events.add(ScreenCaptureEvent.screenshot);
    await tester.pumpAndSettle();
    expect(find.byKey(_warning), findsOneWidget);

    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(find.byKey(_warning), findsNothing);

    platform.events.add(ScreenCaptureEvent.screenshot);
    await tester.pumpAndSettle();
    expect(find.byKey(_warning), findsOneWidget);
  });
}
