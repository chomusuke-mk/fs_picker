import 'package:meta/meta.dart';

/// Path syntax flavor used by an [FsBackend] or [FsRoot].
enum FsPathStyle {
  /// Forward-slash `/` paths (Android, iOS, macOS, Linux, and Web OPFS).
  posix,

  /// Backslash `\` paths with drive letters or UNC shares (Windows).
  windows,
}

/// A single navigable segment produced by [FsPath.breadcrumbs].
@immutable
class FsBreadcrumbSegment {
  /// Normalized directory path represented by this breadcrumb segment.
  final String path;

  /// Human-readable display label for this segment.
  final String label;

  /// Creates an [FsBreadcrumbSegment] for [path] and [label].
  const FsBreadcrumbSegment({
    required this.path,
    required this.label,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsBreadcrumbSegment &&
          runtimeType == other.runtimeType &&
          path == other.path &&
          label == other.label;

  @override
  int get hashCode => Object.hash(path, label);

  @override
  String toString() => 'FsBreadcrumbSegment(path: $path, label: $label)';
}

/// Pure-Dart path manipulation utility supporting POSIX, OPFS, and Windows
/// (drive-letter and UNC) paths without external dependencies.
class FsPath {
  /// Path flavor handled by this helper.
  final FsPathStyle style;

  /// Creates an [FsPath] helper for [style].
  const FsPath(this.style);

  /// Shared POSIX / OPFS path helper.
  static const FsPath posix = FsPath(FsPathStyle.posix);

  /// Shared Windows path helper.
  static const FsPath windows = FsPath(FsPathStyle.windows);

  /// Native directory separator (`\` on Windows, `/` on POSIX/OPFS).
  String get separator => style == FsPathStyle.windows ? r'\' : '/';

  static final RegExp _windowsDrivePrefix = RegExp(r'^[a-zA-Z]:');

  /// Extracts the root prefix for [rawPath] (`'/'`, `'C:\'`, `'\\server\share'`,
  /// or `''` for relative paths), along with the remaining subpath.
  ({String root, String rest}) _splitRoot(String rawPath) {
    if (style == FsPathStyle.posix) {
      if (rawPath.startsWith('/')) {
        var i = 0;
        while (i < rawPath.length && rawPath.codeUnitAt(i) == 0x2F) {
          i++;
        }
        return (root: '/', rest: rawPath.substring(i));
      }
      return (root: '', rest: rawPath);
    }

    final slashed = rawPath.replaceAll('/', r'\');
    if (slashed.startsWith(r'\\')) {
      final parts = slashed
          .substring(2)
          .split(r'\')
          .where((s) => s.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        final root = '\\\\${parts[0]}\\${parts[1]}';
        final rest = parts.skip(2).join(r'\');
        return (root: root, rest: rest);
      }
      if (parts.length == 1) {
        return (root: '\\\\${parts[0]}', rest: '');
      }
      return (root: r'\\', rest: '');
    }

    if (_windowsDrivePrefix.hasMatch(slashed)) {
      final drive = slashed.substring(0, 2);
      var rest = slashed.substring(2);
      if (rest.startsWith(r'\')) {
        var i = 0;
        while (i < rest.length && rest.codeUnitAt(i) == 0x5C) {
          i++;
        }
        return (root: '$drive\\', rest: rest.substring(i));
      }
      // Bare drive letter (e.g. "C:") treated as drive root "C:\".
      return (root: '$drive\\', rest: rest);
    }

    if (slashed.startsWith(r'\')) {
      var i = 0;
      while (i < slashed.length && slashed.codeUnitAt(i) == 0x5C) {
        i++;
      }
      return (root: r'\', rest: slashed.substring(i));
    }

    return (root: '', rest: slashed);
  }

  /// Normalizes [path], collapsing duplicate separators and resolving `.` / `..`
  /// segments while preserving root boundaries.
  String normalize(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return '';

    final split = _splitRoot(trimmed);
    final rawSegments = split.rest.split(separator);
    final stack = <String>[];

    for (final seg in rawSegments) {
      if (seg.isEmpty || seg == '.') continue;
      if (seg == '..') {
        if (stack.isNotEmpty && stack.last != '..') {
          stack.removeLast();
        } else if (split.root.isEmpty) {
          stack.add('..');
        }
        continue;
      }
      stack.add(seg);
    }

    if (split.root.isNotEmpty) {
      if (stack.isEmpty) return split.root;
      if (split.root.endsWith(separator)) {
        return '${split.root}${stack.join(separator)}';
      }
      return '${split.root}$separator${stack.join(separator)}';
    }

    if (stack.isEmpty) return '.';
    return stack.join(separator);
  }

  /// Returns whether [path] starts at an explicit root prefix.
  bool isAbsolute(String path) => _splitRoot(path.trim()).root.isNotEmpty;

  /// Returns whether [path] is already a filesystem or drive root.
  bool isRoot(String path) {
    final normalized = normalize(path);
    if (normalized.isEmpty) return false;
    final split = _splitRoot(normalized);
    return split.root.isNotEmpty && split.rest.isEmpty;
  }

  /// Joins [base] and [child] and returns a normalized path.
  String join(String base, String child) {
    if (child.trim().isEmpty) return normalize(base);
    if (isAbsolute(child) || base.trim().isEmpty) {
      return normalize(child);
    }
    final cleanBase = normalize(base);
    if (cleanBase.endsWith(separator)) {
      return normalize('$cleanBase$child');
    }
    return normalize('$cleanBase$separator$child');
  }

  /// Returns the parent directory of [path], or [path] normalized when already
  /// at a root.
  String parent(String path) {
    final normalized = normalize(path);
    if (normalized.isEmpty) return '';
    final split = _splitRoot(normalized);
    if (split.rest.isEmpty) {
      return split.root.isNotEmpty ? split.root : normalized;
    }

    final idx = split.rest.lastIndexOf(separator);
    if (idx < 0) {
      return split.root.isNotEmpty ? split.root : '.';
    }
    final parentRest = split.rest.substring(0, idx);
    if (split.root.isEmpty) {
      return parentRest.isEmpty ? '.' : parentRest;
    }
    if (split.root.endsWith(separator)) {
      return '${split.root}$parentRest';
    }
    return '${split.root}$separator$parentRest';
  }

  /// Returns the final segment name of [path] (or the root label when [path]
  /// is a root).
  String basename(String path) {
    final normalized = normalize(path);
    if (normalized.isEmpty) return '';
    final split = _splitRoot(normalized);
    if (split.rest.isEmpty) {
      if (style == FsPathStyle.windows &&
          split.root.length == 3 &&
          split.root.endsWith(r':\')) {
        return split.root.substring(0, 2);
      }
      return split.root;
    }
    final idx = split.rest.lastIndexOf(separator);
    return idx < 0 ? split.rest : split.rest.substring(idx + 1);
  }

  /// Returns the lowercase extension of [path] without a leading `.`, or `''`
  /// when none exists (dotfiles such as `.gitignore` yield `''`).
  String extension(String path) {
    if (isRoot(path)) return '';
    final name = basename(path);
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  /// Normalizes casing for path equality/prefix checks on Windows while
  /// preserving exact casing on POSIX/OPFS.
  String _canonical(String normalizedPath) =>
      style == FsPathStyle.windows ? normalizedPath.toLowerCase() : normalizedPath;

  /// Returns whether [path] equals [root] or resides beneath [root].
  bool isWithin(String path, String root) {
    final normPath = normalize(path);
    final normRoot = normalize(root);
    if (normPath.isEmpty || normRoot.isEmpty) return false;

    final cPath = _canonical(normPath);
    final cRoot = _canonical(normRoot);
    if (cPath == cRoot) return true;

    if (cRoot.endsWith(separator)) {
      return cPath.startsWith(cRoot);
    }
    return cPath.startsWith('$cRoot$separator');
  }

  /// Builds ordered clickable [FsBreadcrumbSegment]s leading to [path],
  /// anchored at [rootPath] when provided and [path] resides within it.
  List<FsBreadcrumbSegment> breadcrumbs(String path, {String? rootPath}) {
    final normPath = normalize(path);
    if (normPath.isEmpty) return const [];

    String baseRoot;
    if (rootPath != null &&
        rootPath.trim().isNotEmpty &&
        isWithin(normPath, rootPath)) {
      baseRoot = normalize(rootPath);
    } else {
      final split = _splitRoot(normPath);
      baseRoot = split.root;
    }

    if (baseRoot.isEmpty) {
      final parts = normPath.split(separator).where((s) => s.isNotEmpty).toList();
      final segments = <FsBreadcrumbSegment>[];
      var acc = '';
      for (final part in parts) {
        acc = acc.isEmpty ? part : '$acc$separator$part';
        segments.add(FsBreadcrumbSegment(path: acc, label: part));
      }
      return segments;
    }

    final baseLabel = basename(baseRoot);
    final segments = <FsBreadcrumbSegment>[
      FsBreadcrumbSegment(
        path: baseRoot,
        label: baseLabel.isEmpty ? baseRoot : baseLabel,
      ),
    ];

    if (_canonical(normPath) == _canonical(baseRoot)) {
      return segments;
    }

    final prefixLen = baseRoot.endsWith(separator)
        ? baseRoot.length
        : baseRoot.length + separator.length;
    final tail = normPath.length > prefixLen
        ? normPath.substring(prefixLen)
        : '';
    if (tail.isEmpty) return segments;

    var current = baseRoot;
    for (final part in tail.split(separator)) {
      if (part.isEmpty) continue;
      current = join(current, part);
      segments.add(FsBreadcrumbSegment(path: current, label: part));
    }
    return segments;
  }
}
