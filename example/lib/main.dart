import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:fs_picker/fs_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'opfs_sample_seeder.dart';

void main() {
  runApp(const FsPickerExampleApp());
}

/// Interactive demo app exercising folder, file, filter, theme, and locale
/// features of `fs_picker`.
class FsPickerExampleApp extends StatefulWidget {
  /// Creates an [FsPickerExampleApp].
  const FsPickerExampleApp({super.key});

  @override
  State<FsPickerExampleApp> createState() => _FsPickerExampleAppState();
}

class _FsPickerExampleAppState extends State<FsPickerExampleApp> {
  String _localeCode = 'en';
  bool _useCustomPalette = false;
  FsFileType _fileType = FsFileType.any;
  List<String> _lastPicked = const [];
  String _statusMessage = 'Ready';

  FsPickerTheme? get _activePickerTheme => _useCustomPalette
      ? const FsPickerTheme(
          backgroundColor: Color(0xFF0E131F),
          surfaceColor: Color(0xFF161E2E),
          accentColor: Color(0xFF00E5FF),
          onAccentColor: Color(0xFF041318),
          textColor: Color(0xFFF1F5F9),
          secondaryTextColor: Color(0xFF94A3B8),
          folderIconColor: Color(0xFFFFCA28),
          borderRadius: 16,
        )
      : null;

  Future<void> _pickFolder(BuildContext context) async {
    final result = await FsPicker.pickDirectory(
      context,
      localeCode: _localeCode,
      filter: FsFilter(
        fileType: _fileType,
        showFilesInFolderMode: true,
      ),
      allowCreateFolder: true,
      theme: _activePickerTheme,
    );
    if (!mounted) return;
    setState(() {
      _lastPicked = result == null ? const [] : <String>[result];
      _statusMessage = result == null ? 'Cancelled' : 'Picked folder';
    });
  }

  Future<void> _pickFile(BuildContext context) async {
    final result = await FsPicker.pickFile(
      context,
      localeCode: _localeCode,
      fileType: _fileType,
      theme: _activePickerTheme,
    );
    if (!mounted) return;
    setState(() {
      _lastPicked = result == null ? const [] : <String>[result];
      _statusMessage = result == null ? 'Cancelled' : 'Picked file';
    });
  }

  Future<void> _pickMultipleFiles(BuildContext context) async {
    final result = await FsPicker.pickFiles(
      context,
      localeCode: _localeCode,
      fileType: _fileType,
      theme: _activePickerTheme,
    );
    if (!mounted) return;
    setState(() {
      _lastPicked = result ?? const [];
      _statusMessage = result == null
          ? 'Cancelled'
          : 'Picked ${result.length} file(s)';
    });
  }

  Future<void> _previewOpfsUnsupported(BuildContext context) async {
    await FsPicker.pickDirectory(
      context,
      localeCode: _localeCode,
      backend: MemoryFsBackend.unsupported(
        reason:
            'Origin Private File System (OPFS) is disabled in Private Browsing.',
      ),
      theme: _activePickerTheme,
    );
  }

  Future<void> _seedOpfs() async {
    final ok = await seedSampleOpfsTree();
    if (!mounted) return;
    setState(() {
      _statusMessage = ok
          ? 'Seeded sample OPFS Documents/ and Music/ folders.'
          : 'Could not write to OPFS in this browser context.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'fs_picker Example',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.dark,
        ),
      ),
      home: Builder(
        builder: (homeContext) {
          return Scaffold(
            appBar: AppBar(title: const Text('fs_picker Example')),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _pickFolder(homeContext),
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Pick Folder'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _pickFile(homeContext),
                      icon: const Icon(Icons.insert_drive_file_rounded),
                      label: const Text('Pick File'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _pickMultipleFiles(homeContext),
                      icon: const Icon(Icons.library_add_check_rounded),
                      label: const Text('Pick Multiple Files'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _previewOpfsUnsupported(homeContext),
                      icon: const Icon(Icons.web_asset_off_rounded),
                      label: const Text('Preview OPFS Unsupported'),
                    ),
                    if (kIsWeb)
                      OutlinedButton.icon(
                        onPressed: _seedOpfs,
                        icon: const Icon(Icons.storage_rounded),
                        label: const Text('Seed Web OPFS Tree'),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 24,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Language: '),
                                const SizedBox(width: 8),
                                DropdownButton<String>(
                                  value: _localeCode,
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'en',
                                      child: Text('English (en)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'es',
                                      child: Text('Español (es)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'fr',
                                      child: Text('Français (fr)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'de',
                                      child: Text('Deutsch (de)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'ja',
                                      child: Text('日本語 (ja)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'ar',
                                      child: Text('العربية (ar)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'zh',
                                      child: Text('中文 (zh)'),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _localeCode = val);
                                    }
                                  },
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('File Filter: '),
                                const SizedBox(width: 8),
                                DropdownButton<FsFileType>(
                                  value: _fileType,
                                  items: [
                                    for (final type in FsFileType.values)
                                      if (type != FsFileType.custom)
                                        DropdownMenuItem(
                                          value: type,
                                          child: Text(type.name),
                                        ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _fileType = val);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Use custom FsPickerTheme palette'),
                          value: _useCustomPalette,
                          onChanged: (val) =>
                              setState(() => _useCustomPalette = val),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Status: $_statusMessage',
                  style: Theme.of(homeContext).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                for (final path in _lastPicked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: SelectableText(path),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
