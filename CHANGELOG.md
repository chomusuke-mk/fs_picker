# Changelog

## 1.0.0

- Initial release of `fs_picker`.
- Pure-Dart core (`package:fs_picker/core.dart`): POSIX/Windows/OPFS path helper, entry/root/filter/sort models, icon classification (`FsFileIconKind`), `IoFsBackend`, `OpfsFsBackend`, and `MemoryFsBackend`.
- Zero-dependency lazy `const` localization for 91 ISO 639-1 languages (`FsPickerLocalizations`, `FsPickerStrings`, `fromMap`, `fromJsonc`, `registerLocale`).
- Adaptive Material 3 UI (`FsPicker`, `FsPickerView`, `FsPickerController`, `FsPickerTheme` `ThemeExtension`) with folder/file/mixed picking, interactive type/extension filtering, validated folder creation, natural sorting, search, hidden files toggle, and 22+ file-type icons.
