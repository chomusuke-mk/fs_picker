import 'package:flutter/foundation.dart';

import '../core/fs_backend.dart';
import '../core/fs_backend_platform.dart';
import '../core/fs_entry.dart';
import '../core/fs_filter.dart';
import '../core/fs_path.dart';
import '../core/fs_picker_mode.dart';
import '../core/fs_root.dart';
import '../core/fs_sort.dart';
import 'fs_picker_config.dart';

/// Reactive controller driving navigation, filtering, sorting, selection,
/// folder creation, and availability error handling for `FsPickerView`.
class FsPickerController extends ChangeNotifier {
  static const int _maxHistoryEntries = 200;

  final FsBackend _backend;
  final FsPickerConfig _config;
  final FsFilter _initialFilter;

  FsAvailability _availability = const FsAvailability.available();
  List<FsRoot> _roots = const [];
  FsRoot? _activeRoot;
  String _currentPath = '';
  final List<String> _history = <String>[];
  int _historyIndex = -1;
  List<FsEntry> _rawEntries = const [];
  List<FsEntry> _visibleEntries = const [];
  final Set<String> _selectedPaths = <String>{};
  bool _isLoading = true;
  bool _isCreatingFolder = false;
  FsAccessException? _error;
  late FsFilter _filter;
  late FsSortConfig _sortConfig;
  int _requestId = 0;
  bool _disposed = false;

  /// Creates an [FsPickerController] backed by [backend] (defaults to the
  /// platform [FsBackend]) and [config].
  FsPickerController({
    FsBackend? backend,
    FsPickerConfig config = const FsPickerConfig(),
  }) : _backend = backend ?? createDefaultFsBackend(),
       _config = config,
       _initialFilter = config.filter {
    _filter = config.filter;
    _sortConfig = config.initialSort;
  }

  /// Active picker configuration.
  FsPickerConfig get config => _config;

  /// Underlying filesystem backend.
  FsBackend get backend => _backend;

  /// Path helper matching the active root or backend path style.
  FsPath get pathHelper => FsPath(_activeRoot?.pathStyle ?? _backend.pathStyle);

  /// Latest runtime availability status (used to surface Web OPFS errors).
  FsAvailability get availability => _availability;

  /// Available top-level storage roots.
  List<FsRoot> get roots => _roots;

  /// Currently active storage root, when known.
  FsRoot? get activeRoot => _activeRoot;

  /// Normalized path of the currently displayed directory.
  String get currentPath => _currentPath;

  /// Chronological session history of visited directories.
  List<String> get history => List<String>.unmodifiable(_history);

  /// Active cursor index inside [history], or `-1` before initialization.
  int get historyIndex => _historyIndex;

  /// Whether navigating backward in session history is currently possible.
  bool get canGoBack => _availability.isSupported && _historyIndex > 0;

  /// Whether navigating forward in session history is currently possible.
  bool get canGoForward =>
      _availability.isSupported &&
      _historyIndex >= 0 &&
      _historyIndex < _history.length - 1;

  /// Unfiltered raw entries of [currentPath].
  List<FsEntry> get rawEntries => _rawEntries;

  /// Filtered and sorted entries currently visible in the list.
  List<FsEntry> get visibleEntries => _visibleEntries;

  /// Selected entry paths.
  Set<String> get selectedPaths => Set<String>.unmodifiable(_selectedPaths);

  /// Whether a directory load or initialization is in progress.
  bool get isLoading => _isLoading;

  /// Whether a subdirectory creation request is currently executing.
  bool get isCreatingFolder => _isCreatingFolder;

  /// Latest access exception while reading [currentPath], or `null`.
  FsAccessException? get error => _error;

  /// Current visibility and extension filter.
  FsFilter get filter => _filter;

  /// Current directory sort settings.
  FsSortConfig get sortConfig => _sortConfig;

  /// Whether a file-type or extension filter (other than search/hidden) is
  /// currently active.
  bool get hasActiveTypeFilter {
    if (_filter.fileType != FsFileType.any) return true;
    final exts = _filter.effectiveExtensions;
    return exts != null && exts.isNotEmpty;
  }

  /// Whether any interactive search query or non-default type filter is hiding
  /// entries.
  bool get hasActiveSearchOrFilter =>
      _filter.searchQuery.trim().isNotEmpty || hasActiveTypeFilter;

  /// Breadcrumb segments from [activeRoot] (or filesystem root) to
  /// [currentPath].
  List<FsBreadcrumbSegment> get breadcrumbs => pathHelper.breadcrumbs(
    _currentPath,
    rootPath: _activeRoot?.path,
  );

  /// Whether navigating up from [currentPath] is possible within [activeRoot]
  /// (or above a non-root directory).
  bool get canNavigateUp {
    if (!_availability.isSupported || _currentPath.isEmpty) return false;
    final root = _activeRoot;
    if (root != null && pathHelper.isWithin(_currentPath, root.path)) {
      return !_canonicalEquals(_currentPath, root.path);
    }
    return !pathHelper.isRoot(_currentPath);
  }

  /// Whether the Confirm button should currently be enabled.
  bool get canConfirm {
    if (!_availability.isSupported || _isLoading || _error != null) {
      return false;
    }
    if (_config.mode == FsPickerMode.folder) {
      return _currentPath.isNotEmpty || _selectedPaths.isNotEmpty;
    }
    return _selectedPaths.isNotEmpty;
  }

  /// Probes backend availability, discovers roots, and loads the starting
  /// directory.
  Future<void> initialize() async {
    final reqId = ++_requestId;
    _isLoading = true;
    _error = null;
    _history.clear();
    _historyIndex = -1;
    _safeNotify();

    try {
      final avail = await _backend.checkAvailability();
      if (_disposed || reqId != _requestId) return;
      _availability = avail;

      if (!avail.isSupported) {
        _isLoading = false;
        _safeNotify();
        return;
      }

      final configuredRoots = _config.roots;
      final discoveredRoots =
          (configuredRoots != null && configuredRoots.isNotEmpty)
          ? List<FsRoot>.unmodifiable(configuredRoots)
          : List<FsRoot>.unmodifiable(await _backend.getRoots());
      if (_disposed || reqId != _requestId) return;
      _roots = discoveredRoots;

      String? initialDir;
      final explicitInitial = _config.initialDirectory?.trim();
      if (explicitInitial != null && explicitInitial.isNotEmpty) {
        final normExplicit = pathHelper.normalize(explicitInitial);
        if (await _backend.directoryExists(normExplicit)) {
          initialDir = normExplicit;
        }
      }
      if (_disposed || reqId != _requestId) return;

      if (initialDir == null) {
        final defaultDir = await _backend.getDefaultInitialDirectory();
        if (_disposed || reqId != _requestId) return;
        if (defaultDir != null && defaultDir.isNotEmpty) {
          final normDefault = pathHelper.normalize(defaultDir);
          if (await _backend.directoryExists(normDefault)) {
            initialDir = normDefault;
          }
        }
      }
      if (_disposed || reqId != _requestId) return;

      initialDir ??= _roots.isNotEmpty
          ? pathHelper.normalize(_roots.first.path)
          : (pathHelper.style == FsPathStyle.windows ? r'C:\' : '/');

      _activeRoot = _matchRootForPath(initialDir, _roots);
      _recordHistory(initialDir);
      await _loadDirectory(initialDir, reqId: reqId);
    } on FsAccessException catch (e) {
      if (_disposed || reqId != _requestId) return;
      if (e.kind == FsAccessErrorKind.unsupported) {
        _availability = FsAvailability.unsupported(reason: e.message);
      } else {
        _error = e;
      }
      _isLoading = false;
      _safeNotify();
    } catch (e) {
      if (_disposed || reqId != _requestId) return;
      _error = FsAccessException(
        kind: FsAccessErrorKind.ioError,
        message: e.toString(),
        path: _currentPath,
        cause: e,
      );
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Switches the active storage root and navigates to its path.
  Future<void> selectRoot(FsRoot root) async {
    _activeRoot = root;
    await openDirectory(root.path);
  }

  /// Navigates into [path] and refreshes the directory listing.
  Future<void> openDirectory(String path) async {
    final reqId = ++_requestId;
    final clean = pathHelper.normalize(path);
    _recordHistory(clean);
    _activeRoot = _matchRootForPath(clean, _roots) ?? _activeRoot;
    if (_config.mode == FsPickerMode.folder || !_config.allowMultiple) {
      _selectedPaths.clear();
    }
    await _loadDirectory(clean, reqId: reqId);
  }

  /// Steps backward through previously visited directories in [history].
  Future<void> goBack() async {
    if (!canGoBack) return;
    _historyIndex--;
    await _navigateToHistoryEntry(_history[_historyIndex]);
  }

  /// Steps forward through directories previously exited via [goBack].
  Future<void> goForward() async {
    if (!canGoForward) return;
    _historyIndex++;
    await _navigateToHistoryEntry(_history[_historyIndex]);
  }

  /// Navigates up one directory toward [activeRoot] or the filesystem root.
  Future<void> navigateUp() async {
    if (!canNavigateUp) return;
    final parent = pathHelper.parent(_currentPath);
    if (parent.isEmpty || _canonicalEquals(parent, _currentPath)) return;
    await openDirectory(parent);
  }

  /// Reloads the current directory entries from [backend].
  Future<void> refresh() async {
    if (!_availability.isSupported) {
      await initialize();
      return;
    }
    if (_currentPath.isEmpty) {
      await initialize();
      return;
    }
    final reqId = ++_requestId;
    await _loadDirectory(_currentPath, reqId: reqId);
  }

  /// Updates the live case-insensitive search substring without hitting disk.
  void setSearchQuery(String query) {
    if (_filter.searchQuery == query) return;
    _filter = _filter.copyWith(searchQuery: query);
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Replaces the active [FsFilter] (when not locked) and recomputes visible
  /// entries.
  void setFilter(FsFilter nextFilter) {
    if (_config.lockFilter) return;
    if (_filter == nextFilter) return;
    _filter = nextFilter;
    _pruneInvisibleSelections();
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Updates the category preset and optional custom extensions interactively.
  void updateTypeFilter({
    required FsFileType fileType,
    Set<String>? allowedExtensions,
  }) {
    if (_config.lockFilter) return;
    final clearCustom = allowedExtensions == null || allowedExtensions.isEmpty;
    _filter = _filter.copyWith(
      fileType: fileType,
      allowedExtensions: clearCustom ? null : allowedExtensions,
      clearAllowedExtensions: clearCustom,
    );
    _pruneInvisibleSelections();
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Clears user-applied type and search filters back to [FsFileType.any].
  void clearUserFilter() {
    if (_config.lockFilter) {
      setSearchQuery('');
      return;
    }
    _filter = _filter.copyWith(
      fileType: FsFileType.any,
      clearAllowedExtensions: true,
      searchQuery: '',
    );
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Restores the initial filter supplied in [config].
  void resetToInitialFilter() {
    _filter = _initialFilter;
    _pruneInvisibleSelections();
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Toggles visibility of hidden dotfiles and system entries.
  void toggleShowHidden() {
    _filter = _filter.copyWith(showHidden: !_filter.showHidden);
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Updates the active sort configuration and re-sorts visible entries.
  void setSort(FsSortConfig sort) {
    if (_sortConfig == sort) return;
    _sortConfig = sort;
    _recomputeVisibleEntries();
    _safeNotify();
  }

  /// Toggles selection state for [entry] according to [config.mode] and
  /// [config.allowMultiple].
  void toggleSelection(FsEntry entry) {
    if (!_filter.isSelectable(entry, mode: _config.mode)) return;
    if (_config.allowMultiple) {
      if (!_selectedPaths.add(entry.path)) {
        _selectedPaths.remove(entry.path);
      }
    } else {
      if (_selectedPaths.contains(entry.path)) {
        _selectedPaths.remove(entry.path);
      } else {
        _selectedPaths
          ..clear()
          ..add(entry.path);
      }
    }
    _safeNotify();
  }

  /// Creates a new directory named [name] inside [currentPath] and refreshes
  /// the current listing.
  Future<FsEntry> createFolder(String name) async {
    _isCreatingFolder = true;
    _safeNotify();
    try {
      final created = await _backend.createDirectory(_currentPath, name);
      if (!_disposed) {
        final reqId = ++_requestId;
        await _loadDirectory(_currentPath, reqId: reqId);
      }
      return created;
    } finally {
      _isCreatingFolder = false;
      _safeNotify();
    }
  }

  /// Returns the confirmed selection list according to [config.mode].
  List<String> resolveSelectionPaths() {
    if (!_availability.isSupported || _error != null) {
      return const [];
    }
    if (_config.mode == FsPickerMode.folder) {
      if (_config.allowMultiple && _selectedPaths.isNotEmpty) {
        return List<String>.unmodifiable(_selectedPaths);
      }
      if (_currentPath.isNotEmpty) {
        return List<String>.unmodifiable([_currentPath]);
      }
      return const [];
    }
    return List<String>.unmodifiable(_selectedPaths);
  }

  Future<void> _loadDirectory(String path, {required int reqId}) async {
    _currentPath = path;
    _isLoading = true;
    _error = null;
    _safeNotify();

    try {
      final list = await _backend.listDirectory(path);
      if (_disposed || reqId != _requestId) return;
      _rawEntries = List<FsEntry>.unmodifiable(list);
      _recomputeVisibleEntries();
      _isLoading = false;
      _safeNotify();
    } on FsAccessException catch (e) {
      if (_disposed || reqId != _requestId) return;
      if (e.kind == FsAccessErrorKind.unsupported) {
        _availability = FsAvailability.unsupported(reason: e.message);
      } else {
        _error = e;
      }
      _rawEntries = const [];
      _visibleEntries = const [];
      _isLoading = false;
      _safeNotify();
    } catch (e) {
      if (_disposed || reqId != _requestId) return;
      _error = FsAccessException(
        kind: FsAccessErrorKind.ioError,
        message: e.toString(),
        path: path,
        cause: e,
      );
      _rawEntries = const [];
      _visibleEntries = const [];
      _isLoading = false;
      _safeNotify();
    }
  }

  void _recordHistory(String cleanPath) {
    if (_historyIndex >= 0 &&
        _historyIndex < _history.length &&
        _canonicalEquals(_history[_historyIndex], cleanPath)) {
      return;
    }
    if (_historyIndex + 1 < _history.length) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add(cleanPath);
    while (_history.length > _maxHistoryEntries) {
      _history.removeAt(0);
    }
    _historyIndex = _history.length - 1;
  }

  Future<void> _navigateToHistoryEntry(String path) async {
    final reqId = ++_requestId;
    _activeRoot = _matchRootForPath(path, _roots) ?? _activeRoot;
    if (_config.mode == FsPickerMode.folder || !_config.allowMultiple) {
      _selectedPaths.clear();
    }
    await _loadDirectory(path, reqId: reqId);
  }

  void _recomputeVisibleEntries() {
    final filtered = _rawEntries.where(
      (entry) => _filter.isVisible(entry, mode: _config.mode),
    );
    _visibleEntries = List<FsEntry>.unmodifiable(_sortConfig.sort(filtered));
  }

  void _pruneInvisibleSelections() {
    if (_selectedPaths.isEmpty) return;
    final currentMap = <String, FsEntry>{
      for (final e in _rawEntries) e.path: e,
    };
    _selectedPaths.removeWhere((path) {
      final entry = currentMap[path];
      if (entry == null) return false;
      return !_filter.isSelectable(entry, mode: _config.mode);
    });
  }

  FsRoot? _matchRootForPath(String path, List<FsRoot> roots) {
    FsRoot? best;
    for (final root in roots) {
      final helper = FsPath(root.pathStyle);
      if (helper.isWithin(path, root.path)) {
        if (best == null || root.path.length > best.path.length) {
          best = root;
        }
      }
    }
    return best ?? (roots.isNotEmpty ? roots.first : null);
  }

  bool _canonicalEquals(String a, String b) {
    if (pathHelper.style == FsPathStyle.windows) {
      return a.toLowerCase() == b.toLowerCase();
    }
    return a == b;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
