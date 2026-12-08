import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'models.dart';
import 'pkce.dart';

const appLinkHost = String.fromEnvironment(
  'APP_LINK_HOST',
  defaultValue: 'figura.jackteng.dev',
);

String? oidcCallbackProvider(Uri uri, {String host = appLinkHost}) {
  if (uri.scheme != 'https' ||
      uri.host != host ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      (uri.hasPort && uri.port != 443)) {
    return null;
  }
  for (final provider in ['google', 'line']) {
    if (uri.path == '/app/oidc/$provider/callback') return provider;
  }
  return null;
}

bool matchesOidcState(Uri uri, String state) =>
    uri.queryParametersAll['state']?.length == 1 &&
    uri.queryParameters['state'] == state;

class OidcEvent {
  final String status;
  final String? challenge;
  const OidcEvent(this.status, [this.challenge]);
}

class OidcFlow extends ChangeNotifier {
  final ShopApi api;
  final bool available;
  final Future<bool> Function(Uri) launch;
  final Duration timeout;
  OidcFlow(
    this.api, {
    required this.available,
    Future<bool> Function(Uri)? launch,
    this.timeout = const Duration(minutes: 10),
  }) : launch =
           launch ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)) {
    api.addListener(_sessionChanged);
  }
  final events = StreamController<OidcEvent>.broadcast();
  StreamSubscription<Uri>? _links;
  Timer? _timer;
  String? _verifier, _state, _provider;
  int? _generation;
  bool busy = false;
  String? notice;
  int revision = 0;
  bool _disposed = false;
  int _attempt = 0;
  DateTime? _expiresAt;
  bool _link = false;
  Future<void> _storageQueue = Future.value();
  Future<void> _storage(Future<void> Function() action) {
    final next = _storageQueue.then((_) => action());
    _storageQueue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _deletePending() =>
      _storage(() => api.store.delete('oidc_pending'));

  Future<void> restorePending() async {
    if (!available || busy) return;
    try {
      final value = await api.store.read('oidc_pending');
      if (_disposed || busy || value == null) return;
      final data = object(jsonDecode(value));
      final expires = DateTime.tryParse(data['expiresAt'] as String? ?? '');
      final verifier = data['verifier'],
          state = data['state'],
          provider = data['provider'];
      final link = data['intent'] == 'LINK';
      // A LINK flow is bound server-side to the session that started it; restarting the App refreshes that session,
      // so the callback can never succeed. Say so now instead of failing after the user finishes at the provider.
      if (link) {
        await _deletePending();
        if (!_disposed) {
          notice = '第三方授權失敗，請重試。';
          notifyListeners();
        }
        return;
      }
      if (expires == null ||
          !expires.isAfter(DateTime.now()) ||
          expires.difference(DateTime.now()) > const Duration(minutes: 10) ||
          verifier is! String ||
          !RegExp(r'^[A-Za-z0-9_-]{43,128}$').hasMatch(verifier) ||
          state is! String ||
          state.isEmpty ||
          !['google', 'line'].contains(provider) ||
          (link
              ? (!api.signedIn || data['owner'] != api.customer?['id'])
              : api.signedIn)) {
        await _deletePending();
        return;
      }
      ++_attempt;
      _generation = api.sessionGeneration;
      _provider = provider as String;
      _verifier = verifier;
      _state = state;
      _expiresAt = expires;
      _link = link;
      busy = true;
      _timer = Timer(
        expires.difference(DateTime.now()),
        () => fail('授權已逾時，請重試。'),
      );
      notice = '正在等待外部瀏覽器授權。完成後請返回 App。';
      notifyListeners();
    } catch (_) {
      await _deletePending();
    }
  }

  Future<List<String>> providers() async {
    if (!available) return [];
    try {
      final data = await api.oidcRequest('GET', 'providers');
      return data is List
          ? data.whereType<String>().where(['google', 'line'].contains).toList()
          : [];
    } catch (_) {
      return [];
    }
  }

  Future<void> listenLinks({
    Stream<Uri>? stream,
    Future<Uri?> Function()? initialLink,
  }) async {
    if (!available || _links != null) return;
    try {
      await restorePending();
      if (_disposed) return;
      final links = stream == null ? AppLinks() : null;
      _links = (stream ?? links!.uriLinkStream).listen(
        handleLink,
        onError: (_) => fail(),
      );
      final initial = await (initialLink?.call() ?? links!.getInitialLink());
      if (!_disposed && initial != null) await handleLink(initial);
    } catch (_) {
      /* Unsupported platforms never interrupt app startup. */
    }
  }

  void _sessionChanged() {
    if (_generation != null && _generation != api.sessionGeneration) {
      cancel(silent: true);
    }
  }

  Future<void> start(
    String provider, {
    bool link = false,
    String? password,
  }) async {
    if (!available || busy || !['google', 'line'].contains(provider)) return;
    final attempt = ++_attempt;
    busy = true;
    notice = '正在等待外部瀏覽器授權。完成後請返回 App。';
    _generation = api.sessionGeneration;
    _provider = provider;
    _link = link;
    _expiresAt = DateTime.now().add(timeout);
    _verifier = createPkceVerifier();
    final generation = _generation;
    notifyListeners();
    _timer = Timer(timeout, () => fail('授權已逾時，請重試。'));
    try {
      if (link) {
        await api.request('POST', 'auth/reauth', body: {'password': password});
      }
      if (_disposed ||
          !busy ||
          attempt != _attempt ||
          generation != api.sessionGeneration) {
        return;
      }
      final verifier = _verifier!;
      final device = await api.deviceId();
      if (_disposed ||
          !busy ||
          attempt != _attempt ||
          generation != api.sessionGeneration) {
        return;
      }
      final data = object(
        await api.oidcRequest(
          'POST',
          '$provider/start',
          body: {
            'intent': link ? 'LINK' : 'LOGIN',
            'deviceId': device,
            'rememberMe': false,
            'codeChallenge': pkceChallenge(verifier),
          },
        ),
      );
      if (_disposed ||
          !busy ||
          attempt != _attempt ||
          generation != api.sessionGeneration) {
        return;
      }
      final state = data['state'];
      final url = Uri.tryParse(data['authorizationUrl'] as String? ?? '');
      if (state is! String ||
          state.isEmpty ||
          url == null ||
          url.scheme != 'https' ||
          url.host.isEmpty ||
          url.userInfo.isNotEmpty) {
        fail();
        return;
      }
      _state = state;
      final record = jsonEncode({
        'verifier': verifier,
        'state': state,
        'provider': provider,
        'intent': link ? 'LINK' : 'LOGIN',
        'owner': api.customer?['id'],
        'expiresAt': _expiresAt!.toIso8601String(),
      });
      await _storage(() => api.store.write('oidc_pending', record));
      if (_disposed || !busy || attempt != _attempt) return;
      if (!await launch(url) && !_disposed && attempt == _attempt) {
        fail('無法開啟授權頁面，請重試。');
      }
    } catch (_) {
      if (!_disposed && busy && attempt == _attempt) fail();
    }
  }

  Future<void> handleLink(Uri uri) async {
    final provider = oidcCallbackProvider(uri);
    if (_disposed ||
        provider == null ||
        !busy ||
        _state == null ||
        provider != _provider ||
        !matchesOidcState(uri, _state!)) {
      return;
    }
    if (uri.queryParameters.containsKey('error')) {
      cancel();
      return;
    }
    final code = uri.queryParameters['code'];
    if (code == null ||
        code.isEmpty ||
        uri.queryParametersAll['code']?.length != 1) {
      fail();
      return;
    }
    final verifier = _verifier!, state = _state!, generation = _generation!;
    final attempt = _attempt;
    final link = _link;
    if (_expiresAt == null || !_expiresAt!.isAfter(DateTime.now())) {
      fail('授權已逾時，請重試。');
      return;
    }
    if (generation != api.sessionGeneration) {
      cancel(silent: true);
      return;
    }
    // Consume once before awaiting network; duplicate OS delivery cannot exchange twice.
    _state = null;
    _verifier = null;
    _timer?.cancel();
    try {
      await _deletePending();
      if (_disposed ||
          !busy ||
          attempt != _attempt ||
          generation != api.sessionGeneration) {
        return;
      }
      final data = object(
        await api.oidcRequest(
          'POST',
          '$provider/callback',
          body: {'code': code, 'state': state, 'codeVerifier': verifier},
        ),
      );
      if (_disposed ||
          generation != api.sessionGeneration ||
          !busy ||
          attempt != _attempt) {
        return;
      }
      final status = data['status'];
      if (!link && status == 'LOGGED_IN' && data['session'] is Map) {
        if (!await api.acceptOidcSession(object(data['session']), generation)) {
          return;
        }
        notice = null;
        events.add(const OidcEvent('LOGIN'));
      } else if (!link &&
          (status == 'MFA_REQUIRED' || data['mfaRequired'] == true)) {
        final challenge = data['challenge'];
        if (challenge is! String || challenge.isEmpty) {
          fail();
          return;
        }
        notice = null;
        events.add(OidcEvent('MFA_REQUIRED', challenge));
      } else if (status == 'UNLINKED') {
        notice = '此 Google／LINE 帳號尚未綁定，請先用帳號密碼登入，再到帳號設定綁定';
      } else if (link && status == 'LINKED') {
        notice = '第三方帳號已綁定。';
        revision++;
      } else {
        fail();
        return;
      }
      _clear();
      notifyListeners();
    } catch (_) {
      if (!_disposed && attempt == _attempt) fail();
    }
  }

  void _clear() {
    ++_attempt;
    _timer?.cancel();
    _state = null;
    _verifier = null;
    _provider = null;
    _generation = null;
    _expiresAt = null;
    unawaited(_deletePending().catchError((Object _) {}));
    busy = false;
  }

  void cancel({bool silent = false}) {
    _clear();
    notice = silent ? null : '已取消授權，可以重試。';
    notifyListeners();
  }

  void fail([String text = '第三方授權失敗，請重試。']) {
    _clear();
    notice = text;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _links?.cancel();
    events.close();
    api.removeListener(_sessionChanged);
    super.dispose();
  }
}
