import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/fs_picker.dart';

class _SlowBackend extends MemoryFsBackend {
  final Completer<List<FsEntry>> slowCompleter = Completer<List<FsEntry>>();
  final String slowPath;

  _SlowBackend({
    required this.slowPath,
    super.nodes,
  });

  @override
  Future<List<FsEntry>> listDirectory(String path) async {
    if (path == slowPath) {
      return slowCompleter.future;
    }
    return super.listDirectory(path);
  }
}

void main() {
  group('FsPickerController', () {
    test('initializes, navigates directories, filters, sorts, and creates folders', () async {
      final backend = MemoryFsBackend(
        roots: const [
          FsRoot(path: '/internal', kind: FsRootKind.internalStorage),
          FsRoot(path: '/sdcard', kind: FsRootKind.externalStorage),
        ],
        defaultInitialDirectory: '/internal',
        nodes: const [
          MemoryFsNode.directory('/internal/Music'),
          MemoryFsNode.directory('/internal/.hiddenDir', isHidden: true),
          MemoryFsNode.file('/internal/Music/track10.mp3', size: 200),
          MemoryFsNode.file('/internal/Music/track2.mp3', size: 100),
          MemoryFsNode.file('/internal/Music/notes.txt', size: 50),
          MemoryFsNode.file('/sdcard/album.flac', size: 8000),
        ],
      );

      final controller = FsPickerController(
        backend: backend,
        config: const FsPickerConfig(mode: FsPickerMode.folder),
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      expect(controller.currentPath, '/internal');
      expect(controller.canNavigateUp, isFalse);
      expect(controller.visibleEntries.map((e) => e.name), ['Music']);

      controller.toggleShowHidden();
      expect(controller.visibleEntries.map((e) => e.name), [
        '.hiddenDir',
        'Music',
      ]);

      await controller.openDirectory('/internal/Music');
      expect(controller.canNavigateUp, isTrue);
      expect(controller.visibleEntries.map((e) => e.name), [
        'notes.txt',
        'track2.mp3',
        'track10.mp3',
      ]);

      controller.updateTypeFilter(fileType: FsFileType.audio);
      expect(controller.hasActiveTypeFilter, isTrue);
      expect(controller.visibleEntries.map((e) => e.name), [
        'track2.mp3',
        'track10.mp3',
      ]);

      controller.setSort(
        const FsSortConfig(field: FsSortField.size, order: FsSortOrder.descending),
      );
      expect(controller.visibleEntries.map((e) => e.name), [
        'track10.mp3',
        'track2.mp3',
      ]);

      controller.setSearchQuery('track2');
      expect(controller.visibleEntries.map((e) => e.name), ['track2.mp3']);

      controller.clearUserFilter();
      expect(controller.visibleEntries.map((e) => e.name), [
        'track10.mp3',
        'track2.mp3',
        'notes.txt',
      ]);

      await controller.createFolder('Playlists');
      expect(
        controller.visibleEntries.any((e) => e.name == 'Playlists' && e.isDirectory),
        isTrue,
      );

      expect(controller.resolveSelectionPaths(), ['/internal/Music']);

      await controller.selectRoot(controller.roots.last);
      expect(controller.currentPath, '/sdcard');
      expect(controller.visibleEntries.map((e) => e.name), ['album.flac']);
    });

    test('monotonic request guard drops stale async directory results', () async {
      final slowBackend = _SlowBackend(
        slowPath: '/slow',
        nodes: const [
          MemoryFsNode.directory('/slow'),
          MemoryFsNode.file('/fast/winner.mp3'),
        ],
      );
      final controller = FsPickerController(
        backend: slowBackend,
        config: const FsPickerConfig(mode: FsPickerMode.file),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      final slowFuture = controller.openDirectory('/slow');
      final fastFuture = controller.openDirectory('/fast');
      await fastFuture;

      expect(controller.currentPath, '/fast');
      expect(controller.visibleEntries.map((e) => e.name), ['winner.mp3']);

      // Completing the earlier slow request afterwards must NOT overwrite '/fast'.
      slowBackend.slowCompleter.complete(const [
        FsEntry(path: '/slow/stale.mp3', name: 'stale.mp3', kind: FsEntryKind.file),
      ]);
      await slowFuture;

      expect(controller.currentPath, '/fast');
      expect(controller.visibleEntries.map((e) => e.name), ['winner.mp3']);
    });

    test('maintains browser-style back and forward navigation history', () async {
      final backend = MemoryFsBackend(
        roots: const [
          FsRoot(path: '/rootA', kind: FsRootKind.internalStorage),
          FsRoot(path: '/rootB', kind: FsRootKind.externalStorage),
        ],
        defaultInitialDirectory: '/rootA',
        nodes: const [
          MemoryFsNode.directory('/rootA/Music/Rock'),
          MemoryFsNode.directory('/rootB/Podcasts'),
        ],
      );

      final controller = FsPickerController(
        backend: backend,
        config: const FsPickerConfig(mode: FsPickerMode.folder),
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      expect(controller.history, ['/rootA']);
      expect(controller.canGoBack, isFalse);
      expect(controller.canGoForward, isFalse);

      // Opening the already-active directory should not push a duplicate.
      await controller.openDirectory('/rootA');
      expect(controller.history, ['/rootA']);

      await controller.openDirectory('/rootA/Music');
      await controller.openDirectory('/rootA/Music/Rock');
      await controller.selectRoot(controller.roots.last);
      expect(controller.history, [
        '/rootA',
        '/rootA/Music',
        '/rootA/Music/Rock',
        '/rootB',
      ]);
      expect(controller.canGoBack, isTrue);
      expect(controller.canGoForward, isFalse);

      await controller.goBack();
      expect(controller.currentPath, '/rootA/Music/Rock');
      expect(controller.canGoBack, isTrue);
      expect(controller.canGoForward, isTrue);

      await controller.goBack();
      expect(controller.currentPath, '/rootA/Music');

      await controller.goForward();
      expect(controller.currentPath, '/rootA/Music/Rock');

      // refresh() must not truncate forward history.
      await controller.goBack();
      expect(controller.currentPath, '/rootA/Music');
      expect(controller.canGoForward, isTrue);
      await controller.refresh();
      expect(controller.canGoForward, isTrue);

      // Visiting a new folder truncates the redo/forward branch.
      await controller.openDirectory('/rootB/Podcasts');
      expect(controller.currentPath, '/rootB/Podcasts');
      expect(controller.canGoForward, isFalse);
      expect(controller.history, ['/rootA', '/rootA/Music', '/rootB/Podcasts']);

      // navigateUp() appends to history cleanly.
      await controller.navigateUp();
      expect(controller.currentPath, '/rootB');
      expect(controller.history, [
        '/rootA',
        '/rootA/Music',
        '/rootB/Podcasts',
        '/rootB',
      ]);
    });
  });
}
