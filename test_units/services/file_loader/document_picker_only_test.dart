import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The iOS build of file_picker leaves out its media picker (see the
/// file_picker entry in pubspec.yaml): its camera made App Store Connect ask
/// for a location purpose string. An image, video or media pick would fail on
/// iOS with "Unsupported picker type", so shipped code picks documents only.
final _mediaPick = RegExp(r'FileType\.(image|video|media)\b');

Iterable<File> _shippedDartFiles() sync* {
  final roots = [
    Directory('lib'),
    for (final parent in ['packages', 'sdk/packages'])
      if (Directory(parent).existsSync())
        for (final package in Directory(parent).listSync())
          if (package is Directory) Directory('${package.path}/lib'),
  ];
  for (final root in roots.where((root) => root.existsSync())) {
    yield* root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
  }
}

void main() {
  test('shipped code asks file_picker for documents only', () {
    final files = _shippedDartFiles().toList();
    expect(files.length, greaterThan(100), reason: 'run from the app root');

    final mediaPicks = [
      for (final file in files)
        for (final (index, line) in file.readAsLinesSync().indexed)
          if (_mediaPick.hasMatch(line)) '${file.path}:${index + 1}',
    ];

    expect(
      mediaPicks,
      isEmpty,
      reason:
          'file_picker is built without its iOS media picker. Use '
          'FileType.custom or FileType.any, or move to a file_picker release '
          'that picks media without asking for location first.',
    );
  });
}
