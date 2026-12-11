import 'package:meta/meta.dart';

import 'fs_entry.dart';
import 'fs_path.dart';
import 'fs_root.dart';

/// Broad error classification emitted by [FsBackend] operations.
enum FsAccessErrorKind {
  /// The platform or current context does not support filesystem browsing
  /// (for instance, Web browsers where OPFS is unavailable or restricted).
  unsupported,

  /// The operating system or user origin denied access to the requested path.
  permissionDenied,

  /// The requested directory or parent path does not exist.
  notFound,

  /// Any other unexpected I/O or validation error.
  ioError,
}

/// Exception thrown by [FsBackend] implementations when browsing or mutating
/// directories fails.
class FsAccessException implements Exception {
  /// Classification of the failure.
  final FsAccessErrorKind kind;

  /// Diagnostic error message.
  final String message;

  /// Path associated with the failure, when available.
  final String? path;

  /// Underlying platform exception or error object, when available.
  final Object? cause;

  /// Creates an [FsAccessException].
  const FsAccessException({
    required this.kind,
    required this.message,
    this.path,
    this.cause,
  });

  @override
  String toString() =>
      'FsAccessException(kind: ${kind.name}, path: $path, message: $message)';
}

/// Result returned by [FsBackend.checkAvailability].
@immutable
class FsAvailability {
  /// Whether the backend can browse filesystem entries in the current runtime.
  final bool isSupported;

  /// Optional human-readable explanation when [isSupported] is `false`.
  final String? reason;

  /// Indicates the backend is available and ready for use.
  const FsAvailability.available()
    : isSupported = true,
      reason = null;

  /// Indicates the backend cannot operate in the current environment.
  const FsAvailability.unsupported({this.reason}) : isSupported = false;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsAvailability &&
          runtimeType == other.runtimeType &&
          isSupported == other.isSupported &&
          reason == other.reason;

  @override
  int get hashCode => Object.hash(isSupported, reason);

  @override
  String toString() =>
      'FsAvailability(isSupported: $isSupported, reason: $reason)';
}

/// Abstract filesystem storage provider consumed by `FsPickerController`.
///
/// Built-in implementations exist for `dart:io` ([IoFsBackend]), browser OPFS
/// ([OpfsFsBackend]), and in-memory testing/previews ([MemoryFsBackend]).
abstract class FsBackend {
  /// Path syntax used by this backend.
  FsPathStyle get pathStyle;

  /// Whether this backend exposes a browser Origin Private File System (OPFS)
  /// tree rather than the host OS filesystem.
  bool get isVirtualOpfs => false;

  /// Path helper matching [pathStyle].
  FsPath get pathHelper => FsPath(pathStyle);

  /// Probes whether filesystem browsing is supported in the current runtime.
  Future<FsAvailability> checkAvailability();

  /// Discovers browsable top-level roots (drives, internal/external storage,
  /// POSIX `/`, or OPFS `/`).
  Future<List<FsRoot>> getRoots();

  /// Resolves the preferred starting directory when `initialDirectory` is not
  /// explicitly supplied, or `null` to start at the first root.
  Future<String?> getDefaultInitialDirectory();

  /// Lists immediate children of [path].
  ///
  /// Throws [FsAccessException] when [path] is unsupported, denied, missing,
  /// or cannot be read.
  Future<List<FsEntry>> listDirectory(String path);

  /// Returns whether a readable directory exists at [path].
  Future<bool> directoryExists(String path);

  /// Creates a new subdirectory named [name] inside [parentPath].
  ///
  /// Throws [FsAccessException] if [name] is invalid or creation fails.
  Future<FsEntry> createDirectory(String parentPath, String name);
}
