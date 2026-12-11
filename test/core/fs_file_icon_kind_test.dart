import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  group('resolveFsFileIconKind', () {
    FsEntry file(String name) =>
        FsEntry(path: '/$name', name: name, kind: FsEntryKind.file);

    test('distinguishes folder, txt, md, pdf, word, spreadsheet, presentation, audio, video, image, archive, code, db', () {
      expect(
        resolveFsFileIconKind(
          const FsEntry(path: '/dir', name: 'dir', kind: FsEntryKind.directory),
        ),
        FsFileIconKind.folder,
      );
      expect(resolveFsFileIconKind(file('readme.txt')), FsFileIconKind.text);
      expect(resolveFsFileIconKind(file('README.md')), FsFileIconKind.markdown);
      expect(resolveFsFileIconKind(file('doc.pdf')), FsFileIconKind.pdf);
      expect(resolveFsFileIconKind(file('letter.docx')), FsFileIconKind.word);
      expect(resolveFsFileIconKind(file('legacy.doc')), FsFileIconKind.word);
      expect(resolveFsFileIconKind(file('sheet.xlsx')), FsFileIconKind.spreadsheet);
      expect(resolveFsFileIconKind(file('data.csv')), FsFileIconKind.spreadsheet);
      expect(resolveFsFileIconKind(file('slides.pptx')), FsFileIconKind.presentation);
      expect(resolveFsFileIconKind(file('book.epub')), FsFileIconKind.ebook);
      expect(resolveFsFileIconKind(file('track.flac')), FsFileIconKind.audio);
      expect(resolveFsFileIconKind(file('track.mp3')), FsFileIconKind.audio);
      expect(resolveFsFileIconKind(file('lyrics.lrc')), FsFileIconKind.playlist);
      expect(resolveFsFileIconKind(file('movie.mkv')), FsFileIconKind.video);
      expect(resolveFsFileIconKind(file('subs.srt')), FsFileIconKind.subtitle);
      expect(resolveFsFileIconKind(file('cover.webp')), FsFileIconKind.image);
      expect(resolveFsFileIconKind(file('logo.svg')), FsFileIconKind.vector);
      expect(resolveFsFileIconKind(file('bundle.zip')), FsFileIconKind.archive);
      expect(resolveFsFileIconKind(file('app.apk')), FsFileIconKind.androidPackage);
      expect(resolveFsFileIconKind(file('os.iso')), FsFileIconKind.diskImage);
      expect(resolveFsFileIconKind(file('setup.exe')), FsFileIconKind.executable);
      expect(resolveFsFileIconKind(file('main.dart')), FsFileIconKind.code);
      expect(resolveFsFileIconKind(file('config.jsonc')), FsFileIconKind.data);
      expect(resolveFsFileIconKind(file('music.db')), FsFileIconKind.database);
      expect(resolveFsFileIconKind(file('inter.ttf')), FsFileIconKind.font);
      expect(resolveFsFileIconKind(file('blob.unknown')), FsFileIconKind.generic);
    });
  });
}
