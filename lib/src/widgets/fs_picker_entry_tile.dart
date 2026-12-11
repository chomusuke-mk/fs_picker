import 'package:material_ui/material_ui.dart';

import '../core/fs_entry.dart';
import '../core/fs_file_icon_kind.dart';
import '../core/fs_picker_mode.dart';
import 'fs_file_icon_resolver.dart';
import 'fs_picker_theme.dart';

/// List row rendering an [FsEntry] with type-specific icon, optional selection
/// control, symlink badge, and size/modification metadata.
class FsPickerEntryTile extends StatelessWidget {
  /// Filesystem entry displayed by this row.
  final FsEntry entry;

  /// Active picker mode controlling interaction semantics.
  final FsPickerMode mode;

  /// Whether multi-selection checkboxes should be displayed.
  final bool allowMultiple;

  /// Whether [entry] is currently selected.
  final bool isSelected;

  /// Whether [entry] can be selected under the active filter and mode.
  final bool isSelectable;

  /// Whether file size and modification timestamp should be shown.
  final bool showMetadata;

  /// Resolved theme overrides.
  final FsPickerTheme pickerTheme;

  /// Primary text color.
  final Color textColor;

  /// Secondary subtitle/metadata text color.
  final Color secondaryTextColor;

  /// Accent color for selection controls and highlights.
  final Color accentColor;

  /// Selected row background tint.
  final Color selectedTileColor;

  /// Invoked when the row is tapped (enters directory or selects/confirms file).
  final VoidCallback? onTap;

  /// Invoked when an explicit checkbox / selection indicator on a directory or
  /// multi-select file is toggled.
  final VoidCallback? onToggleSelect;

  /// Creates an [FsPickerEntryTile].
  const FsPickerEntryTile({
    super.key,
    required this.entry,
    required this.mode,
    required this.allowMultiple,
    required this.isSelected,
    required this.isSelectable,
    required this.showMetadata,
    required this.pickerTheme,
    required this.textColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.selectedTileColor,
    this.onTap,
    this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    final customRow = pickerTheme.entryBuilder?.call(
      context,
      entry,
      isSelected,
      isSelectable,
      onTap,
    );
    if (customRow != null) {
      return customRow;
    }

    final colorScheme = Theme.of(context).colorScheme;
    final kind = resolveFsFileIconKind(entry);
    final customIcon = pickerTheme.entryIconBuilder?.call(context, entry, kind);
    final iconSpec = FsFileIconResolver.resolveEntry(
      entry,
      colorScheme: colorScheme,
      pickerTheme: pickerTheme,
    );

    final isInteractive = entry.isDirectory || isSelectable;
    final opacity = isInteractive ? (entry.isHidden ? 0.72 : 1.0) : 0.42;
    final radius = pickerTheme.borderRadius ?? 12.0;

    final showSelectionCheckbox =
        isSelectable &&
        (allowMultiple ||
            (entry.isFile && mode != FsPickerMode.folder) ||
            (entry.isDirectory && mode == FsPickerMode.any));

    final subtitleText = _buildSubtitle();

    Widget leadingIcon =
        customIcon ??
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconSpec.color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular((radius - 2).clamp(4.0, 14.0)),
          ),
          alignment: Alignment.center,
          child: Icon(
            iconSpec.icon,
            color: iconSpec.color,
            size: 22,
          ),
        );

    if (entry.isSymlink) {
      leadingIcon = Stack(
        clipBehavior: Clip.none,
        children: [
          leadingIcon,
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shortcut_rounded,
                size: 11,
                color: secondaryTextColor,
              ),
            ),
          ),
        ],
      );
    }

    Widget? trailing;
    if (showSelectionCheckbox) {
      if (allowMultiple) {
        trailing = Checkbox(
          value: isSelected,
          activeColor: accentColor,
          checkColor: pickerTheme.onAccentColor ?? colorScheme.onPrimary,
          onChanged: isSelectable ? (_) => onToggleSelect?.call() : null,
        );
      } else if (isSelected) {
        trailing = Icon(
          Icons.check_circle_rounded,
          color: accentColor,
          size: 20,
        );
      }
    } else if (entry.isDirectory) {
      trailing = Icon(
        Icons.chevron_right_rounded,
        color: secondaryTextColor,
        size: 20,
      );
    }

    return Opacity(
      opacity: opacity,
      child: Material(
        color: isSelected ? selectedTileColor : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isInteractive ? onTap : null,
          onLongPress: (isSelectable && onToggleSelect != null)
              ? onToggleSelect
              : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: Row(
              children: [
                leadingIcon,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: textColor,
                          fontWeight: isSelected || entry.isDirectory
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (subtitleText != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: secondaryTextColor),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _buildSubtitle() {
    if (!showMetadata || entry.isDirectory) return null;
    final parts = <String>[];
    if (entry.size != null) {
      parts.add(formatByteSize(entry.size!));
    }
    if (entry.modifiedAt != null) {
      parts.add(formatTimestamp(entry.modifiedAt!));
    }
    if (parts.isEmpty) return null;
    return parts.join('  •  ');
  }

  /// Formats [bytes] into human-readable units without external dependencies.
  static String formatByteSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = ['KB', 'MB', 'GB', 'TB'];
    var value = bytes / 1024.0;
    var unitIndex = 0;
    while (value >= 1024.0 && unitIndex < units.length - 1) {
      value /= 1024.0;
      unitIndex++;
    }
    final formatted = value >= 100
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$formatted ${units[unitIndex]}';
  }

  /// Formats [timestamp] in `YYYY-MM-DD HH:mm` local time without `intl`.
  static String formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }
}
