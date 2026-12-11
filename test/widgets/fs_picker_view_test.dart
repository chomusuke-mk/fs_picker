import 'package:fs_picker/fs_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FsPickerView & FsPicker Widget Tests', () {
    testWidgets('picks a folder with breadcrumbs, navigation, and confirm button', (tester) async {
      final backend = MemoryFsBackend(
        roots: const [
          FsRoot(path: '/storage', kind: FsRootKind.internalStorage),
        ],
        defaultInitialDirectory: '/storage',
        nodes: const [
          MemoryFsNode.directory('/storage/Music/Synthwave'),
          MemoryFsNode.file('/storage/Music/Synthwave/track.mp3', size: 2048),
        ],
      );

      String? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    picked = await FsPicker.pickDirectory(
                      context,
                      backend: backend,
                      localeCode: 'en',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Select folder'), findsOneWidget);
      await tester.tap(find.text('Music'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Synthwave'));
      await tester.pumpAndSettle();

      // Breadcrumb shows root label + Music + Synthwave.
      expect(find.text('Internal storage'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('Synthwave'), findsOneWidget);

      await tester.tap(find.byKey(const Key('fs_picker_confirm_button')));
      await tester.pumpAndSettle();

      expect(picked, '/storage/Music/Synthwave');
    });

    testWidgets('picks multiple files across folders and respects extension filter', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.directory('/Docs'),
          MemoryFsNode.file('/song1.mp3', size: 1024),
          MemoryFsNode.file('/song2.flac', size: 2048),
          MemoryFsNode.file('/Docs/cover.png', size: 500),
          MemoryFsNode.file('/Docs/song3.wav', size: 3072),
        ],
      );

      List<String>? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickFiles(
                    context,
                    backend: backend,
                    fileType: FsFileType.audio,
                  );
                },
                child: const Text('PickAudio'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('PickAudio'));
      await tester.pumpAndSettle();

      expect(find.text('song1.mp3'), findsOneWidget);
      expect(find.text('song2.flac'), findsOneWidget);

      await tester.tap(find.text('song1.mp3'));
      await tester.pump();
      await tester.tap(find.text('Docs'));
      await tester.pumpAndSettle();

      // cover.png filtered out; song3.wav visible.
      expect(find.text('cover.png'), findsNothing);
      expect(find.text('song3.wav'), findsOneWidget);

      await tester.tap(find.text('song3.wav'));
      await tester.pump();

      expect(find.text('Select (2)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('fs_picker_confirm_button')));
      await tester.pumpAndSettle();

      expect(picked, containsAll(['/song1.mp3', '/Docs/song3.wav']));
      expect(picked!.length, 2);
    });

    testWidgets('renders differentiated icons for txt, pdf, word, spreadsheet, audio, and archive', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.directory('/FolderA'),
          MemoryFsNode.file('/notes.txt'),
          MemoryFsNode.file('/manual.pdf'),
          MemoryFsNode.file('/report.docx'),
          MemoryFsNode.file('/sheet.xlsx'),
          MemoryFsNode.file('/track.mp3'),
          MemoryFsNode.file('/bundle.zip'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(mode: FsPickerMode.file),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.folder_rounded), findsOneWidget);
      expect(find.byIcon(Icons.text_snippet_rounded), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
      expect(find.byIcon(Icons.description_rounded), findsOneWidget);
      expect(find.byIcon(Icons.table_chart_rounded), findsOneWidget);
      expect(find.byIcon(Icons.audio_file_rounded), findsOneWidget);
      expect(find.byIcon(Icons.folder_zip_rounded), findsOneWidget);
    });

    testWidgets('interactive filter dialog and new folder dialog work with validation', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.file('/notes.txt'),
          MemoryFsNode.file('/track.mp3'),
          MemoryFsNode.file('/manual.pdf'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(
                mode: FsPickerMode.file,
                allowCreateFolder: true,
                allowFilter: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open filter dialog and apply Audio category.
      await tester.tap(find.byKey(const Key('fs_picker_filter_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_filter_dialog')), findsOneWidget);

      await tester.tap(find.byKey(const Key('fs_picker_filter_chip_audio')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('fs_picker_filter_apply')));
      await tester.pumpAndSettle();

      expect(find.text('track.mp3'), findsOneWidget);
      expect(find.text('notes.txt'), findsNothing);
      expect(find.text('manual.pdf'), findsNothing);
      expect(find.byKey(const Key('fs_picker_active_filter_chip')), findsOneWidget);

      // Clear active filter via chip delete button.
      await tester.tap(
        find.byKey(const Key('fs_picker_clear_filter_chip_icon')),
      );
      await tester.pumpAndSettle();
      expect(find.text('notes.txt'), findsOneWidget);
      expect(find.text('manual.pdf'), findsOneWidget);

      // Open New Folder dialog, validate invalid input, then create valid folder.
      await tester.tap(find.byKey(const Key('fs_picker_new_folder_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_new_folder_dialog')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('fs_picker_new_folder_input')), 'bad/name');
      await tester.tap(find.byKey(const Key('fs_picker_new_folder_confirm')));
      await tester.pump();
      expect(find.text('Invalid folder name'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('fs_picker_new_folder_input')), 'Podcasts');
      await tester.tap(find.byKey(const Key('fs_picker_new_folder_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fs_picker_new_folder_dialog')), findsNothing);
      expect(find.text('Podcasts'), findsOneWidget);
    });

    testWidgets('applies custom FsPickerTheme colors via ThemeExtension and config', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.directory('/Sub'),
          MemoryFsNode.file('/song.mp3'),
        ],
      );

      const customAccent = Color(0xFF00E5FF);
      const customFolderColor = Color(0xFFFFA000);
      const customPdfColor = Color(0xFFE91E63);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            extensions: const [
              FsPickerTheme(
                accentColor: customAccent,
                folderIconColor: customFolderColor,
              ),
            ],
          ),
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(
                mode: FsPickerMode.file,
                theme: FsPickerTheme(
                  fileIconColors: {
                    FsFileIconKind.audio: customPdfColor,
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final folderIcon = tester.widget<Icon>(find.byIcon(Icons.folder_rounded));
      expect(folderIcon.color, customFolderColor);

      final audioIcon = tester.widget<Icon>(find.byIcon(Icons.audio_file_rounded));
      expect(audioIcon.color, customPdfColor);
    });

    testWidgets('displays on-screen OPFS unsupported message when Web OPFS is unavailable', (tester) async {
      final backend = MemoryFsBackend.unsupported(
        reason: 'Origin Private File System is disabled in Private Browsing.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(localeCode: 'es'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fs_picker_unsupported_view')), findsOneWidget);
      expect(find.text('OPFS no es compatible'), findsOneWidget);
      expect(
        find.textContaining('Origin Private File System is disabled in Private Browsing.'),
        findsOneWidget,
      );

      final confirmButton = tester.widget<FilledButton>(
        find.byKey(const Key('fs_picker_confirm_button')),
      );
      expect(confirmButton.onPressed, isNull);
    });

    testWidgets('renders access denied, empty state, and RTL layout cleanly', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/Root',
        nodes: const [
          MemoryFsNode.directory('/Root/Empty'),
          MemoryFsNode.directory('/Root/Secret'),
        ],
        deniedPaths: const ['/Root/Secret'],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: FsPickerView(
                backend: backend,
                config: const FsPickerConfig(localeCode: 'ar'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Secret'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_access_denied_view')), findsOneWidget);
      expect(find.text('تم رفض الوصول'), findsOneWidget);

      await tester.tap(find.byKey(const Key('fs_picker_up_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Empty'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_empty_view')), findsOneWidget);
      expect(find.text('هذا المجلد فارغ'), findsOneWidget);
    });

    testWidgets('adaptive presentation switches between page (<600) and dialog (>=600)', (tester) async {
      final backend = MemoryFsBackend(defaultInitialDirectory: '/');

      Widget buildApp() => MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => FsPicker.pickDirectory(context, backend: backend),
              child: const Text('Launch'),
            ),
          ),
        ),
      );

      // Compact width -> MaterialPageRoute (no Dialog widget).
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();
      expect(find.byType(FsPickerView), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);

      await tester.tap(find.byKey(const Key('fs_picker_cancel_button')));
      await tester.pumpAndSettle();

      // Desktop width -> Dialog.
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(FsPickerView), findsOneWidget);
    });
  });
}
