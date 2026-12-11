import 'fs_picker_strings.dart';

part 'locales_a_f.dart';
part 'locales_g_m.dart';
part 'locales_n_z.dart';

/// Lazy, zero-dependency 91-language localization registry for `fs_picker`.
///
/// Built-in catalogs are compile-time `const FsPickerStrings` instances
/// dispatched on demand via a `switch` expression—incurring zero startup
/// allocation, zero async flash, and full tree-shaking when unused. Callers can
/// override or register additional locales at runtime via [registerLocale].
abstract final class FsPickerLocalizations {
  static final Map<String, FsPickerStrings> _customLocales =
      <String, FsPickerStrings>{};

  static const Map<String, String> _aliasMap = <String, String>{
    'fil': 'tl',
    'iw': 'he',
    'in': 'id',
    'ji': 'yi',
    'jw': 'jv',
    'cmn': 'zh',
    'yue': 'zh',
    'zho': 'zh',
    'nob': 'nb',
    'nno': 'nn',
    'nor': 'no',
  };

  /// All 91 built-in ISO 639-1 language codes shipped with `fs_picker`.
  static const Set<String> builtInLanguageCodes = <String>{
    'af', 'am', 'ar', 'as', 'az', 'be', 'bg', 'bn', 'bs', 'ca', 'cs', 'cy',
    'da', 'de', 'el', 'en', 'eo', 'es', 'et', 'eu', 'fa', 'fi', 'fr',
    'ga', 'gl', 'gu', 'ha', 'he', 'hi', 'hr', 'ht', 'hu', 'hy', 'ia', 'id',
    'io', 'is', 'it', 'ja', 'ka', 'kk', 'km', 'kn', 'ko', 'ku', 'ky', 'lb',
    'lo', 'lt', 'lv', 'mg', 'mi', 'mk', 'ml', 'mn', 'mr', 'ms', 'mt', 'my',
    'nb', 'ne', 'nl', 'nn', 'no', 'oc', 'pa', 'pl', 'pt', 'ro', 'ru', 'si',
    'sk', 'sl', 'sq', 'sr', 'sv', 'sw', 'ta', 'te', 'tg', 'th', 'tk', 'tl',
    'tr', 'tt', 'uk', 'ur', 'uz', 'vi', 'yi', 'zh',
  };

  /// Effective set of all supported language codes (built-in + runtime
  /// overrides registered via [registerLocale]).
  static Set<String> get supportedLanguageCodes => <String>{
    ...builtInLanguageCodes,
    ..._customLocales.keys,
  };

  /// Normalizes a BCP-47 locale tag or language code (e.g. `'es_MX'`,
  /// `'zh-Hans-CN'`, `'fil-PH'`, `'iw'`) into a lowercase language tag or base
  /// code.
  static String normalizeCode(String localeCode) {
    final clean = localeCode.trim().toLowerCase().replaceAll('_', '-');
    if (clean.isEmpty) return 'en';
    final mappedFull = _aliasMap[clean];
    if (mappedFull != null) return mappedFull;
    return clean;
  }

  /// Registers or overrides the [FsPickerStrings] catalog for [localeCode].
  static void registerLocale(String localeCode, FsPickerStrings strings) {
    final clean = normalizeCode(localeCode);
    _customLocales[clean] = strings;
  }

  /// Removes a previously registered custom override for [localeCode].
  static void unregisterLocale(String localeCode) {
    _customLocales.remove(normalizeCode(localeCode));
  }

  /// Removes all runtime custom locale registrations.
  static void clearCustomLocales() {
    _customLocales.clear();
  }

  /// Resolves the best-matching [FsPickerStrings] for [localeCode], falling back
  /// cleanly from exact BCP-47 tag -> base language -> legacy alias -> English.
  static FsPickerStrings forLocaleCode(String? localeCode) {
    if (localeCode == null || localeCode.trim().isEmpty) {
      return FsPickerStrings.english;
    }

    final normalized = normalizeCode(localeCode);
    final exactCustom = _customLocales[normalized];
    if (exactCustom != null) return exactCustom;

    final exactBuiltIn = _resolveBuiltIn(normalized);
    if (exactBuiltIn != null) return exactBuiltIn;

    final sep = normalized.indexOf('-');
    if (sep > 0) {
      final base = normalized.substring(0, sep);
      final aliasedBase = _aliasMap[base] ?? base;
      final baseCustom = _customLocales[aliasedBase] ?? _customLocales[base];
      if (baseCustom != null) return baseCustom;
      final baseBuiltIn = _resolveBuiltIn(aliasedBase) ?? _resolveBuiltIn(base);
      if (baseBuiltIn != null) return baseBuiltIn;
    }

    return FsPickerStrings.english;
  }

  static FsPickerStrings? _resolveBuiltIn(String code) {
    return _resolveBuiltInAF(code) ??
        _resolveBuiltInGM(code) ??
        _resolveBuiltInNZ(code);
  }
}
