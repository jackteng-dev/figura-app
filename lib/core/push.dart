import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'api.dart';
import 'models.dart';

String? pushRoute(Object? value) {
  try {
    return _pushRoute(value);
  } on FormatException {
    return null;
  }
}

String? _pushRoute(Object? value) {
  if (value is! String || !value.startsWith('/shop/') || value.contains('\\')) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (RegExp(r'(^|/)\.{1,2}(/|$)')
      .hasMatch(Uri.decodeComponent(value.split('?').first))) {
    return null;
  }
  if (uri == null ||
      uri.hasAuthority ||
      uri.hasScheme ||
      uri.hasFragment ||
      uri.pathSegments.any(
        (s) => s == '.' || s == '..' || s.contains('/') || s.contains('\\'),
      )) {
    return null;
  }
  String? id(String? value) =>
      value != null && RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value)
      ? value
      : null;
  final focus = uri.queryParametersAll['focus']?.length == 1
      ? id(uri.queryParameters['focus'])
      : null;
  if (uri.path == '/shop/orders' && focus != null) {
    return '/orders/stock/$focus';
  }
  if (uri.path == '/shop/preorder-orders' && focus != null) {
    return '/orders/preorder/$focus';
  }
  if (uri.pathSegments.length == 3 && uri.pathSegments[1] == 'products') {
    final product = id(uri.pathSegments[2]);
    if (product != null) return '/products/$product';
  }
  if (uri.path == '/shop/account/security') return '/account/security';
  return '/account/notifications';
}

class PushSettings {
  final String apiKey, appId, senderId, projectId;
  const PushSettings({
    this.apiKey = const String.fromEnvironment('FIREBASE_API_KEY'),
    this.appId = const String.fromEnvironment('FIREBASE_APP_ID'),
    this.senderId = const String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    ),
    this.projectId = const String.fromEnvironment('FIREBASE_PROJECT_ID'),
  });
  bool supported({required bool web, required TargetPlatform platform}) =>
      !web &&
      platform == TargetPlatform.android &&
      [apiKey, appId, senderId, projectId].every((v) => v.trim().isNotEmpty);
  FirebaseOptions get options => FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
  );
}

class PushMessage {
  final String? title, body;
  final Object? url;
  const PushMessage({this.title, this.body, this.url});
  factory PushMessage.fromFirebase(RemoteMessage message) => PushMessage(
    title: message.notification?.title,
    body: message.notification?.body,
    url: message.data['url'],
  );
}

@pragma('vm:entry-point')
Future<void> figuraBackgroundMessage(RemoteMessage message) async {
  // Fixed diagnostic only. Never log message data or start network requests here.
  debugPrint('Figura background notification received');
}

abstract interface class PushTransport {
  Future<void> initialize(PushSettings settings);
  Future<bool> requestPermission();
  Future<String?> getToken();
  Future<void> deleteToken();
  Stream<String> get tokenRefresh;
  Stream<PushMessage> get foreground;
  Stream<PushMessage> get opened;
  Future<PushMessage?> initialMessage();
}

class FirebasePushTransport implements PushTransport {
  @override
  Future<void> initialize(PushSettings settings) async {
    await Firebase.initializeApp(options: settings.options);
    await FirebaseMessaging.instance.setAutoInitEnabled(false);
    FirebaseMessaging.onBackgroundMessage(figuraBackgroundMessage);
  }

  @override
  Future<bool> requestPermission() async {
    final result = await FirebaseMessaging.instance.requestPermission();
    return result.authorizationStatus == AuthorizationStatus.authorized ||
        result.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  // Deliberately use the requested token lifecycle API from the pinned SDK.
  // ignore: deprecated_member_use
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();
  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => FirebaseMessaging.instance.deleteToken();
  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefresh => FirebaseMessaging.instance.onTokenRefresh;
  @override
  Stream<PushMessage> get foreground =>
      FirebaseMessaging.onMessage.map(PushMessage.fromFirebase);
  @override
  Stream<PushMessage> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromFirebase);
  @override
  Future<PushMessage?> initialMessage() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();
    return message == null ? null : PushMessage.fromFirebase(message);
  }
}

class PushService extends ChangeNotifier {
  final ShopApi api;
  final Writes writes;
  final PushSettings settings;
  final PushTransport transport;
  final bool native;
  PushService(
    this.api,
    this.writes, {
    required this.native,
    this.settings = const PushSettings(),
    PushTransport? transport,
  }) : transport = transport ?? FirebasePushTransport() {
    api.beforeLogout = cleanup;
    writes.addListener(_writesChanged);
  }
  final messages = StreamController<PushMessage>.broadcast();
  final routes = StreamController<String>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool available = false, busy = false, _initialized = false, _disposed = false;
  String notice = '此裝置未設定 Android 推播，或目前平台不支援。';
  Future<void>? _checking, _registration;
  bool _loggingOut = false;
  String get _deviceKey => 'push_device_${api.customer!['id']}';

  Future<void> check() {
    if (_checking != null) return _checking!;
    final future = _check();
    _checking = future;
    return future.whenComplete(() => _checking = null);
  }

  Future<void> _check() async {
    if (!native ||
        !settings.supported(web: kIsWeb, platform: defaultTargetPlatform) ||
        !api.signedIn) {
      return;
    }
    final generation = api.sessionGeneration;
    try {
      final config = object(await api.request('GET', 'push/config'));
      if (_disposed || generation != api.sessionGeneration) return;
      // `enabled` describes Web Push only; Android registration needs the explicit FCM flag.
      if (config['fcmEnabled'] != true) {
        available = false;
        notice = '伺服器尚未開放推播，請稍後重試。';
      } else {
        if (!_initialized) {
          await transport.initialize(settings);
          if (_disposed) return;
          _initialized = true;
          _subscriptions.add(
            transport.tokenRefresh.listen((token) => _rotate(token)),
          );
          _subscriptions.add(
            transport.foreground.listen((m) {
              if (api.signedIn && !_loggingOut) messages.add(m);
            }),
          );
          _subscriptions.add(transport.opened.listen(_open));
          final initial = await transport.initialMessage();
          if (!_disposed && initial != null) _open(initial);
        }
        if (_disposed || generation != api.sessionGeneration) return;
        available = true;
        notice = '此裝置可啟用推播；實際送達依伺服器與通知權限設定。';
        // App start / sign-in is the explicit retry point after a failed rotation.
        _rotationFailed = false;
        unawaited(_syncPending().catchError((Object _) {}));
      }
    } catch (_) {
      if (_disposed || generation != api.sessionGeneration) return;
      available = false;
      notice = '伺服器尚未開放推播，請稍後重試。';
    }
    if (!_disposed) notifyListeners();
  }

  String get _pendingTokenKey => 'push_token_pending_${api.customer!['id']}';

  String get _retiringKey => 'push_retiring_${api.customer!['id']}';
  Future<void> _rotationQueue = Future.value();

  /// Rotations run one at a time: two refreshes must not both retire the same row and register twice.
  Future<void> _enqueue(Future<void> Function() action) {
    final next = _rotationQueue.then((_) => action());
    _rotationQueue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _rotate(String token) => _enqueue(() => _rotateOnce(token));

  /// Replays a recorded token once nothing else blocks it (read at run time, so a finished rotation is a no-op).
  Future<void> _syncPending({bool auto = false}) => _enqueue(() async {
    // Checked when the queued sync runs: the failure that caused the trigger may be recorded only after it fired.
    if (!api.signedIn || (auto && _rotationFailed)) return;
    final pending = await api.store.read(_pendingTokenKey);
    if (pending != null) await _rotateOnce(pending);
  });

  bool _writesBlocked = false, _rotationFailed = false;

  /// Bumped when the user removes this phone, so a rotation already past its GET cannot revive it.
  int _forgetEpoch = 0;
  String? _rotatingFrom;

  /// Auto-sync only on the transition "another write was pending → resolved", and not after a failed attempt
  /// (a rejected registration must not loop). App start and sign-in still retry through check().
  void _writesChanged() {
    final blocked = writes.pending != null || writes.busy;
    final released = _writesBlocked && !blocked;
    _writesBlocked = blocked;
    if (released && !_rotationFailed && available && !_loggingOut) {
      unawaited(_syncPending(auto: true).catchError((Object _) {}));
    }
  }

  /// FCM token rotation.
  /// - The newest token is recorded before any network call, so a failure or another pending write only delays it.
  /// - Only a device the server still lists as enabled is replaced: a row disabled without our own retirement marker
  ///   was removed by the user (here or on the Web), so rotation stops instead of re-enabling it.
  /// - The old row is retired before registering, so rotation never consumes the 10-device limit.
  Future<void> _rotateOnce(String token) async {
    final generation = api.sessionGeneration, epoch = _forgetEpoch;
    if (!api.signedIn || _loggingOut || !available) return;
    var registering = false;
    try {
      final key = _deviceKey,
          pendingKey = _pendingTokenKey,
          retiringKey = _retiringKey;
      final old = await api.store.read(key);
      // Nothing to rotate unless push is enabled here: a device ID, a recorded token, or the first registration
      // still awaiting its unknown result (its retry would otherwise leave this newer token unsynced).
      final firstRegistration = writes.pending?.path == 'push-devices';
      if (old == null &&
          await api.store.read(pendingKey) == null &&
          !firstRegistration) {
        return;
      }
      await api.store.write(pendingKey, token);
      if (writes.pending != null || writes.busy) return;
      if (old != null) {
        _rotatingFrom = old;
        final devices = await api.request('GET', 'push-devices');
        if (generation != api.sessionGeneration || epoch != _forgetEpoch) {
          return;
        }
        final active =
            devices is List &&
            devices.any(
              (d) => d is Map && d['id'] == old && d['enabled'] == true,
            );
        if (!active && await api.store.read(retiringKey) != old) {
          await forgetLocal();
          return;
        }
        if (active) {
          // Marker first: if the DELETE response is lost, the next attempt knows the row was retired by us.
          await api.store.write(retiringKey, old);
          await api.request(
            'DELETE',
            'push-devices/${Uri.encodeComponent(old)}',
          );
        }
        if (epoch != _forgetEpoch) return;
        // The retiring marker stays until the replacement is registered, so a removal of the old device that
        // completes after this rotation failed or exited is still recognized by forgetLocal().
        await api.store.delete(key);
      }
      if (generation != api.sessionGeneration ||
          _loggingOut ||
          epoch != _forgetEpoch) {
        return;
      }
      registering = true;
      // Not registered (push became unavailable meanwhile): keep the recorded token for the next check().
      if (!await registerToken(token)) return;
      if (epoch != _forgetEpoch) {
        // The user removed this phone while the replacement was being registered: retire the replacement too.
        final id = await api.store.read(key);
        if (id != null) {
          await api.request(
            'DELETE',
            'push-devices/${Uri.encodeComponent(id)}',
          );
        }
        await _clearLocal();
        return;
      }
      await api.store.delete(retiringKey);
      if (await api.store.read(pendingKey) == token) {
        await api.store.delete(pendingKey);
      }
      _rotationFailed = false;
    } catch (_) {
      // Pause auto-sync only on a definite rejection of the registration write: its own busy→idle transition would
      // otherwise retrigger it forever. An unknown result keeps its pending write (released later by the user), and a
      // failed GET/retirement DELETE involves no write, so neither can loop and both stay eligible for auto-sync.
      _rotationFailed = registering && writes.pending == null;
      _setNotice('推播註冊失敗，請核對未完成操作後重試。');
    } finally {
      _rotatingFrom = null;
    }
  }

  /// The user removed this device: stop token rotation from silently re-enabling it.
  Future<void> forgetLocal([String? removedId]) async {
    if (!api.signedIn) return;
    if (removedId != null &&
        removedId != _rotatingFrom &&
        await api.store.read(_deviceKey) != removedId &&
        await api.store.read(_retiringKey) != removedId) {
      return;
    }
    _forgetEpoch++;
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    final key = _deviceKey;
    await api.store.delete(key);
    await api.store.delete(_pendingTokenKey);
    await api.store.delete(_retiringKey);
  }

  void _setNotice(String value) {
    if (_disposed) return;
    notice = value;
    notifyListeners();
  }

  void _open(PushMessage message) {
    if (_disposed || !api.signedIn || _loggingOut) return;
    final route = pushRoute(message.url);
    if (route != null) routes.add(route);
  }

  Future<void> enable() async {
    if (busy || _loggingOut) return;
    busy = true;
    notifyListeners();
    final generation = api.sessionGeneration;
    try {
      await check();
      if (!available || generation != api.sessionGeneration || !api.signedIn) {
        return;
      }
      if (writes.pending != null || writes.busy) {
        throw ShopError.ui('請先核對上一筆操作');
      }
      if (!await transport.requestPermission()) {
        _setNotice('通知權限未開啟，請到系統設定允許通知後重試。');
        return;
      }
      final token = await transport.getToken();
      if (generation != api.sessionGeneration || !api.signedIn || _loggingOut) {
        return;
      }
      if (token == null || token.isEmpty) {
        throw ShopError.ui('推播註冊失敗，請核對未完成操作後重試。');
      }
      await registerToken(token);
    } catch (_) {
      _setNotice('推播註冊失敗，請核對未完成操作後重試。');
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Returns false when nothing was registered because push or the session went away meanwhile.
  Future<bool> registerToken(String token) async {
    final generation = api.sessionGeneration;
    if (_registration != null) await _registration;
    if (!available ||
        !api.signedIn ||
        _loggingOut ||
        generation != api.sessionGeneration) {
      return false;
    }
    final key = _deviceKey;
    final future = () async {
      final result = object(
        await writes.run('POST', 'push-devices', {
          'requestId': const Uuid().v4(),
          'kind': 'FCM',
          'token': token,
          'label': 'Android App',
        }, replayable: true),
      );
      final id = result['id'];
      if (id is! String || id.isEmpty) {
        throw ShopError.ui('推播註冊失敗，請核對未完成操作後重試。');
      }
      await api.store.write(key, id);
      _setNotice('已在此裝置啟用推播。');
    }();
    _registration = future;
    try {
      await future;
      return true;
    } finally {
      _registration = null;
    }
  }

  Future<void> cleanup() async {
    _loggingOut = true;
    try {
      try {
        await _checking;
      } catch (_) {
        /* Initialization may fail. */
      }
      try {
        await _registration;
      } catch (_) {
        /* Keep logout progressing. */
      }
      if (api.signedIn) {
        final key = _deviceKey;
        try {
          final id = await api.store.read(key);
          if (id != null) {
            await api.request(
              'DELETE',
              'push-devices/${Uri.encodeComponent(id)}',
            );
          }
        } catch (_) {
          /* Best effort, no credential logging. */
        }
        try {
          await api.store.delete(key);
          await api.store.delete(_pendingTokenKey);
          await api.store.delete(_retiringKey);
        } catch (_) {
          /* Still delete FCM token. */
        }
      }
      if (_initialized) {
        try {
          await transport.deleteToken();
        } catch (_) {
          /* Best effort. */
        }
      }
      available = false;
      notice = '此裝置未設定 Android 推播，或目前平台不支援。';
    } finally {
      _loggingOut = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    api.beforeLogout = null;
    writes.removeListener(_writesChanged);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    messages.close();
    routes.close();
    super.dispose();
  }
}
