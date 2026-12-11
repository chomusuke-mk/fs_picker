import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  group('MemoryFsBackend', () {
    test('lists nodes, resolves roots, and creates subdirectories', () async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/Music',
        nodes: const [
          MemoryFsNode.directory('/Music/Rock'),
          MemoryFsNode.file('/Music/song.mp3', size: 4096),
          MemoryFsNode.file('/Documents/notes.txt', size: 120),
        ],
        deniedPaths: const ['/Restricted'],
      );

      expect((await backend.checkAvailability()).isSupported, isTrue);
      expect(await backend.getDefaultInitialDirectory(), '/Music');
      expect(await backend.directoryExists('/Music/Rock'), isTrue);
      expect(await backend.directoryExists('/Missing'), isFalse);

      final musicEntries = await backend.listDirectory('/Music');
      expect(musicEntries.map((e) => e.name), containsAll(['Rock', 'song.mp3']));

      final created = await backend.createDirectory('/Music', 'Jazz');
      expect(created.path, '/Music/Jazz');
      expect(created.isDirectory, isTrue);

      await expectLater(
        backend.listDirectory('/Restricted'),
        throwsA(
          isA<FsAccessException>().having(
            (e) => e.kind,
            'kind',
            FsAccessErrorKind.permissionDenied,
          ),
        ),
      );
      await expectLater(
        backend.listDirectory('/Nope'),
        throwsA(
          isA<FsAccessException>().having(
            (e) => e.kind,
            'kind',
            FsAccessErrorKind.notFound,
          ),
        ),
      );
    });

    test('unsupported factory simulates OPFS unavailable state', () async {
      final backend = MemoryFsBackend.unsupported(reason: 'OPFS disabled');
      final availability = await backend.checkAvailability();
      expect(availability.isSupported, isFalse);
      expect(availability.reason, 'OPFS disabled');
      expect(backend.isVirtualOpfs, isTrue);
      await expectLater(
        backend.getRoots(),
        throwsA(
          isA<FsAccessException>().having(
            (e) => e.kind,
            'kind',
            FsAccessErrorKind.unsupported,
          ),
        ),
      );
    });
  });
}
