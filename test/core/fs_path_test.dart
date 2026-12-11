import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  group('FsPath POSIX', () {
    const p = FsPath.posix;

    test('normalizes redundant slashes, dot, and double-dot segments', () {
      expect(p.normalize('/'), '/');
      expect(p.normalize('///storage//emulated/0/./Music/../Audio/'), '/storage/emulated/0/Audio');
      expect(p.normalize('/../../etc'), '/etc');
      expect(p.normalize('a/b/../c'), 'a/c');
      expect(p.normalize(''), '');
    });

    test('joins and computes parent and basename', () {
      expect(p.join('/storage/emulated/0', 'Music'), '/storage/emulated/0/Music');
      expect(p.join('/', 'Documents'), '/Documents');
      expect(p.join('/a', '/b/c'), '/b/c');
      expect(p.parent('/storage/emulated/0'), '/storage/emulated');
      expect(p.parent('/storage'), '/');
      expect(p.parent('/'), '/');
      expect(p.basename('/storage/emulated/0'), '0');
      expect(p.basename('/'), '/');
    });

    test('extracts lowercase extensions and ignores dotfiles', () {
      expect(p.extension('/music/Track.FLAC'), 'flac');
      expect(p.extension('/docs/archive.tar.gz'), 'gz');
      expect(p.extension('/home/.gitignore'), '');
      expect(p.extension('/home/README'), '');
      expect(p.extension('/'), '');
    });

    test('checks root, isWithin, and breadcrumbs', () {
      expect(p.isRoot('/'), isTrue);
      expect(p.isRoot('/music'), isFalse);
      expect(p.isWithin('/music/rock', '/music'), isTrue);
      expect(p.isWithin('/music', '/music'), isTrue);
      expect(p.isWithin('/music2', '/music'), isFalse);
      expect(p.isWithin('/any/dir', '/'), isTrue);

      final crumbs = p.breadcrumbs('/storage/emulated/0/Music/Jazz', rootPath: '/storage/emulated/0');
      expect(crumbs.map((c) => c.path), [
        '/storage/emulated/0',
        '/storage/emulated/0/Music',
        '/storage/emulated/0/Music/Jazz',
      ]);
      expect(crumbs.map((c) => c.label), ['0', 'Music', 'Jazz']);
    });
  });

  group('FsPath Windows', () {
    const w = FsPath.windows;

    test('normalizes drive roots, forward slashes, and UNC paths', () {
      expect(w.normalize('C:'), r'C:\');
      expect(w.normalize('c:/Users/Test/../Music/'), r'c:\Users\Music');
      expect(w.normalize(r'C:\..\..\Windows'), r'C:\Windows');
      expect(w.normalize(r'\\server\share\folder\..\docs'), r'\\server\share\docs');
      expect(w.normalize(r'\\server\share\'), r'\\server\share');
    });

    test('computes parent, basename, isWithin case-insensitively, and breadcrumbs', () {
      expect(w.parent(r'C:\Users\Music'), r'C:\Users');
      expect(w.parent(r'C:\Users'), r'C:\');
      expect(w.parent(r'C:\'), r'C:\');
      expect(w.basename(r'C:\'), 'C:');
      expect(w.isRoot(r'C:\'), isTrue);
      expect(w.isRoot(r'\\server\share'), isTrue);
      expect(w.isWithin(r'c:\users\music', r'C:\Users'), isTrue);
      expect(w.isWithin(r'C:\Users2', r'C:\Users'), isFalse);

      final crumbs = w.breadcrumbs(r'D:\Audio\FLAC', rootPath: r'D:\');
      expect(crumbs.map((c) => c.path), [r'D:\', r'D:\Audio', r'D:\Audio\FLAC']);
      expect(crumbs.map((c) => c.label), ['D:', 'Audio', 'FLAC']);
    });
  });
}
