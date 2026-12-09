import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api.dart';
import 'core/storage.dart';
import 'core/locale_settings.dart';
import 'l10n/app_localizations.dart';
import 'l10n/ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const base = String.fromEnvironment('API_BASE_URL');
  try {
    if (kIsWeb) throw ShopError.ui('顧客 App 請使用 Android 或 iOS。瀏覽器測試使用獨立測試入口。');
    runShopApp(
      ShopApi(store: NativeStore(), baseUrl: base, development: kDebugMode),
    );
  } catch (e) {
    runApp(
      MaterialApp(
        locale: resolveAppLocale(
          'system',
          WidgetsBinding.instance.platformDispatcher.locale,
        ),
        supportedLocales: const [
          traditionalChinese,
          Locale('en'),
          Locale('ja'),
        ],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Builder(
                builder: (context) => Text(
                  e is ShopError
                      ? e.translateMessage
                            ? ui(context, e.message)
                            : e.message
                      : ui(context, 'App 設定無法載入'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
