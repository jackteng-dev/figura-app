import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Existing feature fixtures describe the default Traditional Chinese UI.
// Locale-specific tests explicitly override this platform preference.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.localeTestValue = const Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hant',
    );
    addTearDown(dispatcher.clearLocaleTestValue);
  });
  await testMain();
}
