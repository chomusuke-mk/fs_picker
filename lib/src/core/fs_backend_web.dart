import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'fs_backend.dart';
import 'fs_entry.dart';
import 'fs_path.dart';
import 'fs_root.dart';

/// Creates the platform default [FsBackend] ([OpfsFsBackend] on Flutter Web).
FsBackend createDefaultFsBackend() => OpfsFsBackend();

/// Web implementation of [FsBackend] backed by the browser's Origin Private
/// File System (`navigator.storage.getDirectory()`).
///
/// When OPFS is unavailable (non-secure context, unsupported browser, disabled
/// storage, or missing directory iteration), [checkAvailability] reports
/// [FsAvailability.unsupported] so the picker renders an explanatory message on
/// screen instead of failing silently.
class OpfsFsBackend extends FsBackend {
  web.FileSystemDirectoryHandle? _rootHandle;
  FsAvailability? _cachedAvailability;

  /// Creates an [OpfsFsBackend].
  OpfsFsBackend();

  @override
  FsPathStyle get pathStyle => FsPathStyle.posix;

  @override
  bool get isVirtualOpfs => true;

  @override
  Future<FsAvailability> checkAvailability() async {
    if (_rootHandle != null) {
      return const FsAvailability.available();
    }
    if (_cachedAvailability != null && !_cachedAvailability!.isSupported) {
      return _cachedAvailability!;
    }

    try {
      if (!web.window.isSecureContext) {
        return _cachedAvailability = const FsAvailability.unsupported(
          reason:
              'Origin Private File System (OPFS) requires a secure HTTPS or localhost context.',
        );
      }

      final nav = web.window.navigator as JSObject;
      if (!nav.has('storage')) {
        return _cachedAvailability = const FsAvailability.unsupported(
          reason: 'navigator.storage is not supported by this browser.',
        );
      }

      final storage = web.window.navigator.storage;
      final storageJs = storage as JSObject;
      if (!storageJs.has('getDirectory')) {
        return _cachedAvailability = const FsAvailability.unsupported(
          reason:
              'Origin Private File System (OPFS) getDirectory() is not supported by this browser.',
        );
      }

      final root = await storage.getDirectory().toDart;
      final rootJs = root as JSObject;
      if (!rootJs.has('values') && !rootJs.has('entries')) {
        return _cachedAvailability = const FsAvailability.unsupported(
          reason:
              'OPFS directory iteration is not supported in this browser.',
        );
      }

      _rootHandle = root;
      return _cachedAvailability = const FsAvailability.available();
    } catch (e) {
      return _cachedAvailability = FsAvailability.unsupported(
        reason: e.toString(),
      );
    }
  }

  Future<web.FileSystemDirectoryHandle> _requireRoot() async {
    final availability = await checkAvailability();
    if (!availability.isSupported || _rootHandle == null) {
      throw FsAccessException(
        kind: FsAccessErrorKind.unsupported,
        message:
            availability.reason ??
            'Origin Private File System (OPFS) is unavailable in this browser.',
        path: '/',
      );
    }
    return _rootHandle!;
  }

  List<String> _segmentsFor(String path) {
    final normalized = pathHelper.normalize(path);
    if (normalized == '/' || normalized.isEmpty || normalized == '.') {
      return const [];
    }
    return normalized
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  Future<web.FileSystemDirectoryHandle> _resolveDirectoryHandle(
    String path, {
    bool createMissing = false,
  }) async {
    var current = await _requireRoot();
    final segments = _segmentsFor(path);
    for (final segment in segments) {
      try {
        current = await current
            .getDirectoryHandle(
              segment,
              web.FileSystemGetDirectoryOptions(create: createMissing),
            )
            .toDart;
      } catch (e) {
        throw _mapWebError(e, path);
      }
    }
    return current;
  }

  @override
  Future<List<FsRoot>> getRoots() async {
    await _requireRoot();
    return const [
      FsRoot(
        path: '/',
        kind: FsRootKind.opfs,
        pathStyle: FsPathStyle.posix,
      ),
    ];
  }

  @override
  Future<String?> getDefaultInitialDirectory() async => '/';

  @override
  Future<bool> directoryExists(String path) async {
    try {
      await _resolveDirectoryHandle(path);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FsEntry>> listDirectory(String path) async {
    final cleanPath = pathHelper.normalize(path);
    final dirHandle = await _resolveDirectoryHandle(cleanPath);
    final jsDir = dirHandle as JSObject;

    if (!jsDir.has('values')) {
      throw FsAccessException(
        kind: FsAccessErrorKind.unsupported,
        message: 'OPFS directory iteration (values()) is unavailable.',
        path: cleanPath,
      );
    }

    final entries = <FsEntry>[];
    try {
      final iterator = jsDir.callMethod<JSObject>('values'.toJS);
      while (true) {
        final nextPromise = iterator.callMethod<JSPromise<JSObject>>('next'.toJS);
        final nextResult = await nextPromise.toDart;
        final done = (nextResult['done'] as JSBoolean?)?.toDart ?? true;
        if (done) break;

        final handle = nextResult['value'] as web.FileSystemHandle?;
        if (handle == null) continue;

        final name = handle.name;
        if (name.isEmpty) continue;

        final childPath = pathHelper.join(
          cleanPath.isEmpty ? '/' : cleanPath,
          name,
        );

        if (handle.kind == 'directory') {
          entries.add(
            FsEntry(
              path: childPath,
              name: name,
              kind: FsEntryKind.directory,
              isHidden: name.startsWith('.'),
            ),
          );
        } else if (handle.kind == 'file') {
          int? size;
          DateTime? modifiedAt;
          try {
            final file = await (handle as web.FileSystemFileHandle)
                .getFile()
                .toDart;
            size = file.size;
            if (file.lastModified > 0) {
              modifiedAt = DateTime.fromMillisecondsSinceEpoch(
                file.lastModified,
              );
            }
          } catch (_) {}
          entries.add(
            FsEntry(
              path: childPath,
              name: name,
              kind: FsEntryKind.file,
              size: size,
              modifiedAt: modifiedAt,
              isHidden: name.startsWith('.'),
            ),
          );
        }
      }
    } on FsAccessException {
      rethrow;
    } catch (e) {
      throw _mapWebError(e, cleanPath);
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
    final parentHandle = await _resolveDirectoryHandle(cleanParent);
    final childPath = pathHelper.join(
      cleanParent.isEmpty ? '/' : cleanParent,
      trimmed,
    );
    try {
      await parentHandle
          .getDirectoryHandle(
            trimmed,
            web.FileSystemGetDirectoryOptions(create: true),
          )
          .toDart;
      return FsEntry(
        path: childPath,
        name: trimmed,
        kind: FsEntryKind.directory,
        isHidden: trimmed.startsWith('.'),
      );
    } catch (e) {
      throw _mapWebError(e, childPath);
    }
  }

  FsAccessException _mapWebError(Object error, String path) {
    final text = error.toString();
    final lower = text.toLowerCase();
    if (lower.contains('notfounderror') || lower.contains('not found')) {
      return FsAccessException(
        kind: FsAccessErrorKind.notFound,
        message: text,
        path: path,
        cause: error,
      );
    }
    if (lower.contains('notallowederror') ||
        lower.contains('securityerror')) {
      return FsAccessException(
        kind: FsAccessErrorKind.permissionDenied,
        message: text,
        path: path,
        cause: error,
      );
    }
    return FsAccessException(
      kind: FsAccessErrorKind.ioError,
      message: text,
      path: path,
      cause: error,
    );
  }
}
