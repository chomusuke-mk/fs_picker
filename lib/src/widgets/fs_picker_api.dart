import 'package:material_ui/material_ui.dart';

import '../core/fs_backend.dart';
import '../core/fs_filter.dart';
import '../core/fs_picker_mode.dart';
import '../core/fs_root.dart';
import '../core/fs_sort.dart';
import '../l10n/fs_picker_strings.dart';
import 'fs_picker_config.dart';
import 'fs_picker_theme.dart';
import 'fs_picker_view.dart';

/// High-level imperative entry point for launching the cross-platform
/// filesystem and Web OPFS picker UI.
abstract final class FsPicker {
  static const double _compactWidthBreakpoint = 600.0;

  /// Opens the picker using [config] and returns the selected path(s), or
  /// `null` if the user cancelled.
  static Future<List<String>?> open(
    BuildContext context, {
    FsPickerConfig config = const FsPickerConfig(),
    FsBackend? backend,
  }) async {
    final effectivePresentation = switch (config.presentation) {
      FsPickerPresentation.adaptive =>
        MediaQuery.sizeOf(context).width < _compactWidthBreakpoint
            ? FsPickerPresentation.page
            : FsPickerPresentation.dialog,
      final explicit => explicit,
    };

    switch (effectivePresentation) {
      case FsPickerPresentation.adaptive:
      case FsPickerPresentation.dialog:
        final theme = FsPickerTheme.resolve(context, explicit: config.theme);
        final maxWidth = theme.dialogMaxWidth ?? 720.0;
        final maxHeight = theme.dialogMaxHeight ?? 620.0;
        final borderRadius = theme.borderRadius ?? 20.0;
        return showDialog<List<String>>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('fs_picker_dialog_backdrop'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(dialogContext).pop(null),
                    child: const SizedBox.expand(),
                  ),
                ),
                Dialog(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(borderRadius),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxWidth,
                      maxHeight: maxHeight,
                    ),
                    child: FsPickerView(
                      config: config,
                      backend: backend,
                      showCloseButton: true,
                      onConfirm: (paths) =>
                          Navigator.of(dialogContext).pop(paths),
                      onCancel: () => Navigator.of(dialogContext).pop(null),
                    ),
                  ),
                ),
              ],
            );
          },
        );

      case FsPickerPresentation.bottomSheet:
        final theme = FsPickerTheme.resolve(context, explicit: config.theme);
        final borderRadius = theme.borderRadius ?? 24.0;
        return showModalBottomSheet<List<String>>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(borderRadius),
            ),
          ),
          builder: (sheetContext) {
            return FractionallySizedBox(
              heightFactor: 0.88,
              child: FsPickerView(
                config: config,
                backend: backend,
                showCloseButton: true,
                onConfirm: (paths) => Navigator.of(sheetContext).pop(paths),
                onCancel: () => Navigator.of(sheetContext).pop(null),
              ),
            );
          },
        );

      case FsPickerPresentation.page:
        return Navigator.of(context).push<List<String>>(
          MaterialPageRoute<List<String>>(
            builder: (pageContext) {
              return Scaffold(
                body: FsPickerView(
                  config: config,
                  backend: backend,
                  showCloseButton: true,
                  onConfirm: (paths) => Navigator.of(pageContext).pop(paths),
                  onCancel: () => Navigator.of(pageContext).pop(null),
                ),
              );
            },
          ),
        );
    }
  }

  /// Opens the picker in folder selection mode (`FsPickerMode.folder`) and
  /// returns the selected directory path, or `null` if cancelled.
  static Future<String?> pickDirectory(
    BuildContext context, {
    String? title,
    String? initialDirectory,
    List<FsRoot>? roots,
    FsFilter filter = const FsFilter(),
    bool lockFilter = false,
    FsSortConfig initialSort = const FsSortConfig(),
    bool allowCreateFolder = true,
    bool allowSearch = true,
    bool allowFilter = true,
    bool allowSort = true,
    bool allowToggleHidden = true,
    bool showFileMetadata = true,
    FsPickerStrings? strings,
    Locale? locale,
    String? localeCode,
    FsPickerPresentation presentation = FsPickerPresentation.adaptive,
    FsPickerTheme? theme,
    FsBackend? backend,
  }) async {
    final result = await open(
      context,
      backend: backend,
      config: FsPickerConfig(
        mode: FsPickerMode.folder,
        allowMultiple: false,
        title: title,
        initialDirectory: initialDirectory,
        roots: roots,
        filter: filter,
        lockFilter: lockFilter,
        initialSort: initialSort,
        allowCreateFolder: allowCreateFolder,
        allowSearch: allowSearch,
        allowFilter: allowFilter,
        allowSort: allowSort,
        allowToggleHidden: allowToggleHidden,
        showFileMetadata: showFileMetadata,
        strings: strings,
        locale: locale,
        localeCode: localeCode,
        presentation: presentation,
        theme: theme,
      ),
    );
    if (result == null || result.isEmpty) return null;
    return result.first;
  }

  /// Opens the picker in single-file selection mode (`FsPickerMode.file`) and
  /// returns the selected file path, or `null` if cancelled.
  static Future<String?> pickFile(
    BuildContext context, {
    String? title,
    String? initialDirectory,
    List<FsRoot>? roots,
    FsFileType fileType = FsFileType.any,
    Set<String>? allowedExtensions,
    FsFilter? filter,
    bool lockFilter = false,
    FsSortConfig initialSort = const FsSortConfig(),
    bool confirmOnSingleFileTap = true,
    bool allowCreateFolder = true,
    bool allowSearch = true,
    bool allowFilter = true,
    bool allowSort = true,
    bool allowToggleHidden = true,
    bool showFileMetadata = true,
    FsPickerStrings? strings,
    Locale? locale,
    String? localeCode,
    FsPickerPresentation presentation = FsPickerPresentation.adaptive,
    FsPickerTheme? theme,
    FsBackend? backend,
  }) async {
    final effectiveFilter =
        filter ??
        FsFilter(
          fileType: fileType,
          allowedExtensions: allowedExtensions,
        );
    final result = await open(
      context,
      backend: backend,
      config: FsPickerConfig(
        mode: FsPickerMode.file,
        allowMultiple: false,
        confirmOnSingleFileTap: confirmOnSingleFileTap,
        title: title,
        initialDirectory: initialDirectory,
        roots: roots,
        filter: effectiveFilter,
        lockFilter: lockFilter,
        initialSort: initialSort,
        allowCreateFolder: allowCreateFolder,
        allowSearch: allowSearch,
        allowFilter: allowFilter,
        allowSort: allowSort,
        allowToggleHidden: allowToggleHidden,
        showFileMetadata: showFileMetadata,
        strings: strings,
        locale: locale,
        localeCode: localeCode,
        presentation: presentation,
        theme: theme,
      ),
    );
    if (result == null || result.isEmpty) return null;
    return result.first;
  }

  /// Opens the picker in multi-file selection mode and returns the selected
  /// file paths, or `null` if cancelled.
  static Future<List<String>?> pickFiles(
    BuildContext context, {
    String? title,
    String? initialDirectory,
    List<FsRoot>? roots,
    FsFileType fileType = FsFileType.any,
    Set<String>? allowedExtensions,
    FsFilter? filter,
    bool lockFilter = false,
    FsSortConfig initialSort = const FsSortConfig(),
    bool allowCreateFolder = true,
    bool allowSearch = true,
    bool allowFilter = true,
    bool allowSort = true,
    bool allowToggleHidden = true,
    bool showFileMetadata = true,
    FsPickerStrings? strings,
    Locale? locale,
    String? localeCode,
    FsPickerPresentation presentation = FsPickerPresentation.adaptive,
    FsPickerTheme? theme,
    FsBackend? backend,
  }) {
    final effectiveFilter =
        filter ??
        FsFilter(
          fileType: fileType,
          allowedExtensions: allowedExtensions,
        );
    return open(
      context,
      backend: backend,
      config: FsPickerConfig(
        mode: FsPickerMode.file,
        allowMultiple: true,
        confirmOnSingleFileTap: false,
        title: title,
        initialDirectory: initialDirectory,
        roots: roots,
        filter: effectiveFilter,
        lockFilter: lockFilter,
        initialSort: initialSort,
        allowCreateFolder: allowCreateFolder,
        allowSearch: allowSearch,
        allowFilter: allowFilter,
        allowSort: allowSort,
        allowToggleHidden: allowToggleHidden,
        showFileMetadata: showFileMetadata,
        strings: strings,
        locale: locale,
        localeCode: localeCode,
        presentation: presentation,
        theme: theme,
      ),
    );
  }
}
