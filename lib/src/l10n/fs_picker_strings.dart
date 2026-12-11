import 'dart:convert';

import 'package:meta/meta.dart';

import '../core/fs_root.dart';

/// Immutable UI string catalog for `fs_picker`.
///
/// Every field defaults to English and can be customized selectively via
/// [copyWith], loaded from a map or JSONC via [FsPickerStrings.fromMap] /
/// [FsPickerStrings.fromJsonc], or resolved automatically for 91 languages
/// through [FsPickerLocalizations].
@immutable
class FsPickerStrings {
  /// Default header title when picking a folder.
  final String selectFolderTitle;

  /// Default header title when picking a single file.
  final String selectFileTitle;

  /// Default header title when picking multiple files.
  final String selectFilesTitle;

  /// Default header title when picking either files or folders.
  final String selectAnyTitle;

  /// Confirm button label in folder selection mode.
  final String confirmFolder;

  /// Confirm button label for a single file or item.
  final String confirmFile;

  /// Confirm button label when multiple items are selected; `{count}` is
  /// replaced with the selection count.
  final String confirmFilesCount;

  /// Cancel / dismiss button label.
  final String cancel;

  /// Navigate-back history button tooltip and label.
  final String back;

  /// Navigate-forward history button tooltip and label.
  final String forward;

  /// Navigate-up button tooltip and label.
  final String up;

  /// Refresh button tooltip.
  final String refresh;

  /// Retry button label shown in error/denied states.
  final String retry;

  /// Create button label in the new-folder dialog.
  final String create;

  /// Clear button label in the filter dialog or active filter bar.
  final String clear;

  /// Apply button label in the filter dialog.
  final String apply;

  /// Hint text inside the search field.
  final String searchHint;

  /// Title and tooltip for the file-type filter action.
  final String filterTitle;

  /// Filter preset chip label for matching all files.
  final String filterAll;

  /// Filter preset chip label for audio files.
  final String filterAudio;

  /// Filter preset chip label for video files.
  final String filterVideo;

  /// Filter preset chip label for image files.
  final String filterImage;

  /// Filter preset chip label for document files.
  final String filterDocument;

  /// Filter preset chip label for archive files.
  final String filterArchive;

  /// Input hint for custom comma-separated extensions.
  final String filterCustomHint;

  /// Menu/tooltip label to display hidden dotfiles and system entries.
  final String showHidden;

  /// Menu/tooltip label to hide dotfiles and system entries.
  final String hideHidden;

  /// Sort menu tooltip and header.
  final String sortBy;

  /// Sort field label for entry name.
  final String sortName;

  /// Sort field label for byte size.
  final String sortSize;

  /// Sort field label for modification date.
  final String sortModified;

  /// Sort field label for file extension/type.
  final String sortType;

  /// Toggle label keeping folders above files while sorting.
  final String foldersFirst;

  /// New folder action tooltip and dialog title.
  final String newFolder;

  /// Text field hint in the new-folder dialog.
  final String newFolderNameHint;

  /// Validation message when a new folder name is empty or invalid.
  final String invalidFolderName;

  /// Empty directory state title.
  final String emptyFolder;

  /// Empty state title when search or filter hides all entries.
  final String noMatchingItems;

  /// Permission-denied state title.
  final String accessDeniedTitle;

  /// Permission-denied state explanatory message.
  final String accessDeniedDescription;

  /// Web OPFS unsupported state title.
  final String opfsUnsupportedTitle;

  /// Web OPFS unsupported state explanatory message.
  final String opfsUnsupportedDescription;

  /// General directory load failure title.
  final String errorTitle;

  /// Fallback label for generic storage roots.
  final String rootStorage;

  /// Localized label for [FsRootKind.internalStorage].
  final String rootInternalStorage;

  /// Localized label for [FsRootKind.externalStorage].
  final String rootExternalStorage;

  /// Localized label for [FsRootKind.filesystem].
  final String rootFilesystem;

  /// Localized label for [FsRootKind.home].
  final String rootHome;

  /// Localized label for [FsRootKind.appStorage].
  final String rootAppStorage;

  /// Localized label for [FsRootKind.opfs].
  final String rootOpfs;

  /// Creates an [FsPickerStrings] instance, defaulting any omitted field to
  /// its English text.
  const FsPickerStrings({
    this.selectFolderTitle = 'Select folder',
    this.selectFileTitle = 'Select file',
    this.selectFilesTitle = 'Select files',
    this.selectAnyTitle = 'Select item',
    this.confirmFolder = 'Select this folder',
    this.confirmFile = 'Select',
    this.confirmFilesCount = 'Select ({count})',
    this.cancel = 'Cancel',
    this.back = 'Back',
    this.forward = 'Forward',
    this.up = 'Up',
    this.refresh = 'Refresh',
    this.retry = 'Retry',
    this.create = 'Create',
    this.clear = 'Clear',
    this.apply = 'Apply',
    this.searchHint = 'Search files and folders',
    this.filterTitle = 'Filter by type',
    this.filterAll = 'All files',
    this.filterAudio = 'Audio',
    this.filterVideo = 'Video',
    this.filterImage = 'Images',
    this.filterDocument = 'Documents',
    this.filterArchive = 'Archives',
    this.filterCustomHint = 'Extensions (e.g. mp3, flac)',
    this.showHidden = 'Show hidden files',
    this.hideHidden = 'Hide hidden files',
    this.sortBy = 'Sort by',
    this.sortName = 'Name',
    this.sortSize = 'Size',
    this.sortModified = 'Modified',
    this.sortType = 'Type',
    this.foldersFirst = 'Folders first',
    this.newFolder = 'New folder',
    this.newFolderNameHint = 'Folder name',
    this.invalidFolderName = 'Invalid folder name',
    this.emptyFolder = 'This folder is empty',
    this.noMatchingItems = 'No matching files or folders',
    this.accessDeniedTitle = 'Access denied',
    this.accessDeniedDescription =
        'Permission to open this directory was denied.',
    this.opfsUnsupportedTitle = 'OPFS is not supported',
    this.opfsUnsupportedDescription =
        'This browser cannot browse the Origin Private File System (OPFS) in the current context.',
    this.errorTitle = 'Could not open folder',
    this.rootStorage = 'Storage',
    this.rootInternalStorage = 'Internal storage',
    this.rootExternalStorage = 'External storage',
    this.rootFilesystem = 'Filesystem',
    this.rootHome = 'Home',
    this.rootAppStorage = 'App storage',
    this.rootOpfs = 'Browser storage (OPFS)',
  });

  /// Default English strings catalog.
  static const FsPickerStrings english = FsPickerStrings();

  /// Formats [confirmFilesCount] replacing `{count}` with [count].
  String formatConfirmFilesCount(int count) =>
      confirmFilesCount.replaceAll('{count}', '$count');

  /// Resolves the localized display label for [root], preferring `root.label`
  /// when explicitly provided.
  String resolveRootLabel(FsRoot root) {
    final explicit = root.label;
    if (explicit != null && explicit.trim().isNotEmpty) {
      return explicit;
    }
    return switch (root.kind) {
      FsRootKind.filesystem => rootFilesystem,
      FsRootKind.internalStorage => rootInternalStorage,
      FsRootKind.externalStorage => rootExternalStorage,
      FsRootKind.drive => rootStorage,
      FsRootKind.home => rootHome,
      FsRootKind.appStorage => rootAppStorage,
      FsRootKind.opfs => rootOpfs,
      FsRootKind.custom => rootStorage,
    };
  }

  /// Creates an [FsPickerStrings] from a `Map<String, String>` supporting both
  /// `camelCase` and `snake_case` keys. Missing or blank entries fall back to
  /// [fallback].
  factory FsPickerStrings.fromMap(
    Map<String, String> map, {
    FsPickerStrings fallback = english,
  }) {
    String pick(String camel, String snake, String defaultVal) {
      final v1 = map[camel]?.trim();
      if (v1 != null && v1.isNotEmpty) return v1;
      final v2 = map[snake]?.trim();
      if (v2 != null && v2.isNotEmpty) return v2;
      return defaultVal;
    }

    return FsPickerStrings(
      selectFolderTitle: pick(
        'selectFolderTitle',
        'select_folder_title',
        fallback.selectFolderTitle,
      ),
      selectFileTitle: pick(
        'selectFileTitle',
        'select_file_title',
        fallback.selectFileTitle,
      ),
      selectFilesTitle: pick(
        'selectFilesTitle',
        'select_files_title',
        fallback.selectFilesTitle,
      ),
      selectAnyTitle: pick(
        'selectAnyTitle',
        'select_any_title',
        fallback.selectAnyTitle,
      ),
      confirmFolder: pick(
        'confirmFolder',
        'confirm_folder',
        fallback.confirmFolder,
      ),
      confirmFile: pick('confirmFile', 'confirm_file', fallback.confirmFile),
      confirmFilesCount: pick(
        'confirmFilesCount',
        'confirm_files_count',
        fallback.confirmFilesCount,
      ),
      cancel: pick('cancel', 'cancel', fallback.cancel),
      back: pick('back', 'back', fallback.back),
      forward: pick('forward', 'forward', fallback.forward),
      up: pick('up', 'up', fallback.up),
      refresh: pick('refresh', 'refresh', fallback.refresh),
      retry: pick('retry', 'retry', fallback.retry),
      create: pick('create', 'create', fallback.create),
      clear: pick('clear', 'clear', fallback.clear),
      apply: pick('apply', 'apply', fallback.apply),
      searchHint: pick('searchHint', 'search_hint', fallback.searchHint),
      filterTitle: pick('filterTitle', 'filter_title', fallback.filterTitle),
      filterAll: pick('filterAll', 'filter_all', fallback.filterAll),
      filterAudio: pick('filterAudio', 'filter_audio', fallback.filterAudio),
      filterVideo: pick('filterVideo', 'filter_video', fallback.filterVideo),
      filterImage: pick('filterImage', 'filter_image', fallback.filterImage),
      filterDocument: pick(
        'filterDocument',
        'filter_document',
        fallback.filterDocument,
      ),
      filterArchive: pick(
        'filterArchive',
        'filter_archive',
        fallback.filterArchive,
      ),
      filterCustomHint: pick(
        'filterCustomHint',
        'filter_custom_hint',
        fallback.filterCustomHint,
      ),
      showHidden: pick('showHidden', 'show_hidden', fallback.showHidden),
      hideHidden: pick('hideHidden', 'hide_hidden', fallback.hideHidden),
      sortBy: pick('sortBy', 'sort_by', fallback.sortBy),
      sortName: pick('sortName', 'sort_name', fallback.sortName),
      sortSize: pick('sortSize', 'sort_size', fallback.sortSize),
      sortModified: pick(
        'sortModified',
        'sort_modified',
        fallback.sortModified,
      ),
      sortType: pick('sortType', 'sort_type', fallback.sortType),
      foldersFirst: pick(
        'foldersFirst',
        'folders_first',
        fallback.foldersFirst,
      ),
      newFolder: pick('newFolder', 'new_folder', fallback.newFolder),
      newFolderNameHint: pick(
        'newFolderNameHint',
        'new_folder_name_hint',
        fallback.newFolderNameHint,
      ),
      invalidFolderName: pick(
        'invalidFolderName',
        'invalid_folder_name',
        fallback.invalidFolderName,
      ),
      emptyFolder: pick('emptyFolder', 'empty_folder', fallback.emptyFolder),
      noMatchingItems: pick(
        'noMatchingItems',
        'no_matching_items',
        fallback.noMatchingItems,
      ),
      accessDeniedTitle: pick(
        'accessDeniedTitle',
        'access_denied_title',
        fallback.accessDeniedTitle,
      ),
      accessDeniedDescription: pick(
        'accessDeniedDescription',
        'access_denied_description',
        fallback.accessDeniedDescription,
      ),
      opfsUnsupportedTitle: pick(
        'opfsUnsupportedTitle',
        'opfs_unsupported_title',
        fallback.opfsUnsupportedTitle,
      ),
      opfsUnsupportedDescription: pick(
        'opfsUnsupportedDescription',
        'opfs_unsupported_description',
        fallback.opfsUnsupportedDescription,
      ),
      errorTitle: pick('errorTitle', 'error_title', fallback.errorTitle),
      rootStorage: pick('rootStorage', 'root_storage', fallback.rootStorage),
      rootInternalStorage: pick(
        'rootInternalStorage',
        'root_internal_storage',
        fallback.rootInternalStorage,
      ),
      rootExternalStorage: pick(
        'rootExternalStorage',
        'root_external_storage',
        fallback.rootExternalStorage,
      ),
      rootFilesystem: pick(
        'rootFilesystem',
        'root_filesystem',
        fallback.rootFilesystem,
      ),
      rootHome: pick('rootHome', 'root_home', fallback.rootHome),
      rootAppStorage: pick(
        'rootAppStorage',
        'root_app_storage',
        fallback.rootAppStorage,
      ),
      rootOpfs: pick('rootOpfs', 'root_opfs', fallback.rootOpfs),
    );
  }

  /// Parses a JSON or JSONC (`//`, `/* ... */`, trailing commas) string into
  /// an [FsPickerStrings] catalog without external dependencies.
  factory FsPickerStrings.fromJsonc(
    String jsoncSource, {
    FsPickerStrings fallback = english,
  }) {
    final decoded = decodeJsonc(jsoncSource);
    if (decoded is! Map) {
      throw const FormatException('Expected a JSON object at top level.');
    }
    final stringMap = <String, String>{};
    decoded.forEach((key, value) {
      if (key != null && value != null) {
        stringMap[key.toString()] = value.toString();
      }
    });
    return FsPickerStrings.fromMap(stringMap, fallback: fallback);
  }

  /// Strips single-line `//`, multi-line `/* ... */` comments, and trailing
  /// commas from [input], then decodes via `dart:convert`.
  static dynamic decodeJsonc(String input) {
    final sb = StringBuffer();
    final len = input.length;
    var inString = false;
    var escaped = false;
    var i = 0;

    while (i < len) {
      final ch = input.codeUnitAt(i);
      if (inString) {
        sb.writeCharCode(ch);
        if (escaped) {
          escaped = false;
        } else if (ch == 0x5C) {
          escaped = true;
        } else if (ch == 0x22) {
          inString = false;
        }
        i++;
      } else {
        if (ch == 0x22) {
          inString = true;
          sb.writeCharCode(ch);
          i++;
        } else if (ch == 0x2F && i + 1 < len) {
          final next = input.codeUnitAt(i + 1);
          if (next == 0x2F) {
            i += 2;
            while (i < len &&
                input.codeUnitAt(i) != 0x0A &&
                input.codeUnitAt(i) != 0x0D) {
              i++;
            }
          } else if (next == 0x2A) {
            i += 2;
            while (i + 1 < len &&
                !(input.codeUnitAt(i) == 0x2A &&
                    input.codeUnitAt(i + 1) == 0x2F)) {
              i++;
            }
            i += 2;
          } else {
            sb.writeCharCode(ch);
            i++;
          }
        } else {
          sb.writeCharCode(ch);
          i++;
        }
      }
    }

    final cleaned = sb.toString().replaceAllMapped(
      RegExp(r',\s*([}\]])'),
      (match) => match.group(1)!,
    );
    return jsonDecode(cleaned);
  }

  /// Returns a copy of this string catalog with specified fields replaced.
  FsPickerStrings copyWith({
    String? selectFolderTitle,
    String? selectFileTitle,
    String? selectFilesTitle,
    String? selectAnyTitle,
    String? confirmFolder,
    String? confirmFile,
    String? confirmFilesCount,
    String? cancel,
    String? back,
    String? forward,
    String? up,
    String? refresh,
    String? retry,
    String? create,
    String? clear,
    String? apply,
    String? searchHint,
    String? filterTitle,
    String? filterAll,
    String? filterAudio,
    String? filterVideo,
    String? filterImage,
    String? filterDocument,
    String? filterArchive,
    String? filterCustomHint,
    String? showHidden,
    String? hideHidden,
    String? sortBy,
    String? sortName,
    String? sortSize,
    String? sortModified,
    String? sortType,
    String? foldersFirst,
    String? newFolder,
    String? newFolderNameHint,
    String? invalidFolderName,
    String? emptyFolder,
    String? noMatchingItems,
    String? accessDeniedTitle,
    String? accessDeniedDescription,
    String? opfsUnsupportedTitle,
    String? opfsUnsupportedDescription,
    String? errorTitle,
    String? rootStorage,
    String? rootInternalStorage,
    String? rootExternalStorage,
    String? rootFilesystem,
    String? rootHome,
    String? rootAppStorage,
    String? rootOpfs,
  }) {
    return FsPickerStrings(
      selectFolderTitle: selectFolderTitle ?? this.selectFolderTitle,
      selectFileTitle: selectFileTitle ?? this.selectFileTitle,
      selectFilesTitle: selectFilesTitle ?? this.selectFilesTitle,
      selectAnyTitle: selectAnyTitle ?? this.selectAnyTitle,
      confirmFolder: confirmFolder ?? this.confirmFolder,
      confirmFile: confirmFile ?? this.confirmFile,
      confirmFilesCount: confirmFilesCount ?? this.confirmFilesCount,
      cancel: cancel ?? this.cancel,
      back: back ?? this.back,
      forward: forward ?? this.forward,
      up: up ?? this.up,
      refresh: refresh ?? this.refresh,
      retry: retry ?? this.retry,
      create: create ?? this.create,
      clear: clear ?? this.clear,
      apply: apply ?? this.apply,
      searchHint: searchHint ?? this.searchHint,
      filterTitle: filterTitle ?? this.filterTitle,
      filterAll: filterAll ?? this.filterAll,
      filterAudio: filterAudio ?? this.filterAudio,
      filterVideo: filterVideo ?? this.filterVideo,
      filterImage: filterImage ?? this.filterImage,
      filterDocument: filterDocument ?? this.filterDocument,
      filterArchive: filterArchive ?? this.filterArchive,
      filterCustomHint: filterCustomHint ?? this.filterCustomHint,
      showHidden: showHidden ?? this.showHidden,
      hideHidden: hideHidden ?? this.hideHidden,
      sortBy: sortBy ?? this.sortBy,
      sortName: sortName ?? this.sortName,
      sortSize: sortSize ?? this.sortSize,
      sortModified: sortModified ?? this.sortModified,
      sortType: sortType ?? this.sortType,
      foldersFirst: foldersFirst ?? this.foldersFirst,
      newFolder: newFolder ?? this.newFolder,
      newFolderNameHint: newFolderNameHint ?? this.newFolderNameHint,
      invalidFolderName: invalidFolderName ?? this.invalidFolderName,
      emptyFolder: emptyFolder ?? this.emptyFolder,
      noMatchingItems: noMatchingItems ?? this.noMatchingItems,
      accessDeniedTitle: accessDeniedTitle ?? this.accessDeniedTitle,
      accessDeniedDescription:
          accessDeniedDescription ?? this.accessDeniedDescription,
      opfsUnsupportedTitle: opfsUnsupportedTitle ?? this.opfsUnsupportedTitle,
      opfsUnsupportedDescription:
          opfsUnsupportedDescription ?? this.opfsUnsupportedDescription,
      errorTitle: errorTitle ?? this.errorTitle,
      rootStorage: rootStorage ?? this.rootStorage,
      rootInternalStorage: rootInternalStorage ?? this.rootInternalStorage,
      rootExternalStorage: rootExternalStorage ?? this.rootExternalStorage,
      rootFilesystem: rootFilesystem ?? this.rootFilesystem,
      rootHome: rootHome ?? this.rootHome,
      rootAppStorage: rootAppStorage ?? this.rootAppStorage,
      rootOpfs: rootOpfs ?? this.rootOpfs,
    );
  }

  /// Exposes all localized entries keyed by `camelCase` field name.
  Map<String, String> toMap() => <String, String>{
    'selectFolderTitle': selectFolderTitle,
    'selectFileTitle': selectFileTitle,
    'selectFilesTitle': selectFilesTitle,
    'selectAnyTitle': selectAnyTitle,
    'confirmFolder': confirmFolder,
    'confirmFile': confirmFile,
    'confirmFilesCount': confirmFilesCount,
    'cancel': cancel,
    'back': back,
    'forward': forward,
    'up': up,
    'refresh': refresh,
    'retry': retry,
    'create': create,
    'clear': clear,
    'apply': apply,
    'searchHint': searchHint,
    'filterTitle': filterTitle,
    'filterAll': filterAll,
    'filterAudio': filterAudio,
    'filterVideo': filterVideo,
    'filterImage': filterImage,
    'filterDocument': filterDocument,
    'filterArchive': filterArchive,
    'filterCustomHint': filterCustomHint,
    'showHidden': showHidden,
    'hideHidden': hideHidden,
    'sortBy': sortBy,
    'sortName': sortName,
    'sortSize': sortSize,
    'sortModified': sortModified,
    'sortType': sortType,
    'foldersFirst': foldersFirst,
    'newFolder': newFolder,
    'newFolderNameHint': newFolderNameHint,
    'invalidFolderName': invalidFolderName,
    'emptyFolder': emptyFolder,
    'noMatchingItems': noMatchingItems,
    'accessDeniedTitle': accessDeniedTitle,
    'accessDeniedDescription': accessDeniedDescription,
    'opfsUnsupportedTitle': opfsUnsupportedTitle,
    'opfsUnsupportedDescription': opfsUnsupportedDescription,
    'errorTitle': errorTitle,
    'rootStorage': rootStorage,
    'rootInternalStorage': rootInternalStorage,
    'rootExternalStorage': rootExternalStorage,
    'rootFilesystem': rootFilesystem,
    'rootHome': rootHome,
    'rootAppStorage': rootAppStorage,
    'rootOpfs': rootOpfs,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FsPickerStrings || runtimeType != other.runtimeType) {
      return false;
    }
    return selectFolderTitle == other.selectFolderTitle &&
        selectFileTitle == other.selectFileTitle &&
        selectFilesTitle == other.selectFilesTitle &&
        selectAnyTitle == other.selectAnyTitle &&
        confirmFolder == other.confirmFolder &&
        confirmFile == other.confirmFile &&
        confirmFilesCount == other.confirmFilesCount &&
        cancel == other.cancel &&
        back == other.back &&
        forward == other.forward &&
        up == other.up &&
        refresh == other.refresh &&
        retry == other.retry &&
        create == other.create &&
        clear == other.clear &&
        apply == other.apply &&
        searchHint == other.searchHint &&
        filterTitle == other.filterTitle &&
        filterAll == other.filterAll &&
        filterAudio == other.filterAudio &&
        filterVideo == other.filterVideo &&
        filterImage == other.filterImage &&
        filterDocument == other.filterDocument &&
        filterArchive == other.filterArchive &&
        filterCustomHint == other.filterCustomHint &&
        showHidden == other.showHidden &&
        hideHidden == other.hideHidden &&
        sortBy == other.sortBy &&
        sortName == other.sortName &&
        sortSize == other.sortSize &&
        sortModified == other.sortModified &&
        sortType == other.sortType &&
        foldersFirst == other.foldersFirst &&
        newFolder == other.newFolder &&
        newFolderNameHint == other.newFolderNameHint &&
        invalidFolderName == other.invalidFolderName &&
        emptyFolder == other.emptyFolder &&
        noMatchingItems == other.noMatchingItems &&
        accessDeniedTitle == other.accessDeniedTitle &&
        accessDeniedDescription == other.accessDeniedDescription &&
        opfsUnsupportedTitle == other.opfsUnsupportedTitle &&
        opfsUnsupportedDescription == other.opfsUnsupportedDescription &&
        errorTitle == other.errorTitle &&
        rootStorage == other.rootStorage &&
        rootInternalStorage == other.rootInternalStorage &&
        rootExternalStorage == other.rootExternalStorage &&
        rootFilesystem == other.rootFilesystem &&
        rootHome == other.rootHome &&
        rootAppStorage == other.rootAppStorage &&
        rootOpfs == other.rootOpfs;
  }

  @override
  int get hashCode => Object.hashAll(toMap().values);
}
