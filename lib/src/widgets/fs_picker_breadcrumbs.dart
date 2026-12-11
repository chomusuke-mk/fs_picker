import 'package:material_ui/material_ui.dart';

import '../core/fs_path.dart';
import '../core/fs_root.dart';
import '../l10n/fs_picker_strings.dart';
import 'fs_file_icon_resolver.dart';

/// Horizontally scrollable breadcrumb navigation bar for [FsBreadcrumbSegment]s.
class FsPickerBreadcrumbs extends StatelessWidget {
  /// Ordered path segments from root to the active directory.
  final List<FsBreadcrumbSegment> segments;

  /// Active storage root used to render an icon and localized root label.
  final FsRoot? activeRoot;

  /// Localized string catalog used to resolve root labels.
  final FsPickerStrings strings;

  /// Accent color applied to the active (last) breadcrumb segment.
  final Color accentColor;

  /// Primary text color for clickable parent segments.
  final Color textColor;

  /// Secondary color for chevrons.
  final Color secondaryTextColor;

  /// Callback invoked when the user taps a breadcrumb segment.
  final ValueChanged<String> onSelectPath;

  /// Creates an [FsPickerBreadcrumbs] bar.
  const FsPickerBreadcrumbs({
    super.key,
    required this.segments,
    required this.activeRoot,
    required this.strings,
    required this.accentColor,
    required this.textColor,
    required this.secondaryTextColor,
    required this.onSelectPath,
  });

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: Directionality.of(context) == TextDirection.rtl,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: secondaryTextColor,
                ),
              ),
            _BreadcrumbChip(
              segment: segments[i],
              isFirst: i == 0,
              isLast: i == segments.length - 1,
              activeRoot: activeRoot,
              strings: strings,
              accentColor: accentColor,
              textColor: textColor,
              onTap: i == segments.length - 1
                  ? null
                  : () => onSelectPath(segments[i].path),
            ),
          ],
        ],
      ),
    );
  }
}

class _BreadcrumbChip extends StatelessWidget {
  final FsBreadcrumbSegment segment;
  final bool isFirst;
  final bool isLast;
  final FsRoot? activeRoot;
  final FsPickerStrings strings;
  final Color accentColor;
  final Color textColor;
  final VoidCallback? onTap;

  const _BreadcrumbChip({
    required this.segment,
    required this.isFirst,
    required this.isLast,
    required this.activeRoot,
    required this.strings,
    required this.accentColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final root = activeRoot;
    final showRootBadge = isFirst && root != null && segment.path == root.path;
    final label = showRootBadge ? strings.resolveRootLabel(root) : segment.label;
    final labelColor = isLast ? accentColor : textColor;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showRootBadge) ...[
              Icon(
                FsFileIconResolver.resolveRootIcon(root.kind),
                size: 16,
                color: labelColor,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: labelColor,
                fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
