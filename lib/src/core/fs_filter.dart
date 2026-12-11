import 'package:meta/meta.dart';

import 'fs_entry.dart';
import 'fs_picker_mode.dart';

/// High-level media or document category preset for [FsFilter].
enum FsFileType {
  /// Matches any file unless [FsFilter.allowedExtensions] is specified.
  any,

  /// Common audio file extensions (`mp3`, `flac`, `wav`, `ogg`, `opus`, etc.).
  audio,

  /// Common video container extensions (`mp4`, `mkv`, `webm`, `mov`, etc.).
  video,

  /// Common raster and vector image extensions (`png`, `jpg`, `webp`, etc.).
  image,

  /// Common document and text extensions (`pdf`, `txt`, `md`, `json`, etc.).
  document,

  /// Common archive and disk image extensions (`zip`, `tar`, `7z`, `rar`, etc.).
  archive,

  /// Matches only extensions provided in [FsFilter.allowedExtensions].
  custom;

  /// Default lowercase extensions associated with this category preset,
  /// without leading dots. Empty for [any] and [custom].
  Set<String> get extensions => switch (this) {
    FsFileType.any => const {},
    FsFileType.audio => const {
      'mp3',
      'flac',
      'wav',
      'aac',
      'm4a',
      'ogg',
      'oga',
      'opus',
      'wma',
      'aiff',
      'aif',
      'alac',
      'wv',
      'ape',
      'mpc',
      'mka',
      'dsf',
      'dff',
      'mid',
      'midi',
    },
    FsFileType.video => const {
      'mp4',
      'mkv',
      'webm',
      'avi',
      'mov',
      'wmv',
      'flv',
      'm4v',
      'mpeg',
      'mpg',
      'ts',
      'm2ts',
      '3gp',
      'ogv',
    },
    FsFileType.image => const {
      'jpg',
      'jpeg',
      'png',
      'gif',
      'webp',
      'bmp',
      'svg',
      'ico',
      'tiff',
      'tif',
      'heic',
      'heif',
      'avif',
      'jxl',
    },
    FsFileType.document => const {
      'pdf',
      'txt',
      'md',
      'markdown',
      'csv',
      'tsv',
      'json',
      'jsonc',
      'xml',
      'yaml',
      'yml',
      'doc',
      'docx',
      'odt',
      'rtf',
      'xls',
      'xlsx',
      'ods',
      'ppt',
      'pptx',
      'odp',
      'epub',
    },
    FsFileType.archive => const {
      'zip',
      'tar',
      'gz',
      'tgz',
      'bz2',
      'xz',
      '7z',
      'rar',
      'zst',
      'iso',
    },
    FsFileType.custom => const {},
  };
}

/// Optional custom predicate evaluated against candidate [FsEntry] objects.
typedef FsEntryPredicate = bool Function(FsEntry entry);

/// Declarative visibility and selectability filter applied to directory
/// listings inside `fs_picker`.
@immutable
class FsFilter {
  /// High-level file category preset.
  final FsFileType fileType;

  /// Optional explicit extension allowlist (leading `.` and case are ignored).
  final Set<String>? allowedExtensions;

  /// Whether hidden entries (e.g. dotfiles) should be displayed.
  final bool showHidden;

  /// Whether files failing extension/type checks remain visible (dimmed and
  /// non-selectable) instead of being hidden.
  final bool showNonMatchingFiles;

  /// Whether files should still be listed for visual context when picking a
  /// folder (`FsPickerMode.folder`).
  final bool showFilesInFolderMode;

  /// Case-insensitive substring filter applied to entry names.
  final String searchQuery;

  /// Optional extra predicate evaluated on regular file entries.
  final FsEntryPredicate? predicate;

  /// Creates an [FsFilter].
  const FsFilter({
    this.fileType = FsFileType.any,
    this.allowedExtensions,
    this.showHidden = false,
    this.showNonMatchingFiles = false,
    this.showFilesInFolderMode = true,
    this.searchQuery = '',
    this.predicate,
  });

  static Set<String> _normalizeExtensions(Iterable<String> raw) {
    final result = <String>{};
    for (final ext in raw) {
      final clean = ext.trim().toLowerCase();
      if (clean.isEmpty) continue;
      result.add(clean.startsWith('.') ? clean.substring(1) : clean);
    }
    return result;
  }

  /// Effective normalized lowercase extension set without leading dots, or
  /// `null` when all extensions are permitted.
  Set<String>? get effectiveExtensions {
    final custom = allowedExtensions;
    final normalizedCustom = custom == null ? null : _normalizeExtensions(custom);

    if (fileType == FsFileType.any) {
      if (normalizedCustom == null || normalizedCustom.isEmpty) {
        return null;
      }
      return normalizedCustom;
    }
    if (fileType == FsFileType.custom) {
      return normalizedCustom ?? const <String>{};
    }

    if (normalizedCustom == null || normalizedCustom.isEmpty) {
      return fileType.extensions;
    }
    return <String>{...fileType.extensions, ...normalizedCustom};
  }

  /// Returns whether regular file [entry] satisfies [fileType],
  /// [allowedExtensions], and [predicate]. Always returns `false` for
  /// non-file entries.
  bool matchesFileType(FsEntry entry) {
    if (!entry.isFile) return false;
    final allowed = effectiveExtensions;
    if (allowed != null && !allowed.contains(entry.extension)) {
      return false;
    }
    if (predicate != null && !predicate!(entry)) {
      return false;
    }
    return true;
  }

  /// Returns whether [entry] should be rendered in the directory list for
  /// [mode].
  bool isVisible(
    FsEntry entry, {
    required FsPickerMode mode,
  }) {
    if (!showHidden && entry.isHidden) return false;

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty && !entry.name.toLowerCase().contains(query)) {
      return false;
    }

    if (entry.isDirectory) return true;
    if (!entry.isFile) return false;

    if (mode == FsPickerMode.folder && !showFilesInFolderMode) {
      return false;
    }

    if (showNonMatchingFiles) return true;
    return matchesFileType(entry);
  }

  /// Returns whether [entry] can be selected by the user under [mode].
  bool isSelectable(
    FsEntry entry, {
    required FsPickerMode mode,
  }) {
    switch (mode) {
      case FsPickerMode.folder:
        return entry.isDirectory;
      case FsPickerMode.file:
        return entry.isFile && matchesFileType(entry);
      case FsPickerMode.any:
        return entry.isDirectory || (entry.isFile && matchesFileType(entry));
    }
  }

  /// Returns a copy of this filter with the specified fields updated.
  FsFilter copyWith({
    FsFileType? fileType,
    Set<String>? allowedExtensions,
    bool clearAllowedExtensions = false,
    bool? showHidden,
    bool? showNonMatchingFiles,
    bool? showFilesInFolderMode,
    String? searchQuery,
    FsEntryPredicate? predicate,
    bool clearPredicate = false,
  }) {
    return FsFilter(
      fileType: fileType ?? this.fileType,
      allowedExtensions: clearAllowedExtensions
          ? null
          : (allowedExtensions ?? this.allowedExtensions),
      showHidden: showHidden ?? this.showHidden,
      showNonMatchingFiles: showNonMatchingFiles ?? this.showNonMatchingFiles,
      showFilesInFolderMode:
          showFilesInFolderMode ?? this.showFilesInFolderMode,
      searchQuery: searchQuery ?? this.searchQuery,
      predicate: clearPredicate ? null : (predicate ?? this.predicate),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FsFilter || runtimeType != other.runtimeType) return false;
    return fileType == other.fileType &&
        _setEquals(allowedExtensions, other.allowedExtensions) &&
        showHidden == other.showHidden &&
        showNonMatchingFiles == other.showNonMatchingFiles &&
        showFilesInFolderMode == other.showFilesInFolderMode &&
        searchQuery == other.searchQuery &&
        predicate == other.predicate;
  }

  static bool _setEquals(Set<String>? a, Set<String>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    return a.containsAll(b);
  }

  @override
  int get hashCode => Object.hash(
    fileType,
    allowedExtensions == null ? null : Object.hashAllUnordered(allowedExtensions!),
    showHidden,
    showNonMatchingFiles,
    showFilesInFolderMode,
    searchQuery,
    predicate,
  );
}
