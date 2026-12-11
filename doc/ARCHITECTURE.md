# fs_picker Architecture

## Layer Separation

`fs_picker` is strictly split into two public entry points:

1. **`package:fs_picker/core.dart`** — Pure Dart (`dart:convert`, `meta`, and conditional `dart:io` or `package:web`). Contains **zero** `package:flutter` or `package:material_ui` imports so path math, sorting, filtering, backends, and translations can be unit-tested and used independently of Flutter UI.
2. **`package:fs_picker/fs_picker.dart`** — Re-exports `core.dart` and adds `material_ui` widgets (`FsPicker`, `FsPickerView`, `FsPickerController`, `FsPickerTheme`, `FsFileIconResolver`).

## Platform Backends

Conditional export in `lib/src/core/fs_backend_platform.dart`:

- **Native (`dart:io` — `IoFsBackend`)**: Discovers Windows logical drives (`C:\`–`Z:\`), Android internal (`/storage/emulated/0`) and external `/storage` roots, Linux `/` + `$HOME` + `/media` + `/run/media`, macOS `/` + `$HOME` + `/Volumes`, and iOS app storage. Safely maps OS permission/not-found errors to `FsAccessException`.
- **Web (`dart:js_interop` / `package:web` — `OpfsFsBackend`)**: Probes `window.isSecureContext` and `navigator.storage.getDirectory()`. When OPFS is supported, iterates handles asynchronously (`values()`) and queries file metadata (`getFile()`). When unavailable or restricted, `checkAvailability()` returns `FsAvailability.unsupported`, prompting `FsPickerView` to render a clear localized on-screen state.
- **Testing / Previews (`MemoryFsBackend`)**: Pure-Dart tree supporting POSIX/Windows path styles, custom roots, simulated denied paths, and `MemoryFsBackend.unsupported()`.

## Lazy 91-Language Localization

Built-in translations for all 91 ISO 639-1 languages are stored as compile-time `const FsPickerStrings` instances across `locales_a_f.dart`, `locales_g_m.dart`, and `locales_n_z.dart`, dispatched through a `switch` expression in `FsPickerLocalizations.forLocaleCode`. This avoids startup map allocations, eliminates async asset-loading flicker, allows dead-code elimination, and supports per-string overrides (`copyWith`, `fromMap`, `fromJsonc`, `registerLocale`).
