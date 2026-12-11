import 'fs_entry.dart';
import 'fs_filter.dart';

/// Semantic file-type icon category resolved for an [FsEntry].
enum FsFileIconKind {
  /// A directory / folder.
  folder,

  /// Plain text, log, or configuration text files (`.txt`, `.log`, `.ini`).
  text,

  /// Markdown or rich plain markup documents (`.md`, `.markdown`, `.rtf`).
  markdown,

  /// Portable Document Format (`.pdf`).
  pdf,

  /// Word-processing documents (`.doc`, `.docx`, `.odt`, `.pages`).
  word,

  /// Spreadsheets and tabular text datasets (`.xls`, `.xlsx`, `.ods`, `.csv`).
  spreadsheet,

  /// Slide presentations (`.ppt`, `.pptx`, `.odp`, `.key`).
  presentation,

  /// E-books (`.epub`, `.mobi`, `.azw`, `.azw3`, `.fb2`, `.djvu`).
  ebook,

  /// Audio / music files (`.mp3`, `.flac`, `.wav`, `.ogg`, `.opus`, etc.).
  audio,

  /// Audio playlists and synchronized lyrics (`.m3u`, `.m3u8`, `.lrc`, `.cue`).
  playlist,

  /// Video containers (`.mp4`, `.mkv`, `.webm`, `.mov`, `.avi`, etc.).
  video,

  /// Subtitle / caption tracks (`.srt`, `.vtt`, `.ass`, `.ssa`, `.sub`).
  subtitle,

  /// Raster images (`.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`, etc.).
  image,

  /// Vector artwork (`.svg`, `.eps`, `.ai`).
  vector,

  /// Compressed archives (`.zip`, `.7z`, `.tar`, `.gz`, `.rar`, etc.).
  archive,

  /// Android application packages (`.apk`, `.aab`).
  androidPackage,

  /// Disk images (`.iso`, `.img`, `.dmg`).
  diskImage,

  /// Native installers or executables (`.exe`, `.msi`, `.deb`, `.rpm`).
  executable,

  /// Source code and shell scripts (`.dart`, `.py`, `.rs`, `.ts`, etc.).
  code,

  /// Structured serialized data (`.json`, `.jsonc`, `.yaml`, `.xml`, `.toml`).
  data,

  /// Databases and SQL scripts (`.db`, `.sqlite`, `.sqlite3`, `.sql`).
  database,

  /// Font files (`.ttf`, `.otf`, `.woff`, `.woff2`).
  font,

  /// Any other uncategorized regular file.
  generic,
}

const Set<String> _textExts = {
  'txt',
  'text',
  'log',
  'ini',
  'cfg',
  'conf',
  'env',
  'properties',
  'gitignore',
  'gitattributes',
  'license',
};

const Set<String> _markdownExts = {
  'md',
  'markdown',
  'mdx',
  'rst',
  'rtf',
};

const Set<String> _wordExts = {
  'doc',
  'docx',
  'docm',
  'dot',
  'dotx',
  'odt',
  'ott',
  'pages',
};

const Set<String> _spreadsheetExts = {
  'xls',
  'xlsx',
  'xlsm',
  'ods',
  'ots',
  'csv',
  'tsv',
  'numbers',
};

const Set<String> _presentationExts = {
  'ppt',
  'pptx',
  'pptm',
  'odp',
  'otp',
  'key',
};

const Set<String> _ebookExts = {
  'epub',
  'mobi',
  'azw',
  'azw3',
  'fb2',
  'djvu',
  'cbz',
  'cbr',
};

const Set<String> _playlistExts = {
  'm3u',
  'm3u8',
  'pls',
  'xspf',
  'lrc',
  'cue',
};

const Set<String> _subtitleExts = {
  'srt',
  'vtt',
  'ass',
  'ssa',
  'sub',
  'sbv',
};

const Set<String> _vectorExts = {
  'svg',
  'svgz',
  'eps',
  'ai',
};

const Set<String> _diskImageExts = {
  'iso',
  'img',
  'dmg',
  'vhd',
  'vhdx',
};

const Set<String> _archiveOnlyExts = {
  'zip',
  'tar',
  'gz',
  'tgz',
  'bz2',
  'tbz2',
  'xz',
  'txz',
  '7z',
  'rar',
  'zst',
  'cab',
};

const Set<String> _androidPackageExts = {
  'apk',
  'aab',
  'apks',
  'xapk',
};

const Set<String> _executableExts = {
  'exe',
  'msi',
  'msix',
  'bat',
  'cmd',
  'ps1',
  'sh',
  'bash',
  'zsh',
  'deb',
  'rpm',
  'appimage',
  'pkg',
  'dll',
  'so',
  'dylib',
};

const Set<String> _codeExts = {
  'dart',
  'c',
  'h',
  'cc',
  'cpp',
  'hpp',
  'rs',
  'go',
  'py',
  'js',
  'mjs',
  'cjs',
  'jsx',
  'ts',
  'tsx',
  'kt',
  'kts',
  'java',
  'swift',
  'm',
  'mm',
  'cs',
  'fs',
  'rb',
  'php',
  'lua',
  'r',
  'html',
  'htm',
  'css',
  'scss',
  'sass',
  'less',
  'gradle',
  'cmake',
  'zig',
};

const Set<String> _dataExts = {
  'json',
  'jsonc',
  'json5',
  'yaml',
  'yml',
  'toml',
  'xml',
  'plist',
  'arb',
};

const Set<String> _databaseExts = {
  'db',
  'sqlite',
  'sqlite3',
  'sql',
  'realm',
  'mdb',
  'accdb',
};

const Set<String> _fontExts = {
  'ttf',
  'otf',
  'woff',
  'woff2',
  'eot',
};

/// Resolves the semantic [FsFileIconKind] for [entry] based on its kind and
/// lowercase filename extension.
FsFileIconKind resolveFsFileIconKind(FsEntry entry) {
  if (entry.isDirectory) return FsFileIconKind.folder;

  final ext = entry.extension;
  if (ext.isEmpty) {
    final lowerName = entry.name.toLowerCase();
    if (lowerName == 'readme' || lowerName == 'changelog') {
      return FsFileIconKind.markdown;
    }
    if (lowerName == 'license' || lowerName == 'copying') {
      return FsFileIconKind.text;
    }
    return FsFileIconKind.generic;
  }

  if (ext == 'pdf') return FsFileIconKind.pdf;
  if (_textExts.contains(ext)) return FsFileIconKind.text;
  if (_markdownExts.contains(ext)) return FsFileIconKind.markdown;
  if (_wordExts.contains(ext)) return FsFileIconKind.word;
  if (_spreadsheetExts.contains(ext)) return FsFileIconKind.spreadsheet;
  if (_presentationExts.contains(ext)) return FsFileIconKind.presentation;
  if (_ebookExts.contains(ext)) return FsFileIconKind.ebook;
  if (_playlistExts.contains(ext)) return FsFileIconKind.playlist;
  if (FsFileType.audio.extensions.contains(ext)) return FsFileIconKind.audio;
  if (FsFileType.video.extensions.contains(ext)) return FsFileIconKind.video;
  if (_subtitleExts.contains(ext)) return FsFileIconKind.subtitle;
  if (_vectorExts.contains(ext)) return FsFileIconKind.vector;
  if (FsFileType.image.extensions.contains(ext)) return FsFileIconKind.image;
  if (_androidPackageExts.contains(ext)) return FsFileIconKind.androidPackage;
  if (_diskImageExts.contains(ext)) return FsFileIconKind.diskImage;
  if (_archiveOnlyExts.contains(ext)) return FsFileIconKind.archive;
  if (_executableExts.contains(ext)) return FsFileIconKind.executable;
  if (_codeExts.contains(ext)) return FsFileIconKind.code;
  if (_dataExts.contains(ext)) return FsFileIconKind.data;
  if (_databaseExts.contains(ext)) return FsFileIconKind.database;
  if (_fontExts.contains(ext)) return FsFileIconKind.font;

  return FsFileIconKind.generic;
}
