import 'package:material_ui/material_ui.dart';

import '../core/fs_filter.dart';
import '../core/fs_picker_mode.dart';
import '../core/fs_root.dart';
import '../core/fs_sort.dart';
import '../l10n/fs_picker_strings.dart';
import 'fs_picker_theme.dart';

/// How `FsPicker.open` presents the picker surface.
enum FsPickerPresentation {
  /// Opens a full-screen page on compact viewports (`< 600` logical px) and a
  /// centered Material 3 dialog on wider desktop/tablet viewports.
  adaptive,

  /// Always opens inside a centered modal [Dialog].
  dialog,

  /// Always opens inside a modal bottom sheet.
  bottomSheet,

  /// Always pushes a full-screen [MaterialPageRoute].
  page,
}

/// Complete configuration controlling selection behavior, filtering, sorting,
/// toolbar actions, localization, presentation, and colors for `FsPicker` and
/// `FsPickerView`.
@immutable
class FsPickerConfig {
  /// Target selection mode (folder, file, or any).
  final FsPickerMode mode;

  /// Whether multiple items can be selected and returned.
  final bool allowMultiple;

  /// In single-file/item mode (`!allowMultiple`), whether tapping a selectable
  /// file confirms and returns immediately instead of requiring a Confirm tap.
  final bool confirmOnSingleFileTap;

  /// Initial visibility and extension filter.
  final FsFilter filter;

  /// When `true`, hides interactive type-filter changes so callers can enforce
  /// an application-specific allowlist (e.g. audio files only).
  final bool lockFilter;

  /// Initial sorting rule applied to directory listings.
  final FsSortConfig initialSort;

  /// Optional explicit storage roots; when `null` or empty, discovered via
  /// `FsBackend.getRoots`.
  final List<FsRoot>? roots;

  /// Optional initial directory path to open on launch.
  final String? initialDirectory;

  /// Optional custom header title overriding the localized default.
  final String? title;

  /// Optional custom confirm button label overriding the localized default.
  final String? confirmLabel;

  /// Whether the "New folder" toolbar action is shown.
  final bool allowCreateFolder;

  /// Whether the live search toggle/input is shown.
  final bool allowSearch;

  /// Whether the interactive "Filter by type" toolbar button is shown (ignored
  /// if [lockFilter] is `true`).
  final bool allowFilter;

  /// Whether the sort menu is shown.
  final bool allowSort;

  /// Whether the show/hide hidden entries toggle is shown.
  final bool allowToggleHidden;

  /// Whether secondary metadata (file size and modified date) is displayed on
  /// file tiles.
  final bool showFileMetadata;

  /// Explicit localized string catalog overriding automatic locale detection.
  final FsPickerStrings? strings;

  /// Explicit Flutter [Locale] overriding `Localizations.maybeLocaleOf(context)`.
  final Locale? locale;

  /// Explicit ISO 639-1 / BCP-47 locale tag overriding [locale] and ambient
  /// context locale.
  final String? localeCode;

  /// Presentation container used by `FsPicker.open` and convenience helpers.
  final FsPickerPresentation presentation;

  /// Optional visual and color theme overrides.
  final FsPickerTheme? theme;

  /// Creates an [FsPickerConfig].
  const FsPickerConfig({
    this.mode = FsPickerMode.folder,
    this.allowMultiple = false,
    this.confirmOnSingleFileTap = true,
    this.filter = const FsFilter(),
    this.lockFilter = false,
    this.initialSort = const FsSortConfig(),
    this.roots,
    this.initialDirectory,
    this.title,
    this.confirmLabel,
    this.allowCreateFolder = true,
    this.allowSearch = true,
    this.allowFilter = true,
    this.allowSort = true,
    this.allowToggleHidden = true,
    this.showFileMetadata = true,
    this.strings,
    this.locale,
    this.localeCode,
    this.presentation = FsPickerPresentation.adaptive,
    this.theme,
  });

  /// Returns a copy of this configuration with specified fields replaced.
  FsPickerConfig copyWith({
    FsPickerMode? mode,
    bool? allowMultiple,
    bool? confirmOnSingleFileTap,
    FsFilter? filter,
    bool? lockFilter,
    FsSortConfig? initialSort,
    List<FsRoot>? roots,
    String? initialDirectory,
    String? title,
    String? confirmLabel,
    bool? allowCreateFolder,
    bool? allowSearch,
    bool? allowFilter,
    bool? allowSort,
    bool? allowToggleHidden,
    bool? showFileMetadata,
    FsPickerStrings? strings,
    Locale? locale,
    String? localeCode,
    FsPickerPresentation? presentation,
    FsPickerTheme? theme,
  }) {
    return FsPickerConfig(
      mode: mode ?? this.mode,
      allowMultiple: allowMultiple ?? this.allowMultiple,
      confirmOnSingleFileTap:
          confirmOnSingleFileTap ?? this.confirmOnSingleFileTap,
      filter: filter ?? this.filter,
      lockFilter: lockFilter ?? this.lockFilter,
      initialSort: initialSort ?? this.initialSort,
      roots: roots ?? this.roots,
      initialDirectory: initialDirectory ?? this.initialDirectory,
      title: title ?? this.title,
      confirmLabel: confirmLabel ?? this.confirmLabel,
      allowCreateFolder: allowCreateFolder ?? this.allowCreateFolder,
      allowSearch: allowSearch ?? this.allowSearch,
      allowFilter: allowFilter ?? this.allowFilter,
      allowSort: allowSort ?? this.allowSort,
      allowToggleHidden: allowToggleHidden ?? this.allowToggleHidden,
      showFileMetadata: showFileMetadata ?? this.showFileMetadata,
      strings: strings ?? this.strings,
      locale: locale ?? this.locale,
      localeCode: localeCode ?? this.localeCode,
      presentation: presentation ?? this.presentation,
      theme: theme ?? this.theme,
    );
  }
}
