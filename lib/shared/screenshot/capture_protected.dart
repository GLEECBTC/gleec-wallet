import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:web_dex/generated/codegen_loader.g.dart';
import 'package:web_dex/services/device/device_controls.dart';
import 'package:web_dex/services/device/windows_device_controls.dart';

/// Keeps the app out of captures while any recovery phrase or private key is
/// on screen, as far as the platform allows: see
/// [DeviceControls.protectFromCapture]. Where captures cannot be stopped
/// (iOS), it reports recording, so secrets can be hidden, and screenshots,
/// so the user can be warned. One instance serves the whole app, because
/// iOS allows a single listener for those reports.
class CaptureProtection {
  CaptureProtection(this._device);

  final DeviceControls _device;
  final _changes = ValueNotifier<int>(0);
  StreamSubscription<ScreenCaptureEvent>? _events;
  int _shown = 0;
  bool _recording = false;
  int _screenshots = 0;
  int _warned = 0;
  bool _disposed = false;

  /// Fires when [recording] or [screenshots] changes.
  Listenable get changes => _changes;

  /// The screen is being recorded, mirrored or shared.
  bool get recording => _recording;

  /// Screenshots taken while a secret was on screen.
  int get screenshots => _screenshots;

  /// A secret screen opened.
  void enter() {
    if (_shown++ > 0) return;
    unawaited(_device.protectFromCapture(true));
    _events = _device.screenCapture.listen(_onEvent);
  }

  /// A secret screen closed.
  void exit() {
    if (--_shown > 0) return;
    unawaited(_events?.cancel());
    _events = null;
    _recording = false;
    unawaited(_release());
  }

  /// True for the first caller per screenshot, so one warning shows.
  bool claimScreenshotWarning() {
    if (_warned >= _screenshots) return false;
    _warned = _screenshots;
    return true;
  }

  Future<void> _release() async {
    // The frame drawn as the screen closes can still show the secret.
    await SchedulerBinding.instance.endOfFrame;
    await SchedulerBinding.instance.endOfFrame;
    if (_shown == 0) await _device.protectFromCapture(false);
  }

  void _onEvent(ScreenCaptureEvent event) {
    if (_disposed) return;
    switch (event) {
      case ScreenCaptureEvent.recording:
        _recording = true;
      case ScreenCaptureEvent.stopped:
        _recording = false;
      case ScreenCaptureEvent.screenshot:
        _screenshots++;
    }
    _changes.value++;
  }

  void dispose() {
    _disposed = true;
    unawaited(_events?.cancel());
    _changes.dispose();
  }
}

/// Marks [child], which shows a recovery phrase or private key, for
/// [CaptureProtection]. While the screen is recorded the child is hidden,
/// and after a screenshot the user is told to delete it.
class CaptureProtected extends StatefulWidget {
  const CaptureProtected({required this.child, super.key});

  final Widget child;

  @override
  State<CaptureProtected> createState() => _CaptureProtectedState();
}

class _CaptureProtectedState extends State<CaptureProtected> {
  late final CaptureProtection _protection;
  CaptureProtection? _owned;

  @override
  void initState() {
    super.initState();
    _protection =
        context.read<CaptureProtection?>() ??
        (_owned = CaptureProtection(
          context.read<DeviceControls?>() ?? platformDeviceControls(),
        ));
    // Only screenshots taken from now on concern this screen.
    _protection.claimScreenshotWarning();
    _protection.changes.addListener(_changed);
    _protection.enter();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (_protection.claimScreenshotWarning()) unawaited(_warn());
  }

  Future<void> _warn() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('capture-screenshot-warning'),
      title: Text(LocaleKeys.captureScreenshotTitle.tr()),
      content: Text(LocaleKeys.captureScreenshotBody.tr()),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(LocaleKeys.ok.tr()),
        ),
      ],
    ),
  );

  @override
  void dispose() {
    _protection.changes.removeListener(_changed);
    _protection.exit();
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recording = _protection.recording;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        // Hidden rather than removed, so words typed to confirm the phrase
        // are still there when recording stops.
        Visibility(
          visible: !recording,
          maintainState: true,
          child: widget.child,
        ),
        if (recording)
          Center(
            key: const Key('capture-hidden-while-recording'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility_off_outlined, size: 32),
                  const SizedBox(height: 12),
                  Text(
                    LocaleKeys.captureHiddenWhileRecording.tr(),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
