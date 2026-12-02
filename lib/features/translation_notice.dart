import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class ContentTranslation {
  final String? contentLocale;
  final Set<String> translatedFields;
  ContentTranslation(dynamic data)
    : contentLocale =
          data is Map && ['zh-Hant', 'en', 'ja'].contains(data['contentLocale'])
          ? data['contentLocale'] as String
          : null,
      translatedFields = data is Map && data['translatedFields'] is List
          ? (data['translatedFields'] as List).whereType<String>().toSet()
          : const {};

  bool missing(String locale, Iterable<String> fields) =>
      ['en', 'ja'].contains(locale) &&
      fields.any(
        (field) =>
            (contentLocale != locale && contentLocale != 'zh-Hant') ||
            !translatedFields.contains(field),
      );
}

class TranslationNotice extends StatelessWidget {
  final Map<String, dynamic> data;
  final List<String> fields;
  const TranslationNotice({
    super.key,
    required this.data,
    required this.fields,
  });
  @override
  Widget build(BuildContext context) {
    final l = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (l == null) return const SizedBox.shrink();
    final locale = Localizations.localeOf(context).languageCode;
    final displayed = fields.where((field) {
      final value = field == 'specNote' && data['specs'] is Map
          ? (data['specs'] as Map)['specNote']
          : field == 'name'
          ? data['label'] ?? data['name']
          : data[field];
      return value is String && value.trim().isNotEmpty;
    });
    if (!ContentTranslation(data).missing(locale, displayed)) {
      return const SizedBox.shrink();
    }
    return Text(l.missingTranslation(locale == 'ja' ? l.japanese : l.english));
  }
}
