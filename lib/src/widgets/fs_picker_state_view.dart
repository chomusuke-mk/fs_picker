import 'package:material_ui/material_ui.dart';

import '../core/fs_backend.dart';
import '../l10n/fs_picker_strings.dart';

/// Kind of non-list state displayed inside `FsPickerView`.
enum FsPickerStateKind {
  /// Browser OPFS is unavailable or restricted in the current context.
  unsupported,

  /// Directory read failed due to OS / origin permission denial.
  accessDenied,

  /// General directory read or path-missing failure.
  error,

  /// Directory loaded cleanly, but zero entries match the current filters.
  empty,
}

/// Centered explanatory placeholder shown when browsing cannot display items
/// (Web OPFS unsupported, access denied, I/O error, or empty/no-match folder).
class FsPickerStateView extends StatelessWidget {
  /// State category determining icon, headline, description, and actions.
  final FsPickerStateKind kind;

  /// Localized string catalog.
  final FsPickerStrings strings;

  /// Optional technical diagnostic message (e.g. OPFS unavailability reason).
  final String? diagnosticMessage;

  /// Whether the empty state is caused by active search/type filters rather
  /// than an empty folder.
  final bool hasActiveSearchOrFilter;

  /// Whether navigating up is currently possible.
  final bool canNavigateUp;

  /// Whether the active filter can be cleared by the user.
  final bool canClearFilter;

  /// Primary text color.
  final Color textColor;

  /// Secondary text color.
  final Color secondaryTextColor;

  /// Accent color for action buttons.
  final Color accentColor;

  /// Error highlight color for denied/error/unsupported icons.
  final Color errorColor;

  /// Invoked when the user taps Go Up in error/denied states.
  final VoidCallback? onNavigateUp;

  /// Invoked when the user taps Retry.
  final VoidCallback? onRetry;

  /// Invoked when the user taps Clear in a filtered-empty state.
  final VoidCallback? onClearFilter;

  /// Creates an [FsPickerStateView].
  const FsPickerStateView({
    super.key,
    required this.kind,
    required this.strings,
    this.diagnosticMessage,
    this.hasActiveSearchOrFilter = false,
    this.canNavigateUp = false,
    this.canClearFilter = false,
    required this.textColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.errorColor,
    this.onNavigateUp,
    this.onRetry,
    this.onClearFilter,
  });

  /// Builds an [FsPickerStateView] matching [exception].
  factory FsPickerStateView.fromException({
    Key? key,
    required FsAccessException exception,
    required FsPickerStrings strings,
    required bool canNavigateUp,
    required Color textColor,
    required Color secondaryTextColor,
    required Color accentColor,
    required Color errorColor,
    VoidCallback? onNavigateUp,
    VoidCallback? onRetry,
  }) {
    final stateKind = switch (exception.kind) {
      FsAccessErrorKind.unsupported => FsPickerStateKind.unsupported,
      FsAccessErrorKind.permissionDenied => FsPickerStateKind.accessDenied,
      FsAccessErrorKind.notFound ||
      FsAccessErrorKind.ioError => FsPickerStateKind.error,
    };
    return FsPickerStateView(
      key: key,
      kind: stateKind,
      strings: strings,
      diagnosticMessage: exception.message,
      canNavigateUp: canNavigateUp,
      textColor: textColor,
      secondaryTextColor: secondaryTextColor,
      accentColor: accentColor,
      errorColor: errorColor,
      onNavigateUp: onNavigateUp,
      onRetry: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final IconData icon;
    final Color iconColor;
    final String title;
    final String? subtitle;
    final Key stateKey;

    switch (kind) {
      case FsPickerStateKind.unsupported:
        stateKey = const Key('fs_picker_unsupported_view');
        icon = Icons.web_asset_off_rounded;
        iconColor = errorColor;
        title = strings.opfsUnsupportedTitle;
        subtitle = diagnosticMessage != null && diagnosticMessage!.trim().isNotEmpty
            ? '${strings.opfsUnsupportedDescription}\n\n$diagnosticMessage'
            : strings.opfsUnsupportedDescription;
      case FsPickerStateKind.accessDenied:
        stateKey = const Key('fs_picker_access_denied_view');
        icon = Icons.lock_outline_rounded;
        iconColor = errorColor;
        title = strings.accessDeniedTitle;
        subtitle = strings.accessDeniedDescription;
      case FsPickerStateKind.error:
        stateKey = const Key('fs_picker_error_view');
        icon = Icons.error_outline_rounded;
        iconColor = errorColor;
        title = strings.errorTitle;
        subtitle = diagnosticMessage;
      case FsPickerStateKind.empty:
        stateKey = const Key('fs_picker_empty_view');
        icon = hasActiveSearchOrFilter
            ? Icons.filter_list_off_rounded
            : Icons.folder_open_rounded;
        iconColor = secondaryTextColor.withValues(alpha: 0.7);
        title = hasActiveSearchOrFilter
            ? strings.noMatchingItems
            : strings.emptyFolder;
        subtitle = null;
    }

    return Center(
      key: stateKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 52, color: iconColor),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null && subtitle.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: secondaryTextColor,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (canNavigateUp &&
                      onNavigateUp != null &&
                      (kind == FsPickerStateKind.accessDenied ||
                          kind == FsPickerStateKind.error))
                    OutlinedButton.icon(
                      onPressed: onNavigateUp,
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                      label: Text(strings.up),
                    ),
                  if (onRetry != null && kind != FsPickerStateKind.empty)
                    FilledButton.tonalIcon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(strings.retry),
                      style: FilledButton.styleFrom(
                        foregroundColor: accentColor,
                      ),
                    ),
                  if (kind == FsPickerStateKind.empty &&
                      hasActiveSearchOrFilter &&
                      canClearFilter &&
                      onClearFilter != null)
                    OutlinedButton.icon(
                      onPressed: onClearFilter,
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      label: Text(strings.clear),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
