import 'package:flutter/widgets.dart';

import '../l10n/fs_picker_localizations.dart';
import '../l10n/fs_picker_strings.dart';

/// Resolves the effective [FsPickerStrings] catalog for [context] using:
/// `explicitStrings` > `localeCode` > `locale` > `Localizations.maybeLocaleOf`
/// > `View.maybeOf(context)?.platformDispatcher.locale` > `'en'`.
FsPickerStrings resolveFsPickerStrings(
  BuildContext context, {
  FsPickerStrings? strings,
  Locale? locale,
  String? localeCode,
}) {
  if (strings != null) return strings;

  if (localeCode != null && localeCode.trim().isNotEmpty) {
    return FsPickerLocalizations.forLocaleCode(localeCode);
  }

  final effectiveLocale =
      locale ??
      Localizations.maybeLocaleOf(context) ??
      View.maybeOf(context)?.platformDispatcher.locale;

  if (effectiveLocale != null) {
    return FsPickerLocalizations.forLocaleCode(effectiveLocale.toLanguageTag());
  }

  return FsPickerStrings.english;
}
