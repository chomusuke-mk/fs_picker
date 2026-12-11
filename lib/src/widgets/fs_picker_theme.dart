import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../core/fs_entry.dart';
import '../core/fs_file_icon_kind.dart';

/// Optional builder overriding the leading icon rendered for an [FsEntry].
///
/// Returning `null` falls back to `fs_picker`'s default file-type icon.
typedef FsPickerEntryIconBuilder =
    Widget? Function(BuildContext context, FsEntry entry, FsFileIconKind kind);

/// Optional builder replacing the entire list row for an [FsEntry].
///
/// Returning `null` falls back to the built-in [FsPickerEntryTile].
typedef FsPickerEntryBuilder =
    Widget? Function(
      BuildContext context,
      FsEntry entry,
      bool isSelected,
      bool isSelectable,
      VoidCallback? onTap,
    );

/// Granular color, shape, and widget customization for `fs_picker`.
///
/// Can be passed directly via `FsPickerConfig.theme` or installed globally on
/// your app's `ThemeData.extensions`:
/// ```dart
/// ThemeData(
///   extensions: const [
///     FsPickerTheme(
///       accentColor: Colors.deepPurple,
///       folderIconColor: Colors.amber,
///     ),
///   ],
/// )
/// ```
@immutable
class FsPickerTheme extends ThemeExtension<FsPickerTheme> {
  /// Scaffold/dialog background color behind the picker content.
  final Color? backgroundColor;

  /// Elevated surface color for toolbars, root chips, and bottom action bar.
  final Color? surfaceColor;

  /// Primary accent color for confirm buttons, active breadcrumbs, and badges.
  final Color? accentColor;

  /// Foreground color rendered on top of [accentColor].
  final Color? onAccentColor;

  /// Primary text and icon foreground color.
  final Color? textColor;

  /// Muted secondary text color for file sizes, timestamps, and subtitles.
  final Color? secondaryTextColor;

  /// Hairline divider and outline border color.
  final Color? dividerColor;

  /// Highlight fill color for selected file/folder rows.
  final Color? selectedTileColor;

  /// Override color for directory icons.
  final Color? folderIconColor;

  /// Global override color applied to file icons unless overridden in
  /// [fileIconColors].
  final Color? fileIconColor;

  /// Per-[FsFileIconKind] color overrides (e.g. custom colors for `pdf`,
  /// `audio`, `word`, `text`, etc.).
  final Map<FsFileIconKind, Color>? fileIconColors;

  /// Color used for permission/IO error icons and validation messages.
  final Color? errorColor;

  /// Corner radius for the picker container, buttons, and filter chips.
  final double? borderRadius;

  /// Maximum width of modal dialog presentations.
  final double? dialogMaxWidth;

  /// Maximum height of modal dialog presentations.
  final double? dialogMaxHeight;

  /// Custom builder for entry leading icons.
  final FsPickerEntryIconBuilder? entryIconBuilder;

  /// Custom builder replacing default entry tiles.
  final FsPickerEntryBuilder? entryBuilder;

  /// Creates an [FsPickerTheme].
  const FsPickerTheme({
    this.backgroundColor,
    this.surfaceColor,
    this.accentColor,
    this.onAccentColor,
    this.textColor,
    this.secondaryTextColor,
    this.dividerColor,
    this.selectedTileColor,
    this.folderIconColor,
    this.fileIconColor,
    this.fileIconColors,
    this.errorColor,
    this.borderRadius,
    this.dialogMaxWidth,
    this.dialogMaxHeight,
    this.entryIconBuilder,
    this.entryBuilder,
  });

  /// Returns the ambient [FsPickerTheme] installed in `Theme.of(context)`, or
  /// `null` if none is registered.
  static FsPickerTheme? maybeOf(BuildContext context) =>
      Theme.of(context).extension<FsPickerTheme>();

  /// Resolves the effective theme by layering [explicit] over the ambient
  /// `ThemeExtension<FsPickerTheme>` in [context].
  static FsPickerTheme resolve(
    BuildContext context, {
    FsPickerTheme? explicit,
  }) {
    final ambient = maybeOf(context);
    if (ambient == null) return explicit ?? const FsPickerTheme();
    if (explicit == null) return ambient;
    return ambient.merge(explicit);
  }

  /// Returns a new [FsPickerTheme] where non-null properties from [other]
  /// override those on `this`.
  FsPickerTheme merge(FsPickerTheme? other) {
    if (other == null) return this;
    final mergedFileColors =
        fileIconColors == null && other.fileIconColors == null
        ? null
        : <FsFileIconKind, Color>{
            ...?fileIconColors,
            ...?other.fileIconColors,
          };
    return FsPickerTheme(
      backgroundColor: other.backgroundColor ?? backgroundColor,
      surfaceColor: other.surfaceColor ?? surfaceColor,
      accentColor: other.accentColor ?? accentColor,
      onAccentColor: other.onAccentColor ?? onAccentColor,
      textColor: other.textColor ?? textColor,
      secondaryTextColor: other.secondaryTextColor ?? secondaryTextColor,
      dividerColor: other.dividerColor ?? dividerColor,
      selectedTileColor: other.selectedTileColor ?? selectedTileColor,
      folderIconColor: other.folderIconColor ?? folderIconColor,
      fileIconColor: other.fileIconColor ?? fileIconColor,
      fileIconColors: mergedFileColors,
      errorColor: other.errorColor ?? errorColor,
      borderRadius: other.borderRadius ?? borderRadius,
      dialogMaxWidth: other.dialogMaxWidth ?? dialogMaxWidth,
      dialogMaxHeight: other.dialogMaxHeight ?? dialogMaxHeight,
      entryIconBuilder: other.entryIconBuilder ?? entryIconBuilder,
      entryBuilder: other.entryBuilder ?? entryBuilder,
    );
  }

  @override
  FsPickerTheme copyWith({
    Color? backgroundColor,
    Color? surfaceColor,
    Color? accentColor,
    Color? onAccentColor,
    Color? textColor,
    Color? secondaryTextColor,
    Color? dividerColor,
    Color? selectedTileColor,
    Color? folderIconColor,
    Color? fileIconColor,
    Map<FsFileIconKind, Color>? fileIconColors,
    Color? errorColor,
    double? borderRadius,
    double? dialogMaxWidth,
    double? dialogMaxHeight,
    FsPickerEntryIconBuilder? entryIconBuilder,
    FsPickerEntryBuilder? entryBuilder,
  }) {
    return FsPickerTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      accentColor: accentColor ?? this.accentColor,
      onAccentColor: onAccentColor ?? this.onAccentColor,
      textColor: textColor ?? this.textColor,
      secondaryTextColor: secondaryTextColor ?? this.secondaryTextColor,
      dividerColor: dividerColor ?? this.dividerColor,
      selectedTileColor: selectedTileColor ?? this.selectedTileColor,
      folderIconColor: folderIconColor ?? this.folderIconColor,
      fileIconColor: fileIconColor ?? this.fileIconColor,
      fileIconColors: fileIconColors ?? this.fileIconColors,
      errorColor: errorColor ?? this.errorColor,
      borderRadius: borderRadius ?? this.borderRadius,
      dialogMaxWidth: dialogMaxWidth ?? this.dialogMaxWidth,
      dialogMaxHeight: dialogMaxHeight ?? this.dialogMaxHeight,
      entryIconBuilder: entryIconBuilder ?? this.entryIconBuilder,
      entryBuilder: entryBuilder ?? this.entryBuilder,
    );
  }

  @override
  FsPickerTheme lerp(covariant ThemeExtension<FsPickerTheme>? other, double t) {
    if (other is! FsPickerTheme) return this;
    return FsPickerTheme(
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t),
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t),
      accentColor: Color.lerp(accentColor, other.accentColor, t),
      onAccentColor: Color.lerp(onAccentColor, other.onAccentColor, t),
      textColor: Color.lerp(textColor, other.textColor, t),
      secondaryTextColor: Color.lerp(
        secondaryTextColor,
        other.secondaryTextColor,
        t,
      ),
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t),
      selectedTileColor: Color.lerp(
        selectedTileColor,
        other.selectedTileColor,
        t,
      ),
      folderIconColor: Color.lerp(folderIconColor, other.folderIconColor, t),
      fileIconColor: Color.lerp(fileIconColor, other.fileIconColor, t),
      fileIconColors: t < 0.5 ? fileIconColors : other.fileIconColors,
      errorColor: Color.lerp(errorColor, other.errorColor, t),
      borderRadius: lerpDouble(borderRadius, other.borderRadius, t),
      dialogMaxWidth: lerpDouble(dialogMaxWidth, other.dialogMaxWidth, t),
      dialogMaxHeight: lerpDouble(dialogMaxHeight, other.dialogMaxHeight, t),
      entryIconBuilder: t < 0.5 ? entryIconBuilder : other.entryIconBuilder,
      entryBuilder: t < 0.5 ? entryBuilder : other.entryBuilder,
    );
  }
}
