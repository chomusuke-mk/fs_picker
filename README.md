# <img src="https://raw.githubusercontent.com/chomusuke-mk/fs_picker/main/pictures/icons/icon.svg" alt="fs_picker icon" width="40" height="40" align="center" /> fs_picker

[![pub package](https://img.shields.io/pub/v/fs_picker.svg?logo=dart&color=blue)](https://pub.dev/packages/fs_picker)
[![Demo](https://img.shields.io/badge/demo-online-blueviolet?logo=googlechrome&logoColor=white)](https://fs_picker.chomusuke.dev/)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/chomusuke-mk/fs_picker/blob/main/LICENSE)
[![Platform](https://img.shields.io/badge/platform-android%20|%20ios%20|%20macos%20|%20windows%20|%20linux%20|%20web-blue.svg)](https://pub.dev/packages/fs_picker)
[![Donate (Buy me a coffee)](https://img.shields.io/badge/Donate-Buy%20me%20a%20coffee-orange?logo=buymeacoffee&logoColor=white)](https://www.buymeacoffee.com/chomusuke)
[![Donate (Ko-fi)](https://img.shields.io/badge/Donate-Ko--fi-yellow?logo=kofi&logoColor=white)](https://ko-fi.com/chomusuke_dev)

A **pure-Dart + Material 3 cross-platform filesystem & Web OPFS picker** for browsing directories and picking folders, single files, multiple files, or mixed items across **Android**, **iOS**, **macOS**, **Windows**, **Linux**, and **Web (Origin Private File System)**.

Designed with minimal official dependencies (`flutter`, `material_ui`, `meta`, `web`), full theme color customization (`ThemeExtension<FsPickerTheme>`), differentiated icons across 22+ file categories (`.txt`, `.pdf`, Word, Excel, audio/music, video, images, archives, code, databases, etc.), interactive filtering and folder creation, and lazy compile-time `const` localization for **91 languages**.

---

## 📸 Preview

<p align="center">
  <img src="https://raw.githubusercontent.com/chomusuke-mk/fs_picker/main/pictures/screenshots/windows_screenshot.webp" alt="fs_picker Windows Material 3 filesystem picker screenshot" width="720" />
</p>

<p align="center">
  🎮 <strong>Live Demo (Web OPFS):</strong> <a href="https://fs_picker.chomusuke.dev/"><strong>https://fs_picker.chomusuke.dev/</strong></a>
</p>

---

## Features at a Glance

- **Pure-Dart Core (`package:fs_picker/core.dart`)**: Path normalization (`POSIX`, `Windows` drive/UNC, `OPFS`), entry models, filtering, natural numeric sorting, icon-kind classification, backends, and 91-language localization have **zero** Flutter UI imports.
- **Full 6-Platform Support + Web OPFS**:
  - **Android**: Internal shared storage (`/storage/emulated/0`) + external volumes.
  - **Windows**: Automatic `C:`–`Z:` drive discovery + `USERPROFILE` start path.
  - **Linux & macOS**: Filesystem `/`, `$HOME`, and removable mounts (`/media`, `/run/media`, `/Volumes`).
  - **iOS**: App sandbox `Documents` / home container.
  - **Web (OPFS)**: Direct `navigator.storage.getDirectory()` browsing (`package:web` + `dart:js_interop`, JS & WASM safe). When OPFS is unavailable or restricted (insecure context, private mode, unsupported browser), displays a clear localized message on screen.
- **Folder, Single File, Multi-File & Mixed Modes**: `FsPicker.pickDirectory`, `FsPicker.pickFile`, `FsPicker.pickFiles`, `FsPicker.open`, or inline `FsPickerView`.
- **Differentiated Material File Icons**: Built-in Material icons & semantic colors for `folder`, `text` (`.txt`/`.log`), `markdown`, `pdf`, `word` (`.doc`/`.docx`), `spreadsheet` (`.xls`/`.xlsx`/`.csv`), `presentation`, `ebook`, `audio`, `playlist`, `video`, `subtitle`, `image`, `vector`, `archive`, `androidPackage`, `diskImage`, `executable`, `code`, `data`, `database`, `font`, and `generic`.
- **Interactive Actions**: Live search, interactive category & custom-extension filter dialog (`lockFilter` supported when restricted by caller), validated **New Folder** creation, natural sorting, hidden-files toggle, breadcrumbs, browser-style Back/Forward history toolbar + mouse side buttons (`Back`/`Forward`) and keyboard (`Alt+Left`/`Alt+Right`) navigation, and Android Back-button handling (`PopScope`).
- **91 Languages (Lazy `const` Dispatch + Full Overrides)**: All 91 ISO 639-1 languages are defined as compile-time `const FsPickerStrings` instances resolved lazily via a `switch` expression (zero startup allocation, zero async flash), plus `FsPickerStrings.copyWith`, `fromMap`, `fromJsonc`, and `FsPickerLocalizations.registerLocale`.
- **Granular Color Customization**: Pass `FsPickerTheme` directly or register it inside `ThemeData.extensions`.

---

## Architecture

See [doc/ARCHITECTURE.md](https://github.com/chomusuke-mk/fs_picker/blob/main/doc/ARCHITECTURE.md) for details on the pure-Dart `core.dart` / `material_ui` widget split, conditional `dart:io` vs Web OPFS backend resolution, and localization dispatch.

---

## Quick Start

```dart
import 'package:fs_picker/fs_picker.dart';

// 1. Pick a folder
final folder = await FsPicker.pickDirectory(
  context,
  title: 'Select music folder',
  filter: const FsFilter(
    fileType: FsFileType.audio,
    showFilesInFolderMode: true,
  ),
);

// 2. Pick multiple audio files
final audioFiles = await FsPicker.pickFiles(
  context,
  fileType: FsFileType.audio,
  allowCreateFolder: true,
);

// 3. Pick custom extensions with custom colors and Spanish UI
final docs = await FsPicker.pickFile(
  context,
  fileType: FsFileType.custom,
  allowedExtensions: const {'pdf', 'docx', 'txt'},
  localeCode: 'es',
  theme: const FsPickerTheme(
    accentColor: Color(0xFF7C4DFF),
    folderIconColor: Color(0xFFFFB300),
  ),
);
```

### Customizing or Adding Translations

```dart
// Override a few strings inline:
await FsPicker.pickDirectory(
  context,
  strings: FsPickerLocalizations.forLocaleCode('es').copyWith(
    confirmFolder: 'Usar esta carpeta',
  ),
);

// Load from JSONC or register a custom locale globally:
final custom = FsPickerStrings.fromJsonc(jsoncString);
FsPickerLocalizations.registerLocale('es-AR', custom);
```
