part of 'secret_clipboard_platform_test.dart';

const _registered = [
  'register ExcludeClipboardContentFromMonitorProcessing',
  'register CanIncludeInClipboardHistory',
  'register CanUploadToCloudClipboard',
];

const _written = [
  'empty',
  'set ExcludeClipboardContentFromMonitorProcessing 0',
  'set CanIncludeInClipboardHistory 0',
  'set CanUploadToCloudClipboard 0',
  'set text phrase words',
];

/// [WindowsSecretClipboard] writing the copy itself, owned by the app window.
void _windowsUnrecordedCopyCases() {
  group('WindowsSecretClipboard with the app window', () {
    late _Win32 win32;
    late FakeWin32Windows windows;
    late List<String> copies;

    setUp(() {
      win32 = _Win32();
      // Another Flutter app's window comes first.
      windows = FakeWin32Windows(windows: {100: 7, 200: 42});
      copies = [];
    });

    WindowsSecretClipboard clipboard() => WindowsSecretClipboard(
      win32,
      windows: windows,
      plainCopy: (text) async {
        copies.add(text);
        win32.sequence++;
      },
      busyDelay: Duration.zero,
    );

    Future<Object?> copy() => clipboard().write(
      'phrase words',
      expiresAfter: const Duration(minutes: 1),
    );

    test(
      'writes the text and the history and cloud exclusions in one open',
      () async {
        final token = await copy();

        expect(win32.calls, [
          ..._registered,
          'open as 200',
          ..._written,
          'close',
        ]);
        expect(win32.isOpen, isFalse);
        expect(copies, isEmpty);
        expect(token, win32.sequence);
      },
    );

    test('clears that copy like any other', () async {
      final token = await copy();
      win32.calls.clear();

      expect(await clipboard().clear(token!), SecretClipboardClear.cleared);
      expect(win32.calls, ['open', 'empty', 'close']);
    });

    test(
      'closes the clipboard and copies as before when a step is refused',
      () async {
        for (final (index, step) in _written.indexed) {
          win32 = _Win32()..refused.add(step);
          copies = [];

          final token = await copy();

          expect(win32.calls, [
            ..._registered,
            'open as 200',
            ..._written.take(index + 1),
            'close',
          ], reason: step);
          expect(win32.isOpen, isFalse, reason: step);
          expect(copies, ['phrase words'], reason: step);
          expect(token, win32.sequence, reason: step);
        }
      },
    );

    test('copies as before when a format is not registered', () async {
      win32.refused.add(_registered.last);

      final token = await copy();

      expect(win32.calls, _registered);
      expect(copies, ['phrase words']);
      expect(token, 8);
    });

    test('waits while another app holds the clipboard', () async {
      win32.busyFor = 2;

      await copy();

      expect(win32.calls, [
        ..._registered,
        ...List.filled(3, 'open as 200'),
        ..._written,
        'close',
      ]);
      expect(copies, isEmpty);
    });

    test('copies as before when the clipboard stays busy', () async {
      win32.busyFor = 100;

      final token = await copy();

      expect(win32.calls, [..._registered, ...List.filled(5, 'open as 200')]);
      expect(win32.isOpen, isFalse);
      expect(copies, ['phrase words']);
      expect(token, 8);
    });

    test('copies as before without a window of this process', () async {
      windows.windows.remove(200);
      final logs = <LogRecord>[];
      final logging = Logger.root.onRecord
          .where((record) => record.loggerName == 'WindowsSecretClipboard')
          .listen(logs.add);
      addTearDown(logging.cancel);

      final token = await copy();

      expect(win32.calls, isEmpty);
      expect(copies, ['phrase words']);
      expect(token, 8);
      expect(logs.single.message, contains('no app window'));
    });

    test('secretClipboardPlatform hands Windows the app window', () async {
      final platform = secretClipboardPlatform(
        isWeb: false,
        platform: TargetPlatform.windows,
        windowsApi: () => win32,
        windowApi: () => windows,
      );

      await platform.write(
        'phrase words',
        expiresAfter: const Duration(minutes: 1),
      );

      expect(win32.calls, [
        ..._registered,
        'open as 200',
        ..._written,
        'close',
      ]);
    });
  });
}
