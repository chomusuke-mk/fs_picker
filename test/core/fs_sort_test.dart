import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  group('FsSortConfig', () {
    final entries = [
      FsEntry(
        path: '/track10.mp3',
        name: 'track10.mp3',
        kind: FsEntryKind.file,
        size: 300,
        modifiedAt: DateTime(2026, 1, 10),
      ),
      FsEntry(
        path: '/track2.mp3',
        name: 'track2.mp3',
        kind: FsEntryKind.file,
        size: 100,
        modifiedAt: DateTime(2026, 1, 2),
      ),
      FsEntry(
        path: '/notes.txt',
        name: 'notes.txt',
        kind: FsEntryKind.file,
        size: 200,
        modifiedAt: DateTime(2026, 1, 5),
      ),
      const FsEntry(
        path: '/Albums',
        name: 'Albums',
        kind: FsEntryKind.directory,
      ),
      const FsEntry(
        path: '/zeta',
        name: 'zeta',
        kind: FsEntryKind.directory,
      ),
    ];

    test('sorts naturally by name with folders first', () {
      const sort = FsSortConfig(
        field: FsSortField.name,
        order: FsSortOrder.ascending,
        foldersFirst: true,
      );
      final sorted = sort.sort(entries);
      expect(sorted.map((e) => e.name), [
        'Albums',
        'zeta',
        'notes.txt',
        'track2.mp3',
        'track10.mp3',
      ]);
    });

    test('sorts by size descending while keeping folders first', () {
      const sort = FsSortConfig(
        field: FsSortField.size,
        order: FsSortOrder.descending,
        foldersFirst: true,
      );
      final sorted = sort.sort(entries);
      expect(sorted.take(2).every((e) => e.isDirectory), isTrue);
      expect(sorted.skip(2).map((e) => e.name), [
        'track10.mp3',
        'notes.txt',
        'track2.mp3',
      ]);
    });

    test('sorts by modified date and extension type', () {
      const byMod = FsSortConfig(
        field: FsSortField.modified,
        order: FsSortOrder.ascending,
        foldersFirst: true,
      );
      expect(byMod.sort(entries).skip(2).map((e) => e.name), [
        'track2.mp3',
        'notes.txt',
        'track10.mp3',
      ]);

      const byType = FsSortConfig(
        field: FsSortField.type,
        order: FsSortOrder.ascending,
        foldersFirst: true,
      );
      expect(byType.sort(entries).skip(2).map((e) => e.name), [
        'track2.mp3',
        'track10.mp3',
        'notes.txt',
      ]);
    });
  });
}
