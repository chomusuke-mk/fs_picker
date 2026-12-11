/// Pure-Dart filesystem abstraction, path utilities, filtering, sorting,
/// icon-kind classification, and zero-dependency 91-language localization
/// primitives for `fs_picker`.
///
/// This library has **zero** `package:flutter` imports and can be used in pure
/// Dart CLI tools, isolates, background workers, or unit tests.
library;

export 'src/core/fs_backend.dart';
export 'src/core/fs_backend_memory.dart';
export 'src/core/fs_backend_platform.dart';
export 'src/core/fs_entry.dart';
export 'src/core/fs_file_icon_kind.dart';
export 'src/core/fs_filter.dart';
export 'src/core/fs_path.dart';
export 'src/core/fs_picker_mode.dart';
export 'src/core/fs_root.dart';
export 'src/core/fs_sort.dart';
export 'src/l10n/fs_picker_localizations.dart';
export 'src/l10n/fs_picker_strings.dart';
