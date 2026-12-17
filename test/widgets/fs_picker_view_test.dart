import 'package:flutter/gestures.dart'
    show kBackMouseButton, kForwardMouseButton;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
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

    testWidgets('navigates back and forward via toolbar buttons and mouse side buttons', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.directory('/Artists/Synthwave'),
          MemoryFsNode.file('/Artists/Synthwave/neon.mp3'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(
                mode: FsPickerMode.folder,
                localeCode: 'es',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      IconButton backBtn() => tester.widget<IconButton>(
        find.byKey(const Key('fs_picker_back_button')),
      );
      IconButton forwardBtn() => tester.widget<IconButton>(
        find.byKey(const Key('fs_picker_forward_button')),
      );

      expect(backBtn().onPressed, isNull);
      expect(forwardBtn().onPressed, isNull);
      expect(find.byTooltip('Atrás'), findsOneWidget);
      expect(find.byTooltip('Adelante'), findsOneWidget);

      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Synthwave'));
      await tester.pumpAndSettle();

      expect(find.text('neon.mp3'), findsOneWidget);
      expect(backBtn().onPressed, isNotNull);
      expect(forwardBtn().onPressed, isNull);

      final center = tester.getCenter(find.byType(FsPickerView));
      await tester.sendEventToBinding(
        PointerDownEvent(position: center, buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        PointerUpEvent(position: center, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Synthwave'), findsOneWidget);
      expect(find.text('neon.mp3'), findsNothing);
      expect(backBtn().onPressed, isNotNull);
      expect(forwardBtn().onPressed, isNotNull);

      await tester.sendEventToBinding(
        PointerDownEvent(position: center, buttons: kForwardMouseButton),
      );
      await tester.sendEventToBinding(
        PointerUpEvent(position: center, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('neon.mp3'), findsOneWidget);
      expect(forwardBtn().onPressed, isNull);

      // Toolbar Back button returns to /Artists.
      await tester.tap(find.byKey(const Key('fs_picker_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('Synthwave'), findsOneWidget);

      // Toolbar Forward button goes back into /Artists/Synthwave.
      await tester.tap(find.byKey(const Key('fs_picker_forward_button')));
      await tester.pumpAndSettle();
      expect(find.text('neon.mp3'), findsOneWidget);
    });

    testWidgets('mouse back inside dialog does not double-trigger or close ancestor shortcut Listener', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/Root',
        nodes: const [
          MemoryFsNode.directory('/Root/SubA/SubB'),
          MemoryFsNode.file('/Root/SubA/SubB/song.flac'),
        ],
      );

      final navKey = GlobalKey<NavigatorState>();
      String? picked = 'unset';

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          builder: (context, child) {
            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) {
                if ((event.buttons & kBackMouseButton) != 0) {
                  navKey.currentState?.maybePop();
                }
              },
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickDirectory(
                    context,
                    backend: backend,
                  );
                },
                child: const Text('LaunchPicker'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LaunchPicker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SubA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SubB'));
      await tester.pumpAndSettle();
      expect(find.text('song.flac'), findsOneWidget);

      final dialogCenter = tester.getCenter(find.byType(FsPickerView));
      await tester.sendEventToBinding(
        PointerDownEvent(position: dialogCenter, buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        PointerUpEvent(position: dialogCenter, buttons: 0),
      );
      await tester.pumpAndSettle();

      // Must stay open inside dialog and step back once from SubB -> SubA.
      expect(find.byType(FsPickerView), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('SubB'), findsOneWidget);
      expect(picked, 'unset');
    });

    testWidgets('navigates history via keyboard shortcuts and pauses while modal dialog is open', (tester) async {
      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/',
        nodes: const [
          MemoryFsNode.directory('/Albums'),
          MemoryFsNode.file('/Albums/track.mp3'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(
                mode: FsPickerMode.folder,
                allowCreateFolder: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Albums'));
      await tester.pumpAndSettle();
      expect(find.text('track.mp3'), findsOneWidget);

      // BrowserBack navigates back to '/'.
      await tester.sendKeyEvent(
        LogicalKeyboardKey.browserBack,
        platform: 'windows',
      );
      await tester.pumpAndSettle();
      expect(find.text('Albums'), findsOneWidget);
      expect(find.text('track.mp3'), findsNothing);

      // Alt+ArrowRight navigates forward to '/Albums'.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(find.text('track.mp3'), findsOneWidget);

      // Opening New Folder dialog prevents Alt+ArrowLeft from navigating underlying route.
      await tester.tap(find.byKey(const Key('fs_picker_new_folder_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_new_folder_dialog')), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(find.text('track.mp3'), findsOneWidget);
    });

    testWidgets('renders compact path bar with back, forward, up, and breadcrumbs at 390px without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/storage/Music',
        nodes: const [
          MemoryFsNode.directory('/storage/Music/VeryLongFolderNameForMobile'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FsPickerView(
              backend: backend,
              config: const FsPickerConfig(mode: FsPickerMode.folder),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('fs_picker_back_button')), findsOneWidget);
      expect(find.byKey(const Key('fs_picker_forward_button')), findsOneWidget);
      expect(find.byKey(const Key('fs_picker_up_button')), findsOneWidget);
    });

    testWidgets('primary click outside dialog scrim immediately cancels even in nested directory', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = MemoryFsBackend(
        roots: const [FsRoot(path: '/Root', kind: FsRootKind.filesystem)],
        defaultInitialDirectory: '/Root/SubA',
        nodes: const [
          MemoryFsNode.directory('/Root/SubA/SubB'),
          MemoryFsNode.file('/Root/SubA/SubB/song.flac'),
        ],
      );

      String? picked = 'unset';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickDirectory(
                    context,
                    initialDirectory: '/Root/SubA',
                    backend: backend,
                  );
                },
                child: const Text('LaunchBackdrop'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LaunchBackdrop'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SubB'));
      await tester.pumpAndSettle();
      expect(find.text('song.flac'), findsOneWidget);

      // Left click outside dialog card on backdrop scrim cancels and closes cleanly.
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();

      expect(find.byType(FsPickerView), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(picked, isNull);
    });

    testWidgets('mouse back at initial nested folder stays blocked and never navigates up or oscillates', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = MemoryFsBackend(
        roots: const [FsRoot(path: '/Root', kind: FsRootKind.filesystem)],
        defaultInitialDirectory: '/Root/SubA',
        nodes: const [
          MemoryFsNode.directory('/Root/SubA/SubB'),
        ],
      );

      final navKey = GlobalKey<NavigatorState>();
      String? picked = 'unset';

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          builder: (context, child) {
            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) {
                if ((event.buttons & kBackMouseButton) != 0) {
                  navKey.currentState?.maybePop();
                }
              },
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickDirectory(
                    context,
                    initialDirectory: '/Root/SubA',
                    backend: backend,
                  );
                },
                child: const Text('LaunchBlockedBack'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LaunchBlockedBack'));
      await tester.pumpAndSettle();
      expect(find.text('SubB'), findsOneWidget);

      // Mouse Back inside dialog when canGoBack == false must stay at SubA and keep dialog open.
      final dialogCenter = tester.getCenter(find.byType(FsPickerView));
      await tester.sendEventToBinding(
        PointerDownEvent(position: dialogCenter, buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        PointerUpEvent(position: dialogCenter, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FsPickerView), findsOneWidget);
      expect(find.text('SubB'), findsOneWidget);
      expect(picked, 'unset');

      // Mouse Back outside dialog (over scrim) must also stay at SubA without dismissing or oscillating.
      await tester.sendEventToBinding(
        const PointerDownEvent(position: Offset(8, 8), buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(position: Offset(8, 8), buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FsPickerView), findsOneWidget);
      expect(find.text('SubB'), findsOneWidget);
      expect(picked, 'unset');
    });

    testWidgets('mouse back and forward work when pointer is outside dialog scrim and stay bounded', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = MemoryFsBackend(
        roots: const [FsRoot(path: '/Root', kind: FsRootKind.filesystem)],
        defaultInitialDirectory: '/Root/SubA',
        nodes: const [
          MemoryFsNode.directory('/Root/SubA/SubB'),
          MemoryFsNode.file('/Root/SubA/SubB/track.mp3'),
        ],
      );

      String? picked = 'unset';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickDirectory(
                    context,
                    initialDirectory: '/Root/SubA',
                    backend: backend,
                  );
                },
                child: const Text('LaunchScrimMouse'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LaunchScrimMouse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SubB'));
      await tester.pumpAndSettle();
      expect(find.text('track.mp3'), findsOneWidget);

      // Mouse Back over scrim steps back cleanly SubB -> SubA without closing.
      const scrimPoint = Offset(12, 12);
      await tester.sendEventToBinding(
        const PointerDownEvent(position: scrimPoint, buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(position: scrimPoint, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('SubB'), findsOneWidget);
      expect(find.text('track.mp3'), findsNothing);
      expect(picked, 'unset');

      // Pressing Mouse Back again over scrim when history is at start stays at SubA.
      await tester.sendEventToBinding(
        const PointerDownEvent(position: scrimPoint, buttons: kBackMouseButton),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(position: scrimPoint, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('SubB'), findsOneWidget);

      // Mouse Forward over scrim steps forward SubA -> SubB.
      await tester.sendEventToBinding(
        const PointerDownEvent(
          position: scrimPoint,
          buttons: kForwardMouseButton,
        ),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(position: scrimPoint, buttons: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('track.mp3'), findsOneWidget);
    });

    testWidgets('Escape key closes FsPicker dialog cleanly without oscillating', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = MemoryFsBackend(
        defaultInitialDirectory: '/Root',
        nodes: const [MemoryFsNode.directory('/Root/SubA')],
      );

      String? picked = 'unset';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  picked = await FsPicker.pickDirectory(
                    context,
                    backend: backend,
                  );
                },
                child: const Text('LaunchEsc'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LaunchEsc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SubA'));
      await tester.pumpAndSettle();

      // Open New Folder sub-dialog first: Escape must only close that sub-dialog.
      await tester.tap(find.byKey(const Key('fs_picker_new_folder_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_new_folder_dialog')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape, platform: 'windows');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fs_picker_new_folder_dialog')), findsNothing);
      expect(find.byType(FsPickerView), findsOneWidget);

      // Escape on FsPicker dialog itself closes and cancels cleanly.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape, platform: 'windows');
      await tester.pumpAndSettle();
      expect(find.byType(FsPickerView), findsNothing);
      expect(picked, isNull);
    });
  });
}
