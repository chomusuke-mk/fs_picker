import 'package:material_ui/material_ui.dart';

import '../core/fs_entry.dart';
import '../core/fs_file_icon_kind.dart';
import '../core/fs_root.dart';
import 'fs_picker_theme.dart';

/// Visual icon specification resolved for an [FsEntry].
@immutable
class FsFileIconSpec {
  /// Material icon representing the entry type.
  final IconData icon;

  /// Foreground color applied to [icon].
  final Color color;

  /// Creates an [FsFileIconSpec].
  const FsFileIconSpec({required this.icon, required this.color});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsFileIconSpec &&
          runtimeType == other.runtimeType &&
          icon == other.icon &&
          color == other.color;

  @override
  int get hashCode => Object.hash(icon, color);
}

/// Maps [FsEntry] file categories and [FsRootKind] values to Flutter's built-in
/// Material icons and semantic colors without external icon dependencies.
abstract final class FsFileIconResolver {
  /// Resolves the [FsFileIconSpec] for [entry], honoring overrides from
  /// [pickerTheme] when present.
  static FsFileIconSpec resolveEntry(
    FsEntry entry, {
    required ColorScheme colorScheme,
    FsPickerTheme? pickerTheme,
  }) {
    final kind = resolveFsFileIconKind(entry);
    final icon = iconForKind(kind);
    final overrideColor = pickerTheme?.fileIconColors?[kind];
    if (overrideColor != null) {
      return FsFileIconSpec(icon: icon, color: overrideColor);
    }

    if (kind == FsFileIconKind.folder) {
      final folderColor =
          pickerTheme?.folderIconColor ??
          pickerTheme?.accentColor ??
          colorScheme.primary;
      return FsFileIconSpec(icon: icon, color: folderColor);
    }

    final fileColor =
        pickerTheme?.fileIconColor ??
        defaultColorForKind(kind, colorScheme: colorScheme);
    return FsFileIconSpec(icon: icon, color: fileColor);
  }

  /// Returns the distinct Material [IconData] for [kind].
  static IconData iconForKind(FsFileIconKind kind) => switch (kind) {
    FsFileIconKind.folder => Icons.folder_rounded,
    FsFileIconKind.text => Icons.text_snippet_rounded,
    FsFileIconKind.markdown => Icons.article_rounded,
    FsFileIconKind.pdf => Icons.picture_as_pdf_rounded,
    FsFileIconKind.word => Icons.description_rounded,
    FsFileIconKind.spreadsheet => Icons.table_chart_rounded,
    FsFileIconKind.presentation => Icons.slideshow_rounded,
    FsFileIconKind.ebook => Icons.menu_book_rounded,
    FsFileIconKind.audio => Icons.audio_file_rounded,
    FsFileIconKind.playlist => Icons.queue_music_rounded,
    FsFileIconKind.video => Icons.video_file_rounded,
    FsFileIconKind.subtitle => Icons.subtitles_rounded,
    FsFileIconKind.image => Icons.image_rounded,
    FsFileIconKind.vector => Icons.draw_rounded,
    FsFileIconKind.archive => Icons.folder_zip_rounded,
    FsFileIconKind.androidPackage => Icons.android_rounded,
    FsFileIconKind.diskImage => Icons.disc_full_rounded,
    FsFileIconKind.executable => Icons.terminal_rounded,
    FsFileIconKind.code => Icons.code_rounded,
    FsFileIconKind.data => Icons.data_object_rounded,
    FsFileIconKind.database => Icons.storage_rounded,
    FsFileIconKind.font => Icons.font_download_rounded,
    FsFileIconKind.generic => Icons.insert_drive_file_rounded,
  };

  /// Returns the default semantic color for [kind] tuned for readability against
  /// both light and dark Material surfaces.
  static Color defaultColorForKind(
    FsFileIconKind kind, {
    required ColorScheme colorScheme,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return switch (kind) {
      FsFileIconKind.folder => colorScheme.primary,
      FsFileIconKind.text =>
        isDark ? const Color(0xFF90A4AE) : const Color(0xFF546E7A),
      FsFileIconKind.markdown =>
        isDark ? const Color(0xFF4DB6AC) : const Color(0xFF00897B),
      FsFileIconKind.pdf =>
        isDark ? const Color(0xFFEF5350) : const Color(0xFFD32F2F),
      FsFileIconKind.word =>
        isDark ? const Color(0xFF42A5F5) : const Color(0xFF1976D2),
      FsFileIconKind.spreadsheet =>
        isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32),
      FsFileIconKind.presentation =>
        isDark ? const Color(0xFFFFA726) : const Color(0xFFEF6C00),
      FsFileIconKind.ebook =>
        isDark ? const Color(0xFFBCAAA4) : const Color(0xFF6D4C41),
      FsFileIconKind.audio =>
        isDark ? const Color(0xFFBA68C8) : const Color(0xFF8E24AA),
      FsFileIconKind.playlist =>
        isDark ? const Color(0xFFCE93D8) : const Color(0xFF9C27B0),
      FsFileIconKind.video =>
        isDark ? const Color(0xFF26A69A) : const Color(0xFF00796B),
      FsFileIconKind.subtitle =>
        isDark ? const Color(0xFF78909C) : const Color(0xFF455A64),
      FsFileIconKind.image =>
        isDark ? const Color(0xFF29B6F6) : const Color(0xFF0288D1),
      FsFileIconKind.vector =>
        isDark ? const Color(0xFFF06292) : const Color(0xFFD81B60),
      FsFileIconKind.archive =>
        isDark ? const Color(0xFFFFCA28) : const Color(0xFFF9A825),
      FsFileIconKind.androidPackage =>
        isDark ? const Color(0xFF81C784) : const Color(0xFF388E3C),
      FsFileIconKind.diskImage =>
        isDark ? const Color(0xFF90A4AE) : const Color(0xFF546E7A),
      FsFileIconKind.executable =>
        isDark ? const Color(0xFF78909C) : const Color(0xFF37474F),
      FsFileIconKind.code =>
        isDark ? const Color(0xFF7986CB) : const Color(0xFF3949AB),
      FsFileIconKind.data =>
        isDark ? const Color(0xFF9CCC65) : const Color(0xFF689F38),
      FsFileIconKind.database =>
        isDark ? const Color(0xFF9575CD) : const Color(0xFF5E35B1),
      FsFileIconKind.font =>
        isDark ? const Color(0xFFF48FB1) : const Color(0xFFC2185B),
      FsFileIconKind.generic => colorScheme.onSurfaceVariant,
    };
  }

  /// Resolves the icon representing a storage root [kind].
  static IconData resolveRootIcon(FsRootKind kind) => switch (kind) {
    FsRootKind.filesystem => Icons.dns_rounded,
    FsRootKind.internalStorage => Icons.phone_android_rounded,
    FsRootKind.externalStorage => Icons.sd_storage_rounded,
    FsRootKind.drive => Icons.dns_rounded,
    FsRootKind.home => Icons.home_rounded,
    FsRootKind.appStorage => Icons.folder_special_rounded,
    FsRootKind.opfs => Icons.public_rounded,
    FsRootKind.custom => Icons.folder_rounded,
  };
}
