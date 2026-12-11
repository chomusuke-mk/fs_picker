import 'dart:io';

import 'fs_backend.dart';
import 'fs_entry.dart';
import 'fs_path.dart';
import 'fs_root.dart';

/// Creates the platform default [FsBackend] (`IoFsBackend` on native `dart:io`
/// platforms).
FsBackend createDefaultFsBackend() => IoFsBackend();

/// Native `dart:io` implementation of [FsBackend] supporting Android, iOS,
/// Windows, macOS, and Linux.
class IoFsBackend extends FsBackend {
  /// Creates an [IoFsBackend].
  IoFsBackend();

  @override
  FsPathStyle get pathStyle =>
      Platform.isWindows ? FsPathStyle.windows : FsPathStyle.posix;

  @override
  Future<FsAvailability> checkAvailability() async =>
      const FsAvailability.available();

  @override
  Future<List<FsRoot>> getRoots() async {
    if (Platform.isWindows) {
      return _discoverWindowsRoots();
    }
    if (Platform.isAndroid) {
      return _discoverAndroidRoots();
    }
    if (Platform.isMacOS) {
      return _discoverMacOsRoots();
    }
    if (Platform.isLinux) {
      return _discoverLinuxRoots();
    }
    if (Platform.isIOS) {
      return _discoverIosRoots();
    }

    return [
      FsRoot(
        path: pathHelper.normalize(Directory.current.path),
        kind: FsRootKind.filesystem,
        pathStyle: pathStyle,
      ),
    ];
  }

  Future<List<FsRoot>> _discoverWindowsRoots() async {
    final letters = List<String>.generate(
      24,
      (index) => String.fromCharCode(67 + index), // C..Z
    );
    final checks = await Future.wait(
      letters.map((letter) async {
        final drivePath = '$letter:\\';
        try {
          final exists = await Directory(drivePath).exists();
          if (!exists) return null;
          return FsRoot(
            path: drivePath,
            label: '$letter:',
            kind: FsRootKind.drive,
            pathStyle: FsPathStyle.windows,
          );
        } catch (_) {
          return null;
        }
      }),
    );
    final roots = checks.whereType<FsRoot>().toList();
    if (roots.isEmpty) {
      roots.add(
        const FsRoot(
          path: r'C:\',
          label: 'C:',
          kind: FsRootKind.drive,
          pathStyle: FsPathStyle.windows,
        ),
      );
    }
    return roots;
  }

  Future<List<FsRoot>> _discoverAndroidRoots() async {
    final roots = <FsRoot>[];
    final seen = <String>{};

    Future<void> tryAddRoot(String rawPath, FsRootKind kind, {String? label}) async {
      final clean = pathHelper.normalize(rawPath);
      if (clean.isEmpty || !seen.add(clean)) return;
      try {
        if (await Directory(clean).exists()) {
          roots.add(
            FsRoot(
              path: clean,
              label: label,
              kind: kind,
              pathStyle: FsPathStyle.posix,
            ),
          );
        }
      } catch (_) {}
    }

    const defaultPrimary = '/storage/emulated/0';
    final envExt = Platform.environment['EXTERNAL_STORAGE'];
    await tryAddRoot(defaultPrimary, FsRootKind.internalStorage);
    if (envExt != null && envExt.trim().isNotEmpty) {
      await tryAddRoot(envExt, FsRootKind.internalStorage);
    }

    try {
      final storageDir = Directory('/storage');
      if (await storageDir.exists()) {
        await for (final entity in storageDir.list(followLinks: false)) {
          if (entity is! Directory) continue;
          final name = pathHelper.basename(entity.path);
          if (name == 'emulated' ||
              name == 'self' ||
              name == 'enc_emulated' ||
              name == 'knox-emulated') {
            continue;
          }
          // Verify directory is listable under scoped storage before exposing.
          try {
            await entity.list(followLinks: false).take(1).drain<void>();
            await tryAddRoot(
              entity.path,
              FsRootKind.externalStorage,
              label: name,
            );
          } catch (_) {}
        }
      }
    } catch (_) {}

    if (roots.isEmpty) {
      roots.add(
        FsRoot(
          path: pathHelper.normalize(Directory.current.path),
          kind: FsRootKind.appStorage,
          pathStyle: FsPathStyle.posix,
        ),
      );
    }
    return roots;
  }

  Future<List<FsRoot>> _discoverLinuxRoots() async {
    final roots = <FsRoot>[
      const FsRoot(
        path: '/',
        kind: FsRootKind.filesystem,
        pathStyle: FsPathStyle.posix,
      ),
    ];
    final seen = <String>{'/'};

    final home = Platform.environment['HOME'];
    if (home != null && home.trim().isNotEmpty) {
      final normHome = pathHelper.normalize(home);
      try {
        if (await Directory(normHome).exists() && seen.add(normHome)) {
          roots.add(
            FsRoot(
              path: normHome,
              kind: FsRootKind.home,
              pathStyle: FsPathStyle.posix,
            ),
          );
        }
      } catch (_) {}
    }

    final user = Platform.environment['USER'] ?? Platform.environment['LOGNAME'];
    if (user != null && user.isNotEmpty) {
      for (final mountParent in ['/media/$user', '/run/media/$user']) {
        try {
          final parentDir = Directory(mountParent);
          if (!await parentDir.exists()) continue;
          await for (final entity in parentDir.list(followLinks: false)) {
            if (entity is Directory) {
              final clean = pathHelper.normalize(entity.path);
              if (seen.add(clean)) {
                roots.add(
                  FsRoot(
                    path: clean,
                    label: pathHelper.basename(clean),
                    kind: FsRootKind.externalStorage,
                    pathStyle: FsPathStyle.posix,
                  ),
                );
              }
            }
          }
        } catch (_) {}
      }
    }
    return roots;
  }

  Future<List<FsRoot>> _discoverMacOsRoots() async {
    final roots = <FsRoot>[
      const FsRoot(
        path: '/',
        kind: FsRootKind.filesystem,
        pathStyle: FsPathStyle.posix,
      ),
    ];
    final seen = <String>{'/'};

    final home = Platform.environment['HOME'];
    if (home != null && home.trim().isNotEmpty) {
      final normHome = pathHelper.normalize(home);
      try {
        if (await Directory(normHome).exists() && seen.add(normHome)) {
          roots.add(
            FsRoot(
              path: normHome,
              kind: FsRootKind.home,
              pathStyle: FsPathStyle.posix,
            ),
          );
        }
      } catch (_) {}
    }

    try {
      final volumes = Directory('/Volumes');
      if (await volumes.exists()) {
        await for (final entity in volumes.list(followLinks: false)) {
          final clean = pathHelper.normalize(entity.path);
          if (seen.add(clean)) {
            try {
              final type = await FileSystemEntity.type(clean, followLinks: true);
              if (type == FileSystemEntityType.directory) {
                roots.add(
                  FsRoot(
                    path: clean,
                    label: pathHelper.basename(clean),
                    kind: FsRootKind.externalStorage,
                    pathStyle: FsPathStyle.posix,
                  ),
                );
              }
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    return roots;
  }

  Future<List<FsRoot>> _discoverIosRoots() async {
    final home = Platform.environment['HOME'] ?? Directory.current.path;
    final cleanHome = pathHelper.normalize(home);
    final docs = pathHelper.join(cleanHome, 'Documents');
    final roots = <FsRoot>[];
    try {
      if (await Directory(docs).exists()) {
        roots.add(
          FsRoot(
            path: docs,
            kind: FsRootKind.appStorage,
            pathStyle: FsPathStyle.posix,
          ),
        );
      }
    } catch (_) {}
    if (roots.isEmpty) {
      roots.add(
        FsRoot(
          path: cleanHome,
          kind: FsRootKind.appStorage,
          pathStyle: FsPathStyle.posix,
        ),
      );
    }
    return roots;
  }

  @override
  Future<String?> getDefaultInitialDirectory() async {
    if (Platform.isWindows) {
      final profile = Platform.environment['USERPROFILE'];
      if (profile != null && profile.trim().isNotEmpty) {
        final clean = pathHelper.normalize(profile);
        try {
          if (await Directory(clean).exists()) return clean;
        } catch (_) {}
      }
      return null;
    }

    if (Platform.isAndroid) {
      const primary = '/storage/emulated/0';
      try {
        if (await Directory(primary).exists()) return primary;
      } catch (_) {}
      return null;
    }

    if (Platform.isIOS) {
      final home = Platform.environment['HOME'];
      if (home != null && home.trim().isNotEmpty) {
        final docs = pathHelper.join(home, 'Documents');
        try {
          if (await Directory(docs).exists()) return docs;
        } catch (_) {}
        try {
          if (await Directory(home).exists()) return pathHelper.normalize(home);
        } catch (_) {}
      }
      return null;
    }

    final home = Platform.environment['HOME'];
    if (home != null && home.trim().isNotEmpty) {
      final clean = pathHelper.normalize(home);
      try {
        if (await Directory(clean).exists()) return clean;
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<bool> directoryExists(String path) async {
    try {
      return await Directory(pathHelper.normalize(path)).exists();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FsEntry>> listDirectory(String path) async {
    final cleanPath = pathHelper.normalize(path);
    final dir = Directory(cleanPath);

    try {
      if (!await dir.exists()) {
        throw FsAccessException(
          kind: FsAccessErrorKind.notFound,
          message: 'Directory does not exist: $cleanPath',
          path: cleanPath,
        );
      }
    } on FsAccessException {
      rethrow;
    } catch (e) {
      throw _mapException(e, cleanPath);
    }

    final entries = <FsEntry>[];
    try {
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        final entryPath = pathHelper.normalize(entity.path);
        final name = pathHelper.basename(entryPath);
        if (name.isEmpty) continue;

        final isSymlink = entity is Link;
        var kind = FsEntryKind.other;
        if (entity is Directory) {
          kind = FsEntryKind.directory;
        } else if (entity is File) {
          kind = FsEntryKind.file;
        } else if (isSymlink) {
          try {
            final resolvedType = await FileSystemEntity.type(
              entity.path,
              followLinks: true,
            );
            if (resolvedType == FileSystemEntityType.directory) {
              kind = FsEntryKind.directory;
            } else if (resolvedType == FileSystemEntityType.file) {
              kind = FsEntryKind.file;
            }
          } catch (_) {
            // Keep kind as other for broken/unreadable symlinks.
          }
        }

        int? size;
        DateTime? modifiedAt;
        var isReadable = true;
        try {
          final stat = await entity.stat();
          if (kind == FsEntryKind.file && stat.size >= 0) {
            size = stat.size;
          }
          modifiedAt = stat.modified;
        } on FileSystemException catch (e) {
          if (_isPermissionError(e)) {
            isReadable = false;
          }
        } catch (_) {}

        entries.add(
          FsEntry(
            path: entryPath,
            name: name,
            kind: kind,
            size: size,
            modifiedAt: modifiedAt,
            isHidden: _isHiddenName(name),
            isSymlink: isSymlink,
            isReadable: isReadable,
          ),
        );
      }
    } on FsAccessException {
      rethrow;
    } catch (e) {
      throw _mapException(e, cleanPath);
    }

    return entries;
  }

  @override
  Future<FsEntry> createDirectory(String parentPath, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty ||
        trimmed == '.' ||
        trimmed == '..' ||
        trimmed.contains('/') ||
        trimmed.contains(r'\') ||
        trimmed.codeUnits.contains(0)) {
      throw FsAccessException(
        kind: FsAccessErrorKind.ioError,
        message: 'Invalid folder name: "$name"',
        path: parentPath,
      );
    }

    final cleanParent = pathHelper.normalize(parentPath);
    final targetPath = pathHelper.join(cleanParent, trimmed);
    try {
      final created = await Directory(targetPath).create(recursive: false);
      final stat = await created.stat();
      return FsEntry(
        path: pathHelper.normalize(created.path),
        name: trimmed,
        kind: FsEntryKind.directory,
        modifiedAt: stat.modified,
        isHidden: _isHiddenName(trimmed),
      );
    } catch (e) {
      throw _mapException(e, targetPath);
    }
  }

  bool _isHiddenName(String name) {
    if (name.startsWith('.')) return true;
    if (Platform.isWindows) {
      if (name.startsWith(r'$')) return true;
      final lower = name.toLowerCase();
      if (lower == 'system volume information' ||
          lower == r'$recycle.bin' ||
          lower == 'pagefile.sys' ||
          lower == 'hiberfil.sys' ||
          lower == 'swapfile.sys') {
        return true;
      }
    }
    return false;
  }

  bool _isPermissionError(FileSystemException e) {
    final code = e.osError?.errorCode;
    // POSIX EACCES=13, EPERM=1; Windows ERROR_ACCESS_DENIED=5, SHARING_VIOLATION=32.
    if (code == 13 || code == 1 || code == 5) return true;
    final msg = e.message.toLowerCase();
    return msg.contains('permission denied') || msg.contains('access is denied');
  }

  FsAccessException _mapException(Object error, String path) {
    if (error is PathAccessException) {
      return FsAccessException(
        kind: FsAccessErrorKind.permissionDenied,
        message: error.message,
        path: path,
        cause: error,
      );
    }
    if (error is PathNotFoundException) {
      return FsAccessException(
        kind: FsAccessErrorKind.notFound,
        message: error.message,
        path: path,
        cause: error,
      );
    }
    if (error is FileSystemException) {
      if (_isPermissionError(error)) {
        return FsAccessException(
          kind: FsAccessErrorKind.permissionDenied,
          message: error.osError?.message ?? error.message,
          path: path,
          cause: error,
        );
      }
      final code = error.osError?.errorCode;
      if (code == 2 || code == 3) {
        return FsAccessException(
          kind: FsAccessErrorKind.notFound,
          message: error.osError?.message ?? error.message,
          path: path,
          cause: error,
        );
      }
      return FsAccessException(
        kind: FsAccessErrorKind.ioError,
        message: error.osError?.message ?? error.message,
        path: path,
        cause: error,
      );
    }
    return FsAccessException(
      kind: FsAccessErrorKind.ioError,
      message: error.toString(),
      path: path,
      cause: error,
    );
  }
}
