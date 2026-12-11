import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker/core.dart';

void main() {
  tearDown(FsPickerLocalizations.clearCustomLocales);

  group('FsPickerLocalizations', () {
    test('all 91 built-in languages resolve with non-empty values and preserve {count}', () {
      expect(FsPickerLocalizations.builtInLanguageCodes.length, 91);

      for (final code in FsPickerLocalizations.builtInLanguageCodes) {
        final strings = FsPickerLocalizations.forLocaleCode(code);
        final map = strings.toMap();
        expect(map.length, 48);

        for (final entry in map.entries) {
          expect(
            entry.value.trim(),
            isNotEmpty,
            reason: 'Locale "$code" has empty value for "${entry.key}"',
          );
        }
        expect(
          strings.confirmFilesCount.contains('{count}'),
          isTrue,
          reason: 'Locale "$code" dropped {count} placeholder',
        );
        expect(strings.formatConfirmFilesCount(3), contains('3'));
      }
    });

    test('normalizes BCP-47 tags and legacy aliases and falls back to English', () {
      expect(
        FsPickerLocalizations.forLocaleCode('es-MX').selectFolderTitle,
        FsPickerLocalizations.forLocaleCode('es').selectFolderTitle,
      );
      expect(
        FsPickerLocalizations.forLocaleCode('zh_Hans_CN').selectFolderTitle,
        FsPickerLocalizations.forLocaleCode('zh').selectFolderTitle,
      );
      expect(
        FsPickerLocalizations.forLocaleCode('fil-PH'),
        FsPickerLocalizations.forLocaleCode('tl'),
      );
      expect(
        FsPickerLocalizations.forLocaleCode('iw'),
        FsPickerLocalizations.forLocaleCode('he'),
      );
      expect(
        FsPickerLocalizations.forLocaleCode('zz-UNKNOWN'),
        FsPickerStrings.english,
      );
    });

    test('supports runtime locale registration, fromMap, and fromJsonc with fallback', () {
      final parsed = FsPickerStrings.fromJsonc('''
        {
          // JSONC comment
          "select_folder_title": "Elegir carpeta custom",
          "confirmFolder": "Usar esta", /* trailing comma */
        }
      ''', fallback: FsPickerLocalizations.forLocaleCode('es'));

      expect(parsed.selectFolderTitle, 'Elegir carpeta custom');
      expect(parsed.confirmFolder, 'Usar esta');
      expect(parsed.cancel, FsPickerLocalizations.forLocaleCode('es').cancel);

      FsPickerLocalizations.registerLocale('es-AR', parsed);
      expect(FsPickerLocalizations.supportedLanguageCodes, contains('es-ar'));
      expect(
        FsPickerLocalizations.forLocaleCode('es-AR').selectFolderTitle,
        'Elegir carpeta custom',
      );

      FsPickerLocalizations.unregisterLocale('es-AR');
      expect(
        FsPickerLocalizations.forLocaleCode('es-AR').selectFolderTitle,
        FsPickerLocalizations.forLocaleCode('es').selectFolderTitle,
      );
    });
  });
}
