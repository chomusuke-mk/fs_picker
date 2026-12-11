import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  const dirMusic = FsEntry(
    path: '/Music',
    name: 'Music',
    kind: FsEntryKind.directory,
  );
  const hiddenDir = FsEntry(
    path: '/.git',
    name: '.git',
    kind: FsEntryKind.directory,
    isHidden: true,
  );
  const mp3 = FsEntry(
    path: '/song.MP3',
    name: 'song.MP3',
    kind: FsEntryKind.file,
    size: 5120,
  );
  const pdf = FsEntry(
    path: '/manual.pdf',
    name: 'manual.pdf',
    kind: FsEntryKind.file,
    size: 2048,
  );
  const hiddenFile = FsEntry(
    path: '/.secret.mp3',
    name: '.secret.mp3',
    kind: FsEntryKind.file,
    size: 512,
    isHidden: true,
  );

  group('FsFilter', () {
    test('handles preset FsFileType categories and custom extensions', () {
      const audioFilter = FsFilter(fileType: FsFileType.audio);
      expect(audioFilter.matchesFileType(mp3), isTrue);
      expect(audioFilter.matchesFileType(pdf), isFalse);
      expect(audioFilter.matchesFileType(dirMusic), isFalse);

      const customFilter = FsFilter(
        fileType: FsFileType.custom,
        allowedExtensions: {'.PDF', 'txt'},
      );
      expect(customFilter.matchesFileType(pdf), isTrue);
      expect(customFilter.matchesFileType(mp3), isFalse);

      // Explicit allowedExtensions alone with default fileType == any narrows files.
      const implicitCustom = FsFilter(allowedExtensions: {'.mp3'});
      expect(implicitCustom.matchesFileType(mp3), isTrue);
      expect(implicitCustom.matchesFileType(pdf), isFalse);
    });

    test('filters hidden entries, search query, and non-matching files', () {
      const filter = FsFilter(
        fileType: FsFileType.audio,
        showHidden: false,
        showNonMatchingFiles: false,
        searchQuery: 'song',
      );
      expect(filter.isVisible(mp3, mode: FsPickerMode.file), isTrue);
      expect(filter.isVisible(pdf, mode: FsPickerMode.file), isFalse);
      expect(filter.isVisible(hiddenFile, mode: FsPickerMode.file), isFalse);
      expect(filter.isVisible(hiddenDir, mode: FsPickerMode.folder), isFalse);

      const showContext = FsFilter(
        fileType: FsFileType.audio,
        showNonMatchingFiles: true,
      );
      expect(showContext.isVisible(pdf, mode: FsPickerMode.file), isTrue);
      expect(showContext.isSelectable(pdf, mode: FsPickerMode.file), isFalse);
      expect(showContext.isSelectable(mp3, mode: FsPickerMode.file), isTrue);
    });

    test('respects folder mode file visibility and custom predicate', () {
      const folderHideFiles = FsFilter(showFilesInFolderMode: false);
      expect(folderHideFiles.isVisible(dirMusic, mode: FsPickerMode.folder), isTrue);
      expect(folderHideFiles.isVisible(mp3, mode: FsPickerMode.folder), isFalse);

      final bigOnly = FsFilter(
        predicate: (entry) => (entry.size ?? 0) >= 4096,
      );
      expect(bigOnly.matchesFileType(mp3), isTrue);
      expect(bigOnly.matchesFileType(pdf), isFalse);
    });
  });
}
