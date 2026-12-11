import 'package:meta/meta.dart';

import 'fs_path.dart';

/// Semantic category of a browsable storage root.
enum FsRootKind {
  /// Root `/` of a POSIX filesystem.
  filesystem,

  /// Android primary internal shared storage (e.g. `/storage/emulated/0`).
  internalStorage,

  /// Removable or external storage volume (SD card, USB drive, `/Volumes/*`).
  externalStorage,

  /// Windows logical drive root (e.g. `C:\`, `D:\`).
  drive,

  /// User home directory.
  home,

  /// Application sandbox / documents directory.
  appStorage,

  /// Browser Origin Private File System (OPFS) virtual root (`/`).
  opfs,

  /// Caller-supplied custom root directory.
  custom,
}

/// Describes a top-level storage root users can switch between in the picker.
@immutable
class FsRoot {
  /// Normalized root directory path.
  final String path;

  /// Optional explicit label; when `null`, the UI resolves a localized label
  /// matching [kind].
  final String? label;

  /// Semantic category of this root.
  final FsRootKind kind;

  /// Path style used for paths under this root.
  final FsPathStyle pathStyle;

  /// Creates an [FsRoot].
  const FsRoot({
    required this.path,
    this.label,
    this.kind = FsRootKind.custom,
    this.pathStyle = FsPathStyle.posix,
  });

  /// Returns a copy of this root with the specified fields updated.
  FsRoot copyWith({
    String? path,
    String? label,
    FsRootKind? kind,
    FsPathStyle? pathStyle,
  }) {
    return FsRoot(
      path: path ?? this.path,
      label: label ?? this.label,
      kind: kind ?? this.kind,
      pathStyle: pathStyle ?? this.pathStyle,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsRoot &&
          runtimeType == other.runtimeType &&
          path == other.path &&
          label == other.label &&
          kind == other.kind &&
          pathStyle == other.pathStyle;

  @override
  int get hashCode => Object.hash(path, label, kind, pathStyle);

  @override
  String toString() =>
      'FsRoot(path: $path, label: $label, kind: ${kind.name}, pathStyle: ${pathStyle.name})';
}
