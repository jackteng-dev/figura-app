import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';
import 'storage.dart';

class ShopError implements Exception {
  final String message;
  final int? status;
  final bool uncertain;
  final bool translateMessage;
  final String? errorCode;

  /// 伺服器回傳的說明文字（只在註冊等需要告訴使用者具體原因時採用）。
  final String? detail;
  ShopError(
    this.message, {
    this.status,
    this.uncertain = false,
    this.translateMessage = false,
    this.detail,
    this.errorCode,
  });
  ShopError.ui(
    this.message, {
    this.status,
    this.uncertain = false,
    this.detail,
    this.errorCode,
  }) : translateMessage = true;
  @override
  String toString() => message;
}

Uri validateBase(String value, {required bool development}) {
  final uri = Uri.parse(value);
  final devHost = {
    'localhost',
    '127.0.0.1',
    '10.0.2.2',
    '::1',
  }.contains(uri.host);
  if (uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.scheme != 'https' &&
          !(development && devHost && uri.scheme == 'http')) ||
      !uri.path.endsWith('/figura/api/')) {
    throw ShopError.ui('API 位址需為 HTTPS，並以 /figura/api/ 結尾');
  }
  return uri;
}

/// API maintenance read-only mode (figura-api item B): writes answer 503 MAINTENANCE_READ_ONLY.
const maintenanceErrorCode = 'MAINTENANCE_READ_ONLY';

class ShopApi extends ChangeNotifier {
  final Dio dio;

  /// While set and in the future, the shell shows the maintenance banner. Capped to a 60-second probe window because the
  /// deployment usually switches read-only off long before its TTL; a successful write clears it at once.
  DateTime? maintenanceUntil;
  Timer? _maintenanceTimer;
  bool get maintenance =>
      maintenanceUntil != null && DateTime.now().isBefore(maintenanceUntil!);
  void _noteMaintenance(dynamic data, String? retryAfter) {
    final fromBody = data is Map && data['data'] is Map
        ? (data['data'] as Map)['retryAfterSeconds']
        : null;
    final seconds =
        ((fromBody is num
                    ? fromBody.toInt()
                    : int.tryParse(retryAfter ?? '')) ??
                60)
            .clamp(5, 60);
    maintenanceUntil = DateTime.now().add(Duration(seconds: seconds));
    _maintenanceTimer?.cancel();
    _maintenanceTimer = Timer(Duration(seconds: seconds), clearMaintenance);
    notifyListeners();
  }

  @override
  void dispose() {
    _maintenanceTimer?.cancel();
    _maintenanceTimer = null;
    super.dispose();
  }

  void clearMaintenance() {
    _maintenanceTimer?.cancel();
    _maintenanceTimer = null;
    if (maintenanceUntil == null) return;
    maintenanceUntil = null;
    notifyListeners();
  }

  final PrivateStore store;
  String? accessToken;
  Json? customer;
  Future<void>? _refreshing;
  ({String token, String cookie})? _policyCsrf;
  int _generation = 0;
  Future<void> _credentialQueue = Future.value();
  Future<void> _credentials(Future<void> Function() action) {
    final next = _credentialQueue.then((_) => action());
    _credentialQueue = next.catchError((Object _) {});
    return next;
  }

  ShopApi({
    required this.store,
    required String baseUrl,
    Dio? client,
    bool development = false,
  }) : dio = client ?? Dio() {
    dio.options.baseUrl = validateBase(
      baseUrl,
      development: development,
    ).toString();
    dio.options.connectTimeout = const Duration(seconds: 10);
    dio.options.receiveTimeout = const Duration(seconds: 20);
    dio.options.sendTimeout = const Duration(seconds: 20);
    // No logging, persistent cookie jar, or general retry interceptors.
  }
  bool get signedIn => customer != null && accessToken != null;
  int get sessionGeneration => _generation;
  Future<void> Function()? beforeLogout;

  Future<String> deviceId() async {
    final device = await store.read('device_id') ?? const Uuid().v4();
    await store.write('device_id', device);
    return device;
  }

  Future<dynamic> oidcRequest(String method, String path, {Json? body}) => _raw(
    method,
    'mobile/customer/auth/oidc/$path',
    body: body,
    token: signedIn ? accessToken : null,
  );

  Future<bool> acceptOidcSession(Json session, int generation) async {
    if (generation != _generation) return false;
    await _accept(session, generation);
    return generation == _generation && signedIn;
  }

  Future<dynamic> _raw(
    String method,
    String path, {
    Json? body,
    String? token,
    Map<String, String>? headers,
    Duration? receiveTimeout,
  }) async => object(
    (await _send(
      method,
      path,
      body: body,
      token: token,
      headers: headers,
      receiveTimeout: receiveTimeout,
    )).data,
  )['data'];

  Future<Response<dynamic>> _send(
    String method,
    String path, {
    Json? body,
    String? token,
    Map<String, String>? headers,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await dio.request<dynamic>(
        path,
        data: body,
        options: Options(
          method: method,
          receiveTimeout: receiveTimeout,
          headers: {
            ...?headers,
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );
      final envelope = object(response.data);
      if (envelope['code'] != 0) throw ShopError.ui('伺服器未接受操作');
      if (method != 'GET' && method != 'HEAD') clearMaintenance();
      return response;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      // Refused before any processing: definitely not applied, so not "uncertain"; the session is kept.
      if (status == 503 &&
          data is Map &&
          data['errorCode'] == maintenanceErrorCode) {
        _noteMaintenance(data, e.response?.headers.value('retry-after'));
        throw ShopError.ui(
          '系統維護中，請稍後',
          status: 503,
          errorCode: maintenanceErrorCode,
        );
      }
      final detail = data is Map && data['message'] is String
          ? data['message'] as String
          : null;
      // A lost response or 5xx may follow a committed transaction.
      throw ShopError.ui(
        status == 401
            ? '請重新登入'
            : status == 409
            ? '資料已更新，請重新核對'
            : status == 404
            ? '找不到資料'
            : status == 400
            ? '請檢查輸入內容'
            : status == 403
            ? '此操作目前無法使用'
            : '連線失敗，請稍後重試',
        status: status,
        uncertain: status == null || status >= 500,
        detail: detail,
        errorCode: data is Map && data['errorCode'] is String
            ? data['errorCode'] as String
            : null,
      );
    }
  }

  String contentLocale = 'zh-Hant';
  String _localizedPath(String path) {
    if (!['en', 'ja'].contains(contentLocale)) return path;
    final uri = Uri.parse(path);
    // Preserve repeated filters/coupon query values.
    return uri
        .replace(
          queryParameters: {...uri.queryParametersAll, 'locale': contentLocale},
        )
        .toString();
  }

  Future<dynamic> publicGet(String path) =>
      _raw('GET', _localizedPath('catalog/$path'));

  Future<dynamic>? _exchangeRates;
  Future<dynamic> exchangeRates() => _exchangeRates ??= _loadExchangeRates();
  Future<dynamic> _loadExchangeRates() async {
    // Preserve the JSON decimal token before jsonDecode can turn it into double.
    final response = await dio.get<dynamic>(
      'mobile/catalog/exchange-rates',
      options: Options(responseType: ResponseType.plain),
    );
    final raw = response.data;
    final decoded = raw is String
        ? jsonDecode(
            raw.replaceAllMapped(
              RegExp(
                r'("twdPerUnit"\s*:\s*)(\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)(?=\s*[,}])',
              ),
              (m) => '${m[1]}"${m[2]}"',
            ),
          )
        : raw;
    final envelope = object(decoded);
    if (envelope['code'] != 0) throw ShopError.ui('無法讀取資料');
    return envelope['data'];
  }

  Future<dynamic> publicPageGet(String path) => _raw('GET', path);

  // Public mobile AI endpoints also allow guests. Questions never enter the
  // persistent business-write queue or use automatic Bearer refresh.
  Future<dynamic> semanticSearch(String query) => _raw(
    'GET',
    Uri(
      path: 'mobile/catalog/semantic-search',
      queryParameters: {'q': query, 'limit': '20'},
    ).toString(),
  );

  Future<dynamic> askPolicy(String question) async {
    final body = {'question': question};
    try {
      for (var attempt = 0; ; attempt++) {
        final csrf = _policyCsrf ??= await _fetchPolicyCsrf();
        try {
          return await _raw(
            'POST',
            'mobile/support/ai/ask',
            body: body,
            token: signedIn ? accessToken : null,
            headers: {'X-XSRF-TOKEN': csrf.token, 'Cookie': csrf.cookie},
            // The local model's default chat budget is 25s, plus embedding time.
            receiveTimeout: const Duration(seconds: 40),
          );
        } on ShopError catch (e) {
          if (e.status != 403 || e.errorCode != 'CSRF_INVALID') rethrow;
          _policyCsrf = null;
          if (attempt != 0) rethrow;
          // Explicit rejection happened before processing; resend only once.
        }
      }
    } on ShopError catch (e) {
      if (e.status == 429) throw ShopError.ui('請稍後再試', status: 429);
      rethrow;
    }
  }

  Future<({String token, String cookie})> _fetchPolicyCsrf() async {
    final response = await _send('GET', 'auth/csrf');
    final token = object(object(response.data)['data'])['token'];
    final cookies = response.headers['set-cookie'] ?? [];
    if (token is String &&
        token.isNotEmpty &&
        !RegExp(r'[\s;,]').hasMatch(token)) {
      final cookie = 'XSRF-TOKEN=$token';
      if (cookies.any((value) => value.split(';').first.trim() == cookie)) {
        return (token: token, cookie: cookie);
      }
    }
    throw ShopError.ui('無法取得操作驗證，請稍後重試');
  }

  Future<dynamic> request(String method, String path, {Json? body}) async {
    if (!signedIn) throw ShopError.ui('請先登入', status: 401);
    final token = accessToken;
    final generation = _generation;
    try {
      return await _raw(
        method,
        method == 'GET' &&
                (path.startsWith('catalog/products/') || path == 'browsing')
            ? _localizedPath('mobile/customer/$path')
            : 'mobile/customer/$path',
        body: body,
        token: token,
      );
    } on ShopError catch (e) {
      if (e.status != 401) rethrow;
      if (_generation != generation || !signedIn) rethrow;
      if (token == accessToken) await refresh();
      if (_generation != generation || !signedIn) {
        throw ShopError.ui('請重新登入', status: 401);
      }
      return _raw(
        method,
        method == 'GET' &&
                (path.startsWith('catalog/products/') || path == 'browsing')
            ? _localizedPath('mobile/customer/$path')
            : 'mobile/customer/$path',
        body: body,
        token: accessToken,
      );
    }
  }

  /// 註冊：手機＋Email＋密碼（後端已停用帳號名稱與暱稱）。註冊不會自動登入。
  Future<void> register({
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      await _raw(
        'POST',
        'mobile/customer/auth/register',
        body: {'email': email, 'phone': phone, 'password': password},
      );
    } on ShopError catch (e) {
      // 400／409（格式、Email 或手機已被使用）採用伺服器說明；其他維持原本的通用訊息
      if ((e.status == 400 || e.status == 409) && e.detail != null) {
        throw ShopError(e.detail!, status: e.status);
      }
      rethrow;
    }
  }

  /// 登入：[identifier] 為手機或 Email。後端欄位名稱沿用 `username`。
  /// 帳號已啟用雙因素驗證時不建立登入，回傳一次性 challenge，需再呼叫 [loginMfa]。
  Future<String?> login(String identifier, String password) async {
    final generation = ++_generation;
    var device = await store.read('device_id');
    device ??= const Uuid().v4();
    await store.write('device_id', device);
    final data = object(
      await _raw(
        'POST',
        'mobile/customer/auth/login',
        body: {
          'username': identifier,
          'password': password,
          'deviceId': device,
          'rememberMe': false,
        },
      ),
    );
    if (generation != _generation) return null;
    if (data['mfaRequired'] == true && data['challenge'] is String) {
      return data['challenge'] as String;
    }
    await _accept(data, generation);
    return null;
  }

  /// P11：以驗證 App 的 6 位數驗證碼或備用碼完成雙因素登入。
  Future<void> loginMfa(String challenge, String code) async {
    final generation = ++_generation;
    final data = object(
      await _raw(
        'POST',
        'mobile/customer/auth/login/mfa',
        body: {'challenge': challenge, 'code': code},
      ),
    );
    if (generation != _generation) return;
    await _accept(data, generation);
  }

  Future<void> _accept(Json data, int generation) => _credentials(() async {
    if (generation != _generation) return;
    // Refresh is one secure value. No password or access token is persisted.
    await store.write('refresh_token', data['refreshToken'] as String);
    if (generation != _generation) return;
    accessToken = data['accessToken'] as String;
    customer = object(data['customer']);
    notifyListeners();
  });

  Future<void> restore() async {
    if (await store.read('refresh_token') == null) return;
    try {
      await refresh();
    } on ShopError catch (e) {
      if (e.status != 401) rethrow;
    }
  }

  Future<void> refresh() {
    if (_refreshing != null) return _refreshing!;
    final generation = _generation;
    final future = _refresh(generation);
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  Future<void> _refresh(int generation) async {
    final refresh = await store.read('refresh_token');
    if (refresh == null) throw ShopError.ui('請重新登入', status: 401);
    try {
      final data = object(
        await _raw(
          'POST',
          'mobile/customer/auth/refresh',
          body: {'refreshToken': refresh},
        ),
      );
      if (generation != _generation) {
        // A response may arrive after logout. Revoke the rotated pair before logout completes.
        await _raw(
          'POST',
          'mobile/customer/auth/logout',
          body: {'refreshToken': data['refreshToken']},
        );
        return;
      }
      await _accept(data, generation);
    } on ShopError catch (e) {
      if (generation == _generation && e.status == 401) {
        await _credentials(() async {
          if (generation != _generation) return;
          await store.delete('refresh_token');
          accessToken = null;
          customer = null;
          notifyListeners();
        });
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await beforeLogout?.call();
    } catch (_) {
      // Push cleanup is best effort; local sign-out must always proceed.
    }
    final refreshing = _refreshing;
    ++_generation;
    accessToken = null;
    customer = null;
    notifyListeners();
    bool unconfirmed = false;
    if (refreshing != null) {
      try {
        await refreshing;
      } on ShopError catch (e) {
        unconfirmed = e.status != 401;
      }
    }
    String? refresh;
    await _credentials(() async {
      refresh = await store.read('refresh_token');
      await store.delete('refresh_token');
    });
    if (refresh != null) {
      try {
        await _raw(
          'POST',
          'mobile/customer/auth/logout',
          body: {'refreshToken': refresh},
        );
      } on ShopError catch (e) {
        if (e.status != 401) unconfirmed = true;
      }
    }
    if (unconfirmed) throw ShopError.ui('本機已登出，伺服器撤銷尚未確認');
  }

  String imageUrl(Json product) {
    final image = product['image'];
    if (image == null) return '';
    return galleryImageUrl(
      product['id'] as String,
      object(image)['id'] as String,
    );
  }

  String galleryImageUrl(String productId, String imageId) {
    // Rebuild a known public route, never attach bearer tokens or trust arbitrary image URLs.
    return '${dio.options.baseUrl}catalog/products/${Uri.encodeComponent(productId)}/image/${Uri.encodeComponent(imageId)}';
  }

  String modelUrl(String productId, PublicModel model) {
    // PublicModel.url currently contains /api/catalog/...; future mobile or
    // absolute URLs are handled identically. Trust only the configured base and
    // projection IDs, never a response origin, prefix, query or credentials.
    return '${dio.options.baseUrl}mobile/catalog/products/${Uri.encodeComponent(productId)}/model/${Uri.encodeComponent(model.id)}';
  }
}

class PendingWrite {
  final String owner, method, path;
  final Json body;
  final bool replayable;
  PendingWrite({
    required this.owner,
    required this.method,
    required this.path,
    required this.body,
    required this.replayable,
  });
  Json toJson() => {
    'owner': owner,
    'method': method,
    'path': path,
    'body': body,
    'replayable': replayable,
  };
  factory PendingWrite.fromJson(Json j) => PendingWrite(
    owner: j['owner'],
    method: j['method'],
    path: j['path'],
    body: object(j['body']),
    replayable: j['replayable'],
  );
}

class Writes extends ChangeNotifier {
  final ShopApi api;
  PendingWrite? pending;
  bool busy = false;
  int revision = 0;
  Writes(this.api);
  String get _key => 'pending_${api.customer!['id']}';
  Future<void> restore() async {
    pending = null;
    if (api.signedIn) {
      final value = await api.store.read(_key);
      if (value != null) {
        final p = PendingWrite.fromJson(object(jsonDecode(value)));
        if (p.owner == api.customer!['id']) pending = p;
      }
    }
    notifyListeners();
  }

  Future<dynamic> run(
    String method,
    String path,
    Json body, {
    bool replayable = false,
  }) async {
    if (busy || pending != null) throw ShopError.ui('請先核對上一筆操作');
    if (!api.signedIn) throw ShopError.ui('請先登入');
    pending = PendingWrite(
      owner: api.customer!['id'],
      method: method,
      path: path,
      body: Map.of(body),
      replayable: replayable,
    );
    return _send(replay: false);
  }

  Future<dynamic> retry() async {
    if (busy || pending == null || !pending!.replayable) {
      throw ShopError.ui('此操作請先重讀核對');
    }
    dynamic result;
    final refreshOnConflict =
        pending!.path == 'notifications/read-all' ||
        pending!.path.startsWith('shipments/') ||
        pending!.path.startsWith('promotions/') ||
        pending!.path.startsWith('reviews/') ||
        pending!.path.startsWith('support-tickets/');
    try {
      result = await _send(replay: true);
    } on ShopError catch (e) {
      // Refresh rejected replays, including a ticket closed while reply was pending.
      if (refreshOnConflict && e.status == 409 && pending == null) {
        revision++;
        notifyListeners();
      }
      rethrow;
    }
    revision++;
    notifyListeners();
    return result;
  }

  Future<dynamic> _send({required bool replay}) async {
    final p = pending!;
    if (p.owner != api.customer?['id']) throw ShopError.ui('請使用原帳號核對');
    busy = true;
    notifyListeners();
    final key = _key;
    try {
      await api.store.write(key, jsonEncode(p.toJson()));
      final result = await api.request(p.method, p.path, body: p.body);
      if (p.method == 'POST' &&
          p.path == 'push-devices' &&
          p.body['kind'] == 'FCM') {
        final id = object(result)['id'];
        if (id is String && id.isNotEmpty) {
          // Also retain the device ID when an unknown registration is replayed
          // from PendingBanner after a restart, for this original customer only.
          await api.store.write('push_device_${p.owner}', id);
        }
      }
      // Acknowledged writes never remain retryable because a later GET fails.
      await api.store.delete(key);
      pending = null;
      return result;
    } on ShopError catch (e) {
      // A maintenance refusal proves only that THIS attempt was not processed. A replayed write whose original
      // response was lost may already be committed, so it stays pending (same UUID/body) until confirmed.
      final keepUnresolved = replay && e.errorCode == maintenanceErrorCode;
      if (!e.uncertain && !keepUnresolved) {
        await api.store.delete(key);
        pending = null;
      }
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> confirmAfterRead() async {
    if (busy) return;
    await api.store.delete(_key);
    pending = null;
    revision++;
    notifyListeners();
  }
}
