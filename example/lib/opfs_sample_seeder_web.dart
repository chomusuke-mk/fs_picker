import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Seeds a sample directory tree in the browser's Origin Private File System
/// (OPFS) so Web demo users can test browsing folders and file-type icons.
Future<bool> seedSampleOpfsTree() async {
  try {
    final root = await web.window.navigator.storage.getDirectory().toDart;
    final docs = await root
        .getDirectoryHandle(
          'Documents',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    final music = await root
        .getDirectoryHandle(
          'Music',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    final album = await music
        .getDirectoryHandle(
          'Synthwave',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;

    Future<void> writeSample(
      web.FileSystemDirectoryHandle dir,
      String name,
      String content,
    ) async {
      final fh = await dir
          .getFileHandle(name, web.FileSystemGetFileOptions(create: true))
          .toDart;
      final writable = await fh.createWritable().toDart;
      final bytes = Uint8List.fromList(content.codeUnits);
      await writable.write(bytes.toJS).toDart;
      await writable.close().toDart;
    }

    await writeSample(docs, 'notes.txt', 'Sample plain text note.\n');
    await writeSample(docs, 'report.docx', 'DOCX placeholder');
    await writeSample(docs, 'manual.pdf', '%PDF-1.4 sample');
    await writeSample(docs, 'budget.xlsx', 'XLSX placeholder');
    await writeSample(album, 'nightdrive.mp3', 'ID3 sample audio');
    await writeSample(album, 'nightdrive.lrc', '[00:01.00] Sample lyric\n');
    return true;
  } catch (_) {
    return false;
  }
}
