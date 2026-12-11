import 'fs_backend.dart';
import 'fs_entry.dart';
import 'fs_path.dart';
import 'fs_root.dart';

/// Descriptor of an in-memory file or folder seed passed to [MemoryFsBackend].
class MemoryFsNode {
  /// Entry path (normalized according to the backend's [FsPathStyle]).
  final String path;

  /// Whether this node represents a directory rather than a regular file.
  final bool isDirectory;

  /// Optional byte size for file entries.
  final int? size;

  /// Optional last modification timestamp.
  final DateTime? modifiedAt;

  /// Whether this entry should be marked as hidden (defaults to leading `.`).
  final bool? isHidden;

  /// Whether this entry simulates a symbolic link.
  final bool isSymlink;

  /// Creates an in-memory directory seed.
  const MemoryFsNode.directory(
    this.path, {
    this.modifiedAt,
    this.isHidden,
    this.isSymlink = false,
  }) : isDirectory = true,
       size = null;

  /// Creates an in-memory file seed.
  const MemoryFsNode.file(
    this.path, {
    this.size = 1024,
    this.modifiedAt,
    this.isHidden,
    this.isSymlink = false,
  }) : isDirectory = false;
}

/// Deterministic in-memory [FsBackend] for unit tests, widget tests, and
/// interactive UI previews (including simulated Web OPFS and error states).
class MemoryFsBackend extends FsBackend {
  @override
  final FsPathStyle pathStyle;

  @override
  final bool isVirtualOpfs;

  final List<FsRoot> _roots;

  /// Optional starting directory returned by [getDefaultInitialDirectory].
  final String? defaultInitialDirectory;

  /// Availability snapshot reported by [checkAvailability].
  final FsAvailability availability;

  final Set<String> _deniedPaths;
  final Map<String, MemoryFsNode> _nodes = <String, MemoryFsNode>{};

  /// Creates an in-memory filesystem backend populated with [nodes] and
  /// [roots].
  MemoryFsBackend({
    this.pathStyle = FsPathStyle.posix,
    this.isVirtualOpfs = false,
    List<FsRoot>? roots,
    this.defaultInitialDirectory,
    Iterable<MemoryFsNode> nodes = const [],
    Iterable<String> deniedPaths = const [],
    this.availability = const FsAvailability.available(),
  }) : _roots = List<FsRoot>.unmodifiable(
         roots ??
             [
               FsRoot(
                 path: pathStyle == FsPathStyle.windows ? r'C:\' : '/',
                 kind: isVirtualOpfs
                     ? FsRootKind.opfs
                     : (pathStyle == FsPathStyle.windows
                           ? FsRootKind.drive
                           : FsRootKind.filesystem),
                 pathStyle: pathStyle,
               ),
             ],
       ),
       _deniedPaths = {
         for (final p in deniedPaths)
           FsPath(pathStyle).normalize(p),
       } {
    for (final root in _roots) {
      final normRoot = pathHelper.normalize(root.path);
      _nodes.putIfAbsent(
        normRoot,
        () => MemoryFsNode.directory(normRoot),
      );
    }
    for (final node in nodes) {
      _insertNode(node);
    }
  }

  /// Convenience factory simulating a browser where OPFS is unsupported or
  /// restricted, causing [checkAvailability] to return
  /// [FsAvailability.unsupported].
  factory MemoryFsBackend.unsupported({
    String? reason,
    bool isVirtualOpfs = true,
  }) {
    return MemoryFsBackend(
      isVirtualOpfs: isVirtualOpfs,
      availability: FsAvailability.unsupported(reason: reason),
    );
  }

  void _insertNode(MemoryFsNode node) {
    final norm = pathHelper.normalize(node.path);
    _nodes[norm] = node.isDirectory
        ? MemoryFsNode.directory(
            norm,
            modifiedAt: node.modifiedAt,
            isHidden: node.isHidden,
            isSymlink: node.isSymlink,
          )
        : MemoryFsNode.file(
            norm,
            size: node.size,
            modifiedAt: node.modifiedAt,
            isHidden: node.isHidden,
            isSymlink: node.isSymlink,
          );

    // Ensure intermediate ancestor directories exist.
    var current = norm;
    while (!pathHelper.isRoot(current)) {
      final parent = pathHelper.parent(current);
      if (parent.isEmpty || parent == current) break;
      _nodes.putIfAbsent(parent, () => MemoryFsNode.directory(parent));
      current = parent;
    }
  }

  bool _isDenied(String normalizedPath) {
    final needle = pathStyle == FsPathStyle.windows
        ? normalizedPath.toLowerCase()
        : normalizedPath;
    for (final denied in _deniedPaths) {
      final candidate = pathStyle == FsPathStyle.windows
          ? denied.toLowerCase()
          : denied;
      if (needle == candidate) return true;
    }
    return false;
  }

  MemoryFsNode? _findNode(String normalizedPath) {
    if (pathStyle != FsPathStyle.windows) {
      return _nodes[normalizedPath];
    }
    final lower = normalizedPath.toLowerCase();
    for (final entry in _nodes.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }

  @override
  Future<FsAvailability> checkAvailability() async => availability;

  @override
  Future<List<FsRoot>> getRoots() async {
    if (!availability.isSupported) {
      throw FsAccessException(
        kind: FsAccessErrorKind.unsupported,
        message: availability.reason ?? 'Filesystem unavailable.',
      );
    }
    return _roots;
  }

  @override
  Future<String?> getDefaultInitialDirectory() async =>
      defaultInitialDirectory == null
      ? null
      : pathHelper.normalize(defaultInitialDirectory!);

  @override
  Future<bool> directoryExists(String path) async {
    if (!availability.isSupported) return false;
    final norm = pathHelper.normalize(path);
    final node = _findNode(norm);
    return node != null && node.isDirectory;
  }

  @override
  Future<List<FsEntry>> listDirectory(String path) async {
    if (!availability.isSupported) {
      throw FsAccessException(
        kind: FsAccessErrorKind.unsupported,
        message: availability.reason ?? 'Filesystem unavailable.',
        path: path,
      );
    }
    final norm = pathHelper.normalize(path);
    if (_isDenied(norm)) {
      throw FsAccessException(
        kind: FsAccessErrorKind.permissionDenied,
        message: 'Permission denied: $norm',
        path: norm,
      );
    }

    final dirNode = _findNode(norm);
    if (dirNode == null || !dirNode.isDirectory) {
      throw FsAccessException(
        kind: FsAccessErrorKind.notFound,
        message: 'Directory not found: $norm',
        path: norm,
      );
    }

    final results = <FsEntry>[];
    for (final node in _nodes.values) {
      final nodePath = node.path;
      if (_canonicalEquals(nodePath, norm)) continue;
      final parent = pathHelper.parent(nodePath);
      if (!_canonicalEquals(parent, norm)) continue;

      final name = pathHelper.basename(nodePath);
      results.add(
        FsEntry(
          path: nodePath,
          name: name,
          kind: node.isDirectory ? FsEntryKind.directory : FsEntryKind.file,
          size: node.size,
          modifiedAt: node.modifiedAt,
          isHidden: node.isHidden ?? name.startsWith('.'),
          isSymlink: node.isSymlink,
        ),
      );
    }
    return results;
  }

  @override
  Future<FsEntry> createDirectory(String parentPath, String name) async {
    if (!availability.isSupported) {
      throw FsAccessException(
        kind: FsAccessErrorKind.unsupported,
        message: availability.reason ?? 'Filesystem unavailable.',
        path: parentPath,
      );
    }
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

    final normParent = pathHelper.normalize(parentPath);
    if (_isDenied(normParent)) {
      throw FsAccessException(
        kind: FsAccessErrorKind.permissionDenied,
        message: 'Permission denied: $normParent',
        path: normParent,
      );
    }
    final parentNode = _findNode(normParent);
    if (parentNode == null || !parentNode.isDirectory) {
      throw FsAccessException(
        kind: FsAccessErrorKind.notFound,
        message: 'Parent directory not found: $normParent',
        path: normParent,
      );
    }

    final targetPath = pathHelper.join(normParent, trimmed);
    if (_findNode(targetPath) != null) {
      throw FsAccessException(
        kind: FsAccessErrorKind.ioError,
        message: 'Directory already exists: $targetPath',
        path: targetPath,
      );
    }

    final now = DateTime.now();
    _insertNode(MemoryFsNode.directory(targetPath, modifiedAt: now));
    return FsEntry(
      path: targetPath,
      name: trimmed,
      kind: FsEntryKind.directory,
      modifiedAt: now,
      isHidden: trimmed.startsWith('.'),
    );
  }

  bool _canonicalEquals(String a, String b) {
    if (pathStyle == FsPathStyle.windows) {
      return a.toLowerCase() == b.toLowerCase();
    }
    return a == b;
  }
}
