import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'providers.dart';
import 'storage.dart';

const traditionalChinese = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hant',
);

Locale resolveAppLocale(String preference, Locale system) =>
    switch (preference) {
      'en' => const Locale('en'),
      'ja' => const Locale('ja'),
      'zh-Hant' => traditionalChinese,
      _ => switch (system.languageCode) {
        'en' => const Locale('en'),
        'ja' => const Locale('ja'),
        _ => traditionalChinese,
      },
    };

class LocaleSettings extends ChangeNotifier {
  final PrivateStore store;
  String language = 'system', currency = 'TWD';
  LocaleSettings(this.store);
  Future<void>? _restoring;
  // Share in-flight/successful restores; explicit retries re-read after failure.
  Future<void> restore() =>
      _restoring ??= _restore().catchError((Object error, StackTrace stack) {
        _restoring = null;
        Error.throwWithStackTrace(error, stack);
      });
  Future<void> _restore() async {
    final lang = await store.read('display_language');
    final cur = await store.read('reference_currency');
    if (['system', 'zh-Hant', 'en', 'ja'].contains(lang)) language = lang!;
    if (['TWD', 'USD', 'JPY'].contains(cur)) currency = cur!;
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    if (!['system', 'zh-Hant', 'en', 'ja'].contains(value)) return;
    await store.write('display_language', value);
    language = value;
    notifyListeners();
  }

  Future<void> setCurrency(String value) async {
    if (!['TWD', 'USD', 'JPY'].contains(value)) return;
    await store.write('reference_currency', value);
    currency = value;
    notifyListeners();
  }
}

final localeSettingsProvider = ChangeNotifierProvider<LocaleSettings>(
  (ref) => LocaleSettings(ref.read(apiProvider).store),
);
