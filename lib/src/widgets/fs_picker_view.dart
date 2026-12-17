import 'dart:async' show Timer;

import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerHoverEvent,
        kBackMouseButton,
        kForwardMouseButton;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../core/fs_backend.dart';
import '../core/fs_entry.dart';
import '../core/fs_filter.dart';
import '../core/fs_picker_mode.dart';
import '../core/fs_sort.dart';
import '../l10n/fs_picker_strings.dart';
import 'fs_file_icon_resolver.dart';
import 'fs_picker_breadcrumbs.dart';
import 'fs_picker_config.dart';
import 'fs_picker_controller.dart';
import 'fs_picker_entry_tile.dart';
import 'fs_picker_locale_resolver.dart';
import 'fs_picker_state_view.dart';
import 'fs_picker_theme.dart';

/// Embeddable Material 3 filesystem and Web OPFS picker widget.
///
/// Supports browsing directories, selecting folders/files/mixed items,
/// interactive filtering by file category or custom extensions, creating new
/// folders, sorting, search, hidden-entry toggling, 91-language localization,
/// and granular color customization through [FsPickerTheme].
class FsPickerView extends StatefulWidget {
  /// Configuration controlling selection mode, filtering, actions, and theme.
  final FsPickerConfig config;

  /// Optional explicit filesystem backend; defaults to the platform backend.
  final FsBackend? backend;

  /// Optional external controller (the caller owns disposal when supplied).
  final FsPickerController? controller;

  /// Invoked when the user confirms selection (or taps a file when
  /// [FsPickerConfig.confirmOnSingleFileTap] is `true`).
  final ValueChanged<List<String>>? onConfirm;

  /// Invoked when the user cancels or closes the picker.
  final VoidCallback? onCancel;

  /// Whether a header close button (`X`) should be displayed.
  final bool showCloseButton;

  /// Creates an [FsPickerView].
  const FsPickerView({
    super.key,
    this.config = const FsPickerConfig(),
    this.backend,
    this.controller,
    this.onConfirm,
    this.onCancel,
    this.showCloseButton = false,
  });

  @override
  State<FsPickerView> createState() => _FsPickerViewState();
}

class _FsPickerViewState extends State<FsPickerView> {
  late FsPickerController _controller;
  late bool _ownsController;
  final TextEditingController _searchController = TextEditingController();
  bool _showSearchField = false;
  bool _suppressNextPop = false;
  Timer? _suppressPopTimer;
  int _pressedMouseButtons = 0;
  int _lastPointerBackMs = 0;
  int _lastPointerForwardMs = 0;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(
      _handleGlobalPointerEvent,
    );
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = FsPickerController(
        backend: widget.backend,
        config: widget.config,
      );
      _ownsController = true;
      _controller.initialize();
    }
    _searchController.text = _controller.filter.searchQuery;
    _showSearchField = _controller.filter.searchQuery.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant FsPickerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      if (widget.controller != null) {
        _controller = widget.controller!;
        _ownsController = false;
      } else {
        _controller = FsPickerController(
          backend: widget.backend,
          config: widget.config,
        );
        _ownsController = true;
        _controller.initialize();
      }
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _handleGlobalPointerEvent,
    );
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _suppressPopTimer?.cancel();
    _suppressPopTimer = null;
    _searchController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  bool _isCurrentRoute() {
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  bool _isTextInputFocused() {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null) return false;
    final focusContext = primaryFocus.context;
    if (focusContext == null || !focusContext.mounted) return false;
    return focusContext.widget is EditableText ||
        focusContext.findAncestorWidgetOfExactType<EditableText>() != null ||
        focusContext.findAncestorWidgetOfExactType<TextField>() != null;
  }

  void _armPopSuppression() {
    _suppressNextPop = true;
    _suppressPopTimer?.cancel();
    _suppressPopTimer = Timer(const Duration(milliseconds: 350), () {
      _suppressPopTimer = null;
      if (mounted && (_pressedMouseButtons & kBackMouseButton) == 0) {
        _suppressNextPop = false;
      }
    });
  }

  void _scheduleReleasePopSuppression() {
    _suppressPopTimer?.cancel();
    _suppressPopTimer = Timer(Duration.zero, () {
      _suppressPopTimer = null;
      if (mounted && (_pressedMouseButtons & kBackMouseButton) == 0) {
        _suppressNextPop = false;
      }
    });
  }

  void _handleGlobalPointerEvent(PointerEvent event) {
    if (!mounted) return;
    if (event is PointerUpEvent ||
        event is PointerCancelEvent ||
        (event is PointerHoverEvent && event.buttons == 0)) {
      final hadBack = (_pressedMouseButtons & kBackMouseButton) != 0;
      _pressedMouseButtons = event.buttons;
      if (hadBack && (event.buttons & kBackMouseButton) == 0) {
        _scheduleReleasePopSuppression();
      }
      return;
    }

    if (!_isCurrentRoute()) return;

    if (event is PointerDownEvent || event is PointerMoveEvent) {
      final prevButtons = _pressedMouseButtons;
      _pressedMouseButtons = event.buttons;
      final newlyPressed = event is PointerDownEvent
          ? event.buttons
          : (event.buttons & ~prevButtons);

      if ((newlyPressed & kBackMouseButton) != 0) {
        _lastPointerBackMs = DateTime.now().millisecondsSinceEpoch;
        _armPopSuppression();
        if (_controller.canGoBack) {
          _controller.goBack();
        }
        return;
      }

      if ((newlyPressed & kForwardMouseButton) != 0) {
        _lastPointerForwardMs = DateTime.now().millisecondsSinceEpoch;
        if (_controller.canGoForward) {
          _controller.goForward();
        }
        return;
      }
    }
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || !_isCurrentRoute()) {
      return false;
    }

    final key = event.logicalKey;
    final now = DateTime.now().millisecondsSinceEpoch;
    final isAlt = HardwareKeyboard.instance.isAltPressed;

    if (key == LogicalKeyboardKey.escape && widget.onCancel != null) {
      widget.onCancel!();
      return true;
    }

    if (key == LogicalKeyboardKey.browserBack) {
      if (now - _lastPointerBackMs < 150) {
        return true;
      }
      if (_controller.canGoBack) {
        _controller.goBack();
        return true;
      }
      return false;
    }

    if (key == LogicalKeyboardKey.browserForward) {
      if (now - _lastPointerForwardMs < 150) {
        return true;
      }
      if (_controller.canGoForward) {
        _controller.goForward();
        return true;
      }
      return false;
    }

    if (isAlt &&
        key == LogicalKeyboardKey.arrowLeft &&
        !_isTextInputFocused() &&
        _controller.canGoBack) {
      _controller.goBack();
      return true;
    }

    if (isAlt &&
        key == LogicalKeyboardKey.arrowRight &&
        !_isTextInputFocused() &&
        _controller.canGoForward) {
      _controller.goForward();
      return true;
    }

    return false;
  }

  void _handleConfirm() {
    final paths = _controller.resolveSelectionPaths();
    if (paths.isEmpty) return;
    widget.onConfirm?.call(paths);
  }

  void _handleCancel() {
    widget.onCancel?.call();
  }

  void _handleEntryTap(FsEntry entry) {
    if (entry.isDirectory) {
      _controller.openDirectory(entry.path);
      return;
    }

    if (!_controller.filter.isSelectable(
      entry,
      mode: _controller.config.mode,
    )) {
      return;
    }

    if (!_controller.config.allowMultiple &&
        _controller.config.confirmOnSingleFileTap) {
      widget.onConfirm?.call(<String>[entry.path]);
      return;
    }

    _controller.toggleSelection(entry);
  }

  Future<void> _showCreateFolderDialog(
    BuildContext context,
    FsPickerStrings strings,
    FsPickerTheme pickerTheme,
  ) {
    return showDialog<void>(
      context: context,
      builder: (_) => _CreateFolderDialog(
        controller: _controller,
        strings: strings,
        pickerTheme: pickerTheme,
      ),
    );
  }

  Future<void> _showFilterDialog(
    BuildContext context,
    FsPickerStrings strings,
    FsPickerTheme pickerTheme,
  ) {
    return showDialog<void>(
      context: context,
      builder: (_) => _FilterDialog(
        controller: _controller,
        strings: strings,
        pickerTheme: pickerTheme,
      ),
    );
  }

  String _resolveTitle(FsPickerStrings strings) {
    final explicit = _controller.config.title?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return switch (_controller.config.mode) {
      FsPickerMode.folder => strings.selectFolderTitle,
      FsPickerMode.file => _controller.config.allowMultiple
          ? strings.selectFilesTitle
          : strings.selectFileTitle,
      FsPickerMode.any => strings.selectAnyTitle,
    };
  }

  String _resolveConfirmLabel(FsPickerStrings strings) {
    final explicit = _controller.config.confirmLabel?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final count = _controller.selectedPaths.length;
    if (_controller.config.mode == FsPickerMode.folder) {
      if (_controller.config.allowMultiple && count > 0) {
        return strings.formatConfirmFilesCount(count);
      }
      return strings.confirmFolder;
    }
    if (_controller.config.allowMultiple && count > 0) {
      return strings.formatConfirmFilesCount(count);
    }
    return strings.confirmFile;
  }

  String _describeActiveFilter(FsPickerStrings strings) {
    final f = _controller.filter;
    final preset = switch (f.fileType) {
      FsFileType.any => '',
      FsFileType.audio => strings.filterAudio,
      FsFileType.video => strings.filterVideo,
      FsFileType.image => strings.filterImage,
      FsFileType.document => strings.filterDocument,
      FsFileType.archive => strings.filterArchive,
      FsFileType.custom => '',
    };
    final custom = f.allowedExtensions;
    final customLabel = (custom != null && custom.isNotEmpty)
        ? custom.map((e) => '.$e').take(4).join(', ')
        : '';
    if (preset.isNotEmpty && customLabel.isNotEmpty) {
      return '$preset ($customLabel)';
    }
    if (preset.isNotEmpty) return preset;
    if (customLabel.isNotEmpty) return customLabel;
    return strings.filterAll;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pickerTheme = FsPickerTheme.resolve(
      context,
      explicit: widget.config.theme,
    );

    final bgColor = pickerTheme.backgroundColor ?? colorScheme.surface;
    final surfaceColor =
        pickerTheme.surfaceColor ?? colorScheme.surfaceContainerLow;
    final accentColor = pickerTheme.accentColor ?? colorScheme.primary;
    final onAccentColor = pickerTheme.onAccentColor ?? colorScheme.onPrimary;
    final textColor = pickerTheme.textColor ?? colorScheme.onSurface;
    final secondaryTextColor =
        pickerTheme.secondaryTextColor ?? colorScheme.onSurfaceVariant;
    final dividerColor =
        pickerTheme.dividerColor ?? colorScheme.outlineVariant;
    final selectedTileColor =
        pickerTheme.selectedTileColor ??
        accentColor.withValues(alpha: 0.14);
    final errorColor = pickerTheme.errorColor ?? colorScheme.error;

    final strings = resolveFsPickerStrings(
      context,
      strings: _controller.config.strings,
      locale: _controller.config.locale,
      localeCode: _controller.config.localeCode,
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final canCreate =
            _controller.config.allowCreateFolder &&
            _controller.availability.isSupported &&
            !_controller.isLoading &&
            _controller.error == null &&
            _controller.currentPath.isNotEmpty;

        final canShowFilter =
            _controller.config.allowFilter &&
            !_controller.config.lockFilter &&
            _controller.availability.isSupported;

        final shouldInterceptPop =
            widget.onCancel != null || _controller.canGoBack || _suppressNextPop;

        return PopScope(
          canPop: !shouldInterceptPop,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || _suppressNextPop) return;
            if (_controller.canGoBack) {
              _controller.goBack();
            } else {
              widget.onCancel?.call();
            }
          },
          child: Material(
            color: bgColor,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(
                    context: context,
                    strings: strings,
                    pickerTheme: pickerTheme,
                    surfaceColor: surfaceColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    accentColor: accentColor,
                    canCreate: canCreate,
                    canShowFilter: canShowFilter,
                  ),
                  if (_showSearchField)
                    _buildSearchBar(
                      strings: strings,
                      surfaceColor: surfaceColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  if (_controller.availability.isSupported &&
                      _controller.roots.length > 1)
                    _buildRootsBar(
                      strings: strings,
                      surfaceColor: surfaceColor,
                      accentColor: accentColor,
                      textColor: textColor,
                    ),
                  if (_controller.availability.isSupported &&
                      _controller.currentPath.isNotEmpty)
                    _buildPathBar(
                      strings: strings,
                      surfaceColor: surfaceColor,
                      accentColor: accentColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  if (_controller.availability.isSupported &&
                      _controller.hasActiveTypeFilter &&
                      !_controller.config.lockFilter)
                    _buildActiveFilterStrip(
                      strings: strings,
                      accentColor: accentColor,
                    ),
                  Divider(height: 1, color: dividerColor),
                  Expanded(
                    child: _buildBody(
                      context: context,
                      strings: strings,
                      pickerTheme: pickerTheme,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      accentColor: accentColor,
                      selectedTileColor: selectedTileColor,
                      errorColor: errorColor,
                    ),
                  ),
                  Divider(height: 1, color: dividerColor),
                  _buildFooter(
                    context: context,
                    strings: strings,
                    surfaceColor: surfaceColor,
                    accentColor: accentColor,
                    onAccentColor: onAccentColor,
                    secondaryTextColor: secondaryTextColor,
                    borderRadius: pickerTheme.borderRadius ?? 12.0,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({
    required BuildContext context,
    required FsPickerStrings strings,
    required FsPickerTheme pickerTheme,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color accentColor,
    required bool canCreate,
    required bool canShowFilter,
  }) {
    return Container(
      color: surfaceColor,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactHeader = constraints.maxWidth < 480;
          final compactButtonStyle = IconButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            minimumSize: const Size(36, 36),
          );

          return Row(
            children: [
              Expanded(
                child: Text(
                  _resolveTitle(strings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_controller.config.allowSearch &&
                  _controller.availability.isSupported)
                IconButton(
                  key: const Key('fs_picker_search_button'),
                  style: isCompactHeader ? compactButtonStyle : null,
                  icon: Icon(
                    _showSearchField
                        ? Icons.search_off_rounded
                        : Icons.search_rounded,
                    color: _showSearchField ? accentColor : secondaryTextColor,
                  ),
                  tooltip: strings.searchHint,
                  onPressed: () {
                    setState(() {
                      _showSearchField = !_showSearchField;
                      if (!_showSearchField) {
                        _searchController.clear();
                        _controller.setSearchQuery('');
                      }
                    });
                  },
                ),
              if (canShowFilter)
                IconButton(
                  key: const Key('fs_picker_filter_button'),
                  style: isCompactHeader ? compactButtonStyle : null,
                  icon: Badge(
                    isLabelVisible: _controller.hasActiveTypeFilter,
                    backgroundColor: accentColor,
                    child: Icon(
                      Icons.filter_list_rounded,
                      color: _controller.hasActiveTypeFilter
                          ? accentColor
                          : secondaryTextColor,
                    ),
                  ),
                  tooltip: strings.filterTitle,
                  onPressed: () =>
                      _showFilterDialog(context, strings, pickerTheme),
                ),
              if (canCreate)
                IconButton(
                  key: const Key('fs_picker_new_folder_button'),
                  style: isCompactHeader ? compactButtonStyle : null,
                  icon: Icon(
                    Icons.create_new_folder_outlined,
                    color: secondaryTextColor,
                  ),
                  tooltip: strings.newFolder,
                  onPressed: () =>
                      _showCreateFolderDialog(context, strings, pickerTheme),
                ),
              if (!isCompactHeader) ...[
                if (_controller.config.allowSort &&
                    _controller.availability.isSupported)
                  _buildSortMenuButton(
                    strings: strings,
                    accentColor: accentColor,
                    secondaryTextColor: secondaryTextColor,
                  ),
                if (_controller.config.allowToggleHidden &&
                    _controller.availability.isSupported)
                  IconButton(
                    key: const Key('fs_picker_hidden_button'),
                    icon: Icon(
                      _controller.filter.showHidden
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_outlined,
                      color: _controller.filter.showHidden
                          ? accentColor
                          : secondaryTextColor,
                    ),
                    tooltip: _controller.filter.showHidden
                        ? strings.hideHidden
                        : strings.showHidden,
                    onPressed: _controller.toggleShowHidden,
                  ),
                IconButton(
                  key: const Key('fs_picker_refresh_button'),
                  icon: Icon(Icons.refresh_rounded, color: secondaryTextColor),
                  tooltip: strings.refresh,
                  onPressed: _controller.refresh,
                ),
              ] else
                _buildCompactOverflowMenu(
                  strings: strings,
                  accentColor: accentColor,
                  secondaryTextColor: secondaryTextColor,
                  buttonStyle: compactButtonStyle,
                ),
              if (widget.showCloseButton)
                IconButton(
                  key: const Key('fs_picker_close_button'),
                  style: isCompactHeader ? compactButtonStyle : null,
                  icon: Icon(Icons.close_rounded, color: secondaryTextColor),
                  tooltip: strings.cancel,
                  onPressed: _handleCancel,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSortMenuButton({
    required FsPickerStrings strings,
    required Color accentColor,
    required Color secondaryTextColor,
  }) {
    return PopupMenuButton<String>(
      key: const Key('fs_picker_sort_button'),
      icon: Icon(Icons.sort_rounded, color: secondaryTextColor),
      tooltip: strings.sortBy,
      onSelected: _handleSortSelection,
      itemBuilder: (context) => _buildSortMenuItems(
        strings: strings,
        accentColor: accentColor,
        secondaryTextColor: secondaryTextColor,
      ),
    );
  }

  Widget _buildCompactOverflowMenu({
    required FsPickerStrings strings,
    required Color accentColor,
    required Color secondaryTextColor,
    required ButtonStyle buttonStyle,
  }) {
    return PopupMenuButton<String>(
      key: const Key('fs_picker_more_button'),
      style: buttonStyle,
      icon: Icon(Icons.more_vert_rounded, color: secondaryTextColor),
      onSelected: (value) {
        if (value == 'refresh') {
          _controller.refresh();
        } else if (value == 'toggle_hidden') {
          _controller.toggleShowHidden();
        } else {
          _handleSortSelection(value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'refresh',
          child: Row(
            children: [
              Icon(Icons.refresh_rounded, size: 18, color: secondaryTextColor),
              const SizedBox(width: 10),
              Text(strings.refresh),
            ],
          ),
        ),
        if (_controller.config.allowToggleHidden &&
            _controller.availability.isSupported)
          PopupMenuItem<String>(
            value: 'toggle_hidden',
            child: Row(
              children: [
                Icon(
                  _controller.filter.showHidden
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: _controller.filter.showHidden
                      ? accentColor
                      : secondaryTextColor,
                ),
                const SizedBox(width: 10),
                Text(
                  _controller.filter.showHidden
                      ? strings.hideHidden
                      : strings.showHidden,
                ),
              ],
            ),
          ),
        if (_controller.config.allowSort &&
            _controller.availability.isSupported) ...[
          const PopupMenuDivider(),
          ..._buildSortMenuItems(
            strings: strings,
            accentColor: accentColor,
            secondaryTextColor: secondaryTextColor,
          ),
        ],
      ],
    );
  }

  void _handleSortSelection(String value) {
    final sort = _controller.sortConfig;
    switch (value) {
      case 'name':
      case 'size':
      case 'modified':
      case 'type':
        final nextField = FsSortField.values.byName(value);
        final nextOrder = sort.field == nextField
            ? (sort.order == FsSortOrder.ascending
                  ? FsSortOrder.descending
                  : FsSortOrder.ascending)
            : FsSortOrder.ascending;
        _controller.setSort(sort.copyWith(field: nextField, order: nextOrder));
      case 'folders_first':
        _controller.setSort(sort.copyWith(foldersFirst: !sort.foldersFirst));
    }
  }

  List<PopupMenuEntry<String>> _buildSortMenuItems({
    required FsPickerStrings strings,
    required Color accentColor,
    required Color secondaryTextColor,
  }) {
    final sort = _controller.sortConfig;
    PopupMenuItem<String> sortItem(FsSortField f, String label) {
      final active = sort.field == f;
      return PopupMenuItem<String>(
        value: f.name,
        child: Row(
          children: [
            Icon(
              active
                  ? (sort.order == FsSortOrder.ascending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded)
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: active ? accentColor : secondaryTextColor,
            ),
            const SizedBox(width: 10),
            Text(label),
          ],
        ),
      );
    }

    return [
      sortItem(FsSortField.name, strings.sortName),
      sortItem(FsSortField.size, strings.sortSize),
      sortItem(FsSortField.modified, strings.sortModified),
      sortItem(FsSortField.type, strings.sortType),
      const PopupMenuDivider(),
      CheckedPopupMenuItem<String>(
        value: 'folders_first',
        checked: sort.foldersFirst,
        child: Text(strings.foldersFirst),
      ),
    ];
  }

  Widget _buildSearchBar({
    required FsPickerStrings strings,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    return Container(
      color: surfaceColor,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
      child: TextField(
        key: const Key('fs_picker_search_field'),
        controller: _searchController,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          hintText: strings.searchHint,
          hintStyle: TextStyle(color: secondaryTextColor),
          prefixIcon: Icon(Icons.search_rounded, color: secondaryTextColor),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _controller.setSearchQuery('');
                  },
                )
              : null,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onChanged: _controller.setSearchQuery,
      ),
    );
  }

  Widget _buildRootsBar({
    required FsPickerStrings strings,
    required Color surfaceColor,
    required Color accentColor,
    required Color textColor,
  }) {
    return Container(
      color: surfaceColor,
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        itemCount: _controller.roots.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final root = _controller.roots[index];
          final isSelected = _controller.activeRoot == root;
          return ChoiceChip(
            key: Key('fs_picker_root_$index'),
            avatar: Icon(
              FsFileIconResolver.resolveRootIcon(root.kind),
              size: 16,
              color: isSelected ? accentColor : textColor,
            ),
            label: Text(strings.resolveRootLabel(root)),
            selected: isSelected,
            selectedColor: accentColor.withValues(alpha: 0.16),
            onSelected: (_) => _controller.selectRoot(root),
          );
        },
      ),
    );
  }

  Widget _buildPathBar({
    required FsPickerStrings strings,
    required Color surfaceColor,
    required Color accentColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    final navButtonStyle = IconButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      minimumSize: const Size(34, 34),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final disabledColor = secondaryTextColor.withValues(alpha: 0.35);

    return Container(
      color: surfaceColor,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 12, 6),
      child: Row(
        children: [
          IconButton(
            key: const Key('fs_picker_back_button'),
            style: navButtonStyle,
            icon: const Icon(Icons.arrow_back_rounded, size: 19),
            tooltip: strings.back,
            color: _controller.canGoBack ? textColor : disabledColor,
            onPressed: _controller.canGoBack ? _controller.goBack : null,
          ),
          IconButton(
            key: const Key('fs_picker_forward_button'),
            style: navButtonStyle,
            icon: const Icon(Icons.arrow_forward_rounded, size: 19),
            tooltip: strings.forward,
            color: _controller.canGoForward ? textColor : disabledColor,
            onPressed: _controller.canGoForward ? _controller.goForward : null,
          ),
          IconButton(
            key: const Key('fs_picker_up_button'),
            style: navButtonStyle,
            icon: const Icon(Icons.arrow_upward_rounded, size: 19),
            tooltip: strings.up,
            color: _controller.canNavigateUp ? textColor : disabledColor,
            onPressed: _controller.canNavigateUp ? _controller.navigateUp : null,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FsPickerBreadcrumbs(
              segments: _controller.breadcrumbs,
              activeRoot: _controller.activeRoot,
              strings: strings,
              accentColor: accentColor,
              textColor: textColor,
              secondaryTextColor: secondaryTextColor,
              onSelectPath: _controller.openDirectory,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterStrip({
    required FsPickerStrings strings,
    required Color accentColor,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: InputChip(
          key: const Key('fs_picker_active_filter_chip'),
          avatar: Icon(Icons.filter_alt_rounded, size: 16, color: accentColor),
          label: Text(_describeActiveFilter(strings)),
          deleteIcon: const Icon(
            Icons.close_rounded,
            key: Key('fs_picker_clear_filter_chip_icon'),
            size: 16,
          ),
          onDeleted: _controller.clearUserFilter,
          deleteButtonTooltipMessage: strings.clear,
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required FsPickerStrings strings,
    required FsPickerTheme pickerTheme,
    required Color textColor,
    required Color secondaryTextColor,
    required Color accentColor,
    required Color selectedTileColor,
    required Color errorColor,
  }) {
    if (!_controller.availability.isSupported) {
      return FsPickerStateView(
        kind: FsPickerStateKind.unsupported,
        strings: strings,
        diagnosticMessage: _controller.availability.reason,
        textColor: textColor,
        secondaryTextColor: secondaryTextColor,
        accentColor: accentColor,
        errorColor: errorColor,
        onRetry: _controller.refresh,
      );
    }

    if (_controller.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: accentColor),
      );
    }

    final error = _controller.error;
    if (error != null) {
      return FsPickerStateView.fromException(
        exception: error,
        strings: strings,
        canNavigateUp: _controller.canNavigateUp,
        textColor: textColor,
        secondaryTextColor: secondaryTextColor,
        accentColor: accentColor,
        errorColor: errorColor,
        onNavigateUp: _controller.navigateUp,
        onRetry: _controller.refresh,
      );
    }

    final entries = _controller.visibleEntries;
    if (entries.isEmpty) {
      return FsPickerStateView(
        kind: FsPickerStateKind.empty,
        strings: strings,
        hasActiveSearchOrFilter: _controller.hasActiveSearchOrFilter,
        canClearFilter: !_controller.config.lockFilter ||
            _controller.filter.searchQuery.isNotEmpty,
        textColor: textColor,
        secondaryTextColor: secondaryTextColor,
        accentColor: accentColor,
        errorColor: errorColor,
        onClearFilter: _controller.clearUserFilter,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final isSelected = _controller.selectedPaths.contains(entry.path);
        final isSelectable = _controller.filter.isSelectable(
          entry,
          mode: _controller.config.mode,
        );
        return FsPickerEntryTile(
          key: ValueKey<String>(entry.path),
          entry: entry,
          mode: _controller.config.mode,
          allowMultiple: _controller.config.allowMultiple,
          isSelected: isSelected,
          isSelectable: isSelectable,
          showMetadata: _controller.config.showFileMetadata,
          pickerTheme: pickerTheme,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
          accentColor: accentColor,
          selectedTileColor: selectedTileColor,
          onTap: () => _handleEntryTap(entry),
          onToggleSelect: () => _controller.toggleSelection(entry),
        );
      },
    );
  }

  Widget _buildFooter({
    required BuildContext context,
    required FsPickerStrings strings,
    required Color surfaceColor,
    required Color accentColor,
    required Color onAccentColor,
    required Color secondaryTextColor,
    required double borderRadius,
  }) {
    final summary = _controller.currentPath;

    return Container(
      color: surfaceColor,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 460;
          final cancelButton = TextButton(
            key: const Key('fs_picker_cancel_button'),
            onPressed: _handleCancel,
            child: Text(
              strings.cancel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
          final confirmButton = FilledButton(
            key: const Key('fs_picker_confirm_button'),
            onPressed: _controller.canConfirm ? _handleConfirm : null,
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: onAccentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            child: Text(
              _resolveConfirmLabel(strings),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );

          if (isNarrow) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (summary.isNotEmpty) ...[
                  Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(child: cancelButton),
                    const SizedBox(width: 8),
                    Flexible(flex: 2, child: confirmButton),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                child: Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: secondaryTextColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              cancelButton,
              const SizedBox(width: 8),
              confirmButton,
            ],
          );
        },
      ),
    );
  }
}

class _CreateFolderDialog extends StatefulWidget {
  final FsPickerController controller;
  final FsPickerStrings strings;
  final FsPickerTheme pickerTheme;

  const _CreateFolderDialog({
    required this.controller,
    required this.strings,
    required this.pickerTheme,
  });

  @override
  State<_CreateFolderDialog> createState() => _CreateFolderDialogState();
}

class _CreateFolderDialogState extends State<_CreateFolderDialog> {
  final TextEditingController _nameController = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty ||
        trimmed == '.' ||
        trimmed == '..' ||
        trimmed.contains('/') ||
        trimmed.contains(r'\') ||
        trimmed.codeUnits.contains(0)) {
      setState(() => _errorText = widget.strings.invalidFolderName);
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await widget.controller.createFolder(trimmed);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on FsAccessException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('fs_picker_new_folder_dialog'),
      backgroundColor: widget.pickerTheme.surfaceColor,
      title: Text(widget.strings.newFolder),
      content: TextField(
        key: const Key('fs_picker_new_folder_input'),
        controller: _nameController,
        autofocus: true,
        enabled: !_submitting,
        decoration: InputDecoration(
          hintText: widget.strings.newFolderNameHint,
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(widget.strings.cancel),
        ),
        FilledButton(
          key: const Key('fs_picker_new_folder_confirm'),
          onPressed: _submitting ? null : _submit,
          style: widget.pickerTheme.accentColor != null
              ? FilledButton.styleFrom(
                  backgroundColor: widget.pickerTheme.accentColor,
                  foregroundColor: widget.pickerTheme.onAccentColor,
                )
              : null,
          child: Text(widget.strings.create),
        ),
      ],
    );
  }
}

class _FilterDialog extends StatefulWidget {
  final FsPickerController controller;
  final FsPickerStrings strings;
  final FsPickerTheme pickerTheme;

  const _FilterDialog({
    required this.controller,
    required this.strings,
    required this.pickerTheme,
  });

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late FsFileType _selectedType;
  late final TextEditingController _extController;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.controller.filter.fileType;
    final initialExts =
        widget.controller.filter.allowedExtensions ?? const <String>{};
    _extController = TextEditingController(text: initialExts.join(', '));
  }

  @override
  void dispose() {
    _extController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final categories = <(FsFileType, String, IconData)>[
      (FsFileType.any, strings.filterAll, Icons.select_all_rounded),
      (FsFileType.audio, strings.filterAudio, Icons.audio_file_rounded),
      (FsFileType.video, strings.filterVideo, Icons.video_file_rounded),
      (FsFileType.image, strings.filterImage, Icons.image_rounded),
      (FsFileType.document, strings.filterDocument, Icons.description_rounded),
      (FsFileType.archive, strings.filterArchive, Icons.folder_zip_rounded),
    ];

    return AlertDialog(
      key: const Key('fs_picker_filter_dialog'),
      backgroundColor: widget.pickerTheme.surfaceColor,
      title: Text(strings.filterTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in categories)
                  ChoiceChip(
                    key: Key('fs_picker_filter_chip_${cat.$1.name}'),
                    avatar: Icon(cat.$3, size: 18),
                    label: Text(cat.$2),
                    selected: _selectedType == cat.$1,
                    selectedColor: widget.pickerTheme.accentColor?.withValues(
                      alpha: 0.2,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedType = cat.$1;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('fs_picker_filter_custom_input'),
              controller: _extController,
              decoration: InputDecoration(
                hintText: strings.filterCustomHint,
                prefixIcon: const Icon(Icons.extension_rounded),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('fs_picker_filter_clear'),
          onPressed: () {
            widget.controller.updateTypeFilter(
              fileType: FsFileType.any,
              allowedExtensions: null,
            );
            Navigator.of(context).pop();
          },
          child: Text(strings.clear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          key: const Key('fs_picker_filter_apply'),
          onPressed: () {
            final parsed = _extController.text
                .split(RegExp(r'[,;\s]+'))
                .map((s) => s.trim().toLowerCase())
                .map((s) => s.startsWith('.') ? s.substring(1) : s)
                .where((s) => s.isNotEmpty)
                .toSet();
            widget.controller.updateTypeFilter(
              fileType: parsed.isNotEmpty && _selectedType == FsFileType.any
                  ? FsFileType.custom
                  : _selectedType,
              allowedExtensions: parsed.isEmpty ? null : parsed,
            );
            Navigator.of(context).pop();
          },
          style: widget.pickerTheme.accentColor != null
              ? FilledButton.styleFrom(
                  backgroundColor: widget.pickerTheme.accentColor,
                  foregroundColor: widget.pickerTheme.onAccentColor,
                )
              : null,
          child: Text(strings.apply),
        ),
      ],
    );
  }
}
