import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  group('IoFsBackend', () {
    late Directory tempRoot;
    late IoFsBackend backend;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('fs_picker_io_test_');
      backend = IoFsBackend();
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('lists files and folders, detects hidden dotfiles, and creates directories', () async {
      await Directory('${tempRoot.path}${Platform.pathSeparator}SubA').create();
      await File('${tempRoot.path}${Platform.pathSeparator}audio.mp3')
          .writeAsBytes([1, 2, 3, 4], flush: true);
      await File('${tempRoot.path}${Platform.pathSeparator}.hidden.txt')
          .writeAsString('secret', flush: true);

      expect((await backend.checkAvailability()).isSupported, isTrue);
      expect(await backend.directoryExists(tempRoot.path), isTrue);

      final entries = await backend.listDirectory(tempRoot.path);
      final byName = {for (final e in entries) e.name: e};

      expect(byName.containsKey('SubA'), isTrue);
      expect(byName['SubA']!.isDirectory, isTrue);
      expect(byName.containsKey('audio.mp3'), isTrue);
      expect(byName['audio.mp3']!.isFile, isTrue);
      expect(byName['audio.mp3']!.size, 4);
      expect(byName.containsKey('.hidden.txt'), isTrue);
      expect(byName['.hidden.txt']!.isHidden, isTrue);

      final created = await backend.createDirectory(tempRoot.path, 'CreatedDir');
      expect(created.name, 'CreatedDir');
      expect(created.isDirectory, isTrue);
      expect(await Directory(created.path).exists(), isTrue);
    });

    test('throws FsAccessException for missing directory and invalid folder names', () async {
      await expectLater(
        backend.listDirectory('${tempRoot.path}${Platform.pathSeparator}missing'),
        throwsA(
          isA<FsAccessException>().having(
            (e) => e.kind,
            'kind',
            FsAccessErrorKind.notFound,
          ),
        ),
      );
      await expectLater(
        backend.createDirectory(tempRoot.path, '../bad'),
        throwsA(isA<FsAccessException>()),
      );
    });

    test('getRoots returns at least one reachable root', () async {
      final roots = await backend.getRoots();
      expect(roots, isNotEmpty);
    });
  });

  group('Architecture Guards', () {
    test('pure-Dart core and l10n contain zero Flutter or material_ui imports', () {
      final coreFiles = <File>[
        File('lib/core.dart'),
        ...Directory('lib/src/core').listSync(recursive: true).whereType<File>(),
        ...Directory('lib/src/l10n').listSync(recursive: true).whereType<File>(),
      ];

      final violations = <String>[];
      for (final file in coreFiles) {
        if (!file.path.endsWith('.dart')) continue;
        final src = file.readAsStringSync();
        if (src.contains('package:flutter/') ||
            src.contains('package:material_ui/')) {
          violations.add(file.path);
        }
      }
      expect(violations, isEmpty, reason: 'Pure-Dart files must not import Flutter or material_ui');
    });

    test('dart:io is imported strictly inside *_io.dart files', () {
      final libFiles = Directory('lib').listSync(recursive: true).whereType<File>();
      final violations = <String>[];
      for (final file in libFiles) {
        if (!file.path.endsWith('.dart')) continue;
        final normalized = file.path.replaceAll('\\', '/');
        if (normalized.endsWith('_io.dart')) continue;
        final src = file.readAsStringSync();
        if (src.contains("import 'dart:io'") || src.contains('import "dart:io"')) {
          violations.add(normalized);
        }
      }
      expect(violations, isEmpty, reason: 'dart:io must only appear in *_io.dart');
    });
  });
}
