import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'api.dart';
import 'locale_settings.dart';
import 'storage.dart';
import 'oidc.dart';
import 'push.dart';

import 'package:flutter/foundation.dart';

final apiProvider = ChangeNotifierProvider<ShopApi>(
  (ref) => throw UnimplementedError('Inject ShopApi at startup'),
);
// Session-only capability latch; survives catalog screen disposal and login.
final semanticSearchDisabledProvider = StateProvider<bool>((ref) => false);
final writesProvider = ChangeNotifierProvider<Writes>(
  (ref) => Writes(ref.read(apiProvider)),
);
final oidcProvider = ChangeNotifierProvider<OidcFlow>((ref) {
  final api = ref.read(apiProvider);
  return OidcFlow(api, available: !kIsWeb && api.store is NativeStore);
});
final pushProvider = ChangeNotifierProvider<PushService>(
  (ref) => PushService(
    ref.read(apiProvider),
    ref.read(writesProvider),
    native: !kIsWeb && ref.read(apiProvider).store is NativeStore,
  ),
);
final startupProvider = FutureProvider<void>((ref) async {
  await ref.read(localeSettingsProvider).restore();
  await ref.read(apiProvider).restore();
  await ref.read(writesProvider).restore();
});
