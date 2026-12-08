import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/push.dart';
import 'package:figura/core/storage.dart';

import 'api_test.dart' show Adapter, apiFor, response;
import 'support_test.dart' show uuid;

const configured = PushSettings(
  apiKey: 'example-key',
  appId: 'example-app',
  senderId: 'example-sender',
  projectId: 'example-project',
);

class FakePush implements PushTransport {
  final tokens = StreamController<String>.broadcast(sync: true);
  final foregroundMessages = StreamController<PushMessage>.broadcast(
    sync: true,
  );
  final openedMessages = StreamController<PushMessage>.broadcast(sync: true);
  int initialized = 0, permissions = 0, deleted = 0, tokenReads = 0;
  bool granted = true, failDelete = false;
  PushMessage? initial;
  @override
  Future<void> initialize(PushSettings settings) async {
    initialized++;
  }

  @override
  Future<bool> requestPermission() async {
    permissions++;
    return granted;
  }

  @override
  Future<String?> getToken() async {
    tokenReads++;
    return 'example-token';
  }

  @override
  Future<void> deleteToken() async {
    deleted++;
    if (failDelete) throw StateError('unavailable');
  }

  @override
  Stream<String> get tokenRefresh => tokens.stream;
  @override
  Stream<PushMessage> get foreground => foregroundMessages.stream;
  @override
  Stream<PushMessage> get opened => openedMessages.stream;
  @override
  Future<PushMessage?> initialMessage() async => initial;
  Future<void> dispose() async {
    await tokens.close();
    await foregroundMessages.close();
    await openedMessages.close();
  }
}

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });
  test('only safe relative shop URLs map to known routes', () {
    expect(pushRoute('/shop/orders?focus=stock-1'), '/orders/stock/stock-1');
    expect(
      pushRoute('/shop/preorder-orders?focus=pre-1'),
      '/orders/preorder/pre-1',
    );
    expect(pushRoute('/shop/products/p1'), '/products/p1');
    expect(pushRoute('/shop/account/security'), '/account/security');
    expect(pushRoute('/shop/unknown'), '/account/notifications');
    expect(
      pushRoute('/shop/orders?focus=one&focus=two'),
      '/account/notifications',
    );
    for (final value in [
      null,
      42,
      'https://evil.test/shop/orders?focus=o1',
      '//evil.test/shop/orders',
      '/orders/o1',
      '/shop/orders#fragment',
      r'/shop/\evil',
      '/shop/products/a%2Fb',
      '/shop/products/%2e%2e',
    ]) {
      expect(pushRoute(value), null);
    }
  });
  test('every Firebase value is required and Web/iOS are disabled even with full settings', () {
    expect(
      configured.supported(web: false, platform: TargetPlatform.android),
      true,
    );
    expect(
      configured.supported(web: true, platform: TargetPlatform.android),
      false,
    );
    expect(
      configured.supported(web: false, platform: TargetPlatform.iOS),
      false,
    );
    for (final settings in [
      const PushSettings(apiKey: '', appId: 'a', senderId: 's', projectId: 'p'),
      const PushSettings(apiKey: 'k', appId: '', senderId: 's', projectId: 'p'),
      const PushSettings(apiKey: 'k', appId: 'a', senderId: '', projectId: 'p'),
      const PushSettings(apiKey: 'k', appId: 'a', senderId: 's', projectId: ''),
    ]) {
      expect(
        settings.supported(web: false, platform: TargetPlatform.android),
        false,
      );
    }
  });
  test('missing Firebase or unavailable server never initializes or requests permission', () async {
    // null: Firebase not configured; false: config read fails; true: server has
    // Web Push only (`enabled`) but no FCM flag, which must not offer Android push.
    for (final enabled in [null, false, true]) {
      final transport = FakePush();
      final adapter = Adapter(
        (_) async => response(enabled == false ? 404 : 200, {
          'enabled': enabled == true,
        }),
      );
      final api = apiFor(adapter, MemoryStore())
        ..accessToken = 'test-access'
        ..customer = {'id': 'owner'};
      final push = PushService(
        api,
        Writes(api),
        native: true,
        transport: transport,
        settings: enabled == null
            ? const PushSettings(
                apiKey: '',
                appId: '',
                senderId: '',
                projectId: '',
              )
            : configured,
      );
      await push.enable();
      expect(push.available, false);
      expect(transport.initialized, 0);
      expect(transport.permissions, 0);
      if (enabled == null) expect(adapter.requests, isEmpty);
      push.dispose();
      await transport.dispose();
    }
  });
  test('permission denial is normal and does not register a token', () async {
    final transport = FakePush()..granted = false;
    final adapter = Adapter(
      (_) async => response(200, {'enabled': false, 'fcmEnabled': true}),
    );
    final api = apiFor(adapter, MemoryStore())
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final push = PushService(
      api,
      Writes(api),
      native: true,
      settings: configured,
      transport: transport,
    );
    await push.enable();
    expect(push.notice, contains('權限'));
    expect(transport.tokenReads, 0);
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    push.dispose();
    await transport.dispose();
  });
  test('registration, refresh, foreground, cold/open notification and logout share safe lifecycle', () async {
    final transport = FakePush()
      ..initial = const PushMessage(url: '/shop/products/p1');
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      if (r.method == 'POST' && r.path.endsWith('push-devices')) {
        return response(200, {'id': 'device-1'});
      }
      return response(200, null);
    });
    final store = MemoryStore();
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final push = PushService(
      api,
      Writes(api),
      native: true,
      settings: configured,
      transport: transport,
    );
    final routes = <String>[], messages = <PushMessage>[];
    final routeSub = push.routes.stream.listen(routes.add),
        messageSub = push.messages.stream.listen(messages.add);
    await push.enable();
    await settle();
    final registration = adapter.requests.firstWhere(
      (r) => r.path.endsWith('push-devices'),
    );
    final body = registration.data as Map;
    expect(body['requestId'], uuid);
    expect(body['kind'], 'FCM');
    expect(body['label'], 'Android App');
    expect(body['token'], 'example-token');
    expect(await store.read('push_device_owner'), 'device-1');
    transport.tokens.add('rotated-example');
    await settle();
    final posts = adapter.requests.where((r) => r.method == 'POST').toList();
    expect(posts.length, 2);
    expect((posts.last.data as Map)['token'], 'rotated-example');
    expect((posts.last.data as Map)['requestId'], isNot(body['requestId']));
    transport.foregroundMessages.add(
      const PushMessage(title: 'Title', body: 'Body'),
    );
    transport.openedMessages.add(
      const PushMessage(url: '/shop/preorder-orders?focus=pre-1'),
    );
    transport.openedMessages.add(const PushMessage(url: 'https://evil.test'));
    await settle();
    expect(messages.single.title, 'Title');
    expect(routes, ['/products/p1', '/orders/preorder/pre-1']);
    await api.logout();
    expect(
      adapter.requests.any(
        (r) =>
            r.method == 'DELETE' &&
            r.path == 'mobile/customer/push-devices/device-1',
      ),
      true,
    );
    expect(transport.deleted, 1);
    expect(api.signedIn, false);
    expect(await store.read('push_device_owner'), null);
    transport.tokens.add('late-example');
    await settle();
    expect(adapter.requests.where((r) => r.method == 'POST').length, 2);
    await routeSub.cancel();
    await messageSub.cancel();
    push.dispose();
    await transport.dispose();
  });
  test('unknown registration retains original UUID/body and replay saves device ID for logout', () async {
    final transport = FakePush();
    var attempts = 0;
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      if (r.method == 'POST') {
        return attempts++ == 0
            ? response(503, null)
            : response(200, {'id': 'device-replayed'});
      }
      return response(200, null);
    });
    final store = MemoryStore();
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final writes = Writes(api);
    final service = PushService(
      api,
      writes,
      native: true,
      settings: configured,
      transport: transport,
    );
    await service.enable();
    expect(writes.pending?.path, 'push-devices');
    final original = Map.of(writes.pending!.body);
    transport.tokens.add('new-example');
    await settle();
    expect(attempts, 1);
    await writes.retry();
    expect(await store.read('push_device_owner'), 'device-replayed');
    expect(adapter.requests.last.data, original);
    await api.logout();
    expect(transport.deleted, 1);
    service.dispose();
    await transport.dispose();
  });
  test(
    'failed server removal and Firebase deletion never prevent sign out',
    () async {
      final transport = FakePush()..failDelete = true;
      final adapter = Adapter(
        (r) async => r.method == 'DELETE'
            ? response(503, null)
            : response(200, {'enabled': false, 'fcmEnabled': true}),
      );
      final store = MemoryStore();
      await store.write('push_device_owner', 'device-1');
      final api = apiFor(adapter, store)
        ..accessToken = 'test-access'
        ..customer = {'id': 'owner'};
      final push = PushService(
        api,
        Writes(api),
        native: true,
        settings: configured,
        transport: transport,
      );
      await push.check();
      await api.logout();
      expect(api.signedIn, false);
      expect(transport.deleted, 1);
      expect(await store.read('push_device_owner'), null);
      push.dispose();
      await transport.dispose();
    },
  );
}
