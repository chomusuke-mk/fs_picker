/// Target entity kind accepted by the picker.
enum FsPickerMode {
  /// Allows browsing directories and selecting one or more folders.
  folder,

  /// Allows selecting one or more files matching the active [FsFilter].
  file,

  /// Allows selecting either files (matching [FsFilter]) or folders.
  any,
}
