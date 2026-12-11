import 'package:meta/meta.dart';

/// Kind of filesystem entry returned by an [FsBackend].
enum FsEntryKind {
  /// A directory / folder that can be navigated into or selected.
  directory,

  /// A regular file.
  file,

  /// Any other filesystem entity (e.g. FIFO, socket, or device node).
  other,
}

/// Immutable representation of a file, folder, or other entry returned when
/// listing a directory across native IO or browser OPFS.
@immutable
class FsEntry {
  /// Normalized full path of this entry.
  final String path;

  /// Display name (final path segment) of this entry.
  final String name;

  /// Entry classification.
  final FsEntryKind kind;

  /// Size in bytes when known (primarily for files), or `null`.
  final int? size;

  /// Last modification timestamp when known, or `null`.
  final DateTime? modifiedAt;

  /// Whether the entry is hidden (e.g. dotfile or system-hidden entry).
  final bool isHidden;

  /// Whether the entry is a symbolic link or shortcut.
  final bool isSymlink;

  /// Whether the entry appears readable to the current process/origin.
  final bool isReadable;

  /// Creates an [FsEntry].
  const FsEntry({
    required this.path,
    required this.name,
    required this.kind,
    this.size,
    this.modifiedAt,
    this.isHidden = false,
    this.isSymlink = false,
    this.isReadable = true,
  });

  /// Whether this entry is a directory.
  bool get isDirectory => kind == FsEntryKind.directory;

  /// Whether this entry is a regular file.
  bool get isFile => kind == FsEntryKind.file;

  /// Lowercase filename extension without a leading `.`, or `''` for
  /// directories and extensionless/dotfile names.
  String get extension {
    if (!isFile) return '';
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  /// Returns a copy of this entry with the specified fields replaced.
  FsEntry copyWith({
    String? path,
    String? name,
    FsEntryKind? kind,
    int? size,
    DateTime? modifiedAt,
    bool? isHidden,
    bool? isSymlink,
    bool? isReadable,
  }) {
    return FsEntry(
      path: path ?? this.path,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      size: size ?? this.size,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isHidden: isHidden ?? this.isHidden,
      isSymlink: isSymlink ?? this.isSymlink,
      isReadable: isReadable ?? this.isReadable,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsEntry &&
          runtimeType == other.runtimeType &&
          path == other.path &&
          name == other.name &&
          kind == other.kind &&
          size == other.size &&
          modifiedAt == other.modifiedAt &&
          isHidden == other.isHidden &&
          isSymlink == other.isSymlink &&
          isReadable == other.isReadable;

  @override
  int get hashCode => Object.hash(
    path,
    name,
    kind,
    size,
    modifiedAt,
    isHidden,
    isSymlink,
    isReadable,
  );

  @override
  String toString() =>
      'FsEntry(path: $path, name: $name, kind: ${kind.name}, size: $size)';
}
