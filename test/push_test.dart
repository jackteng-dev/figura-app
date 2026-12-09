import 'dart:async';

import 'package:dio/dio.dart';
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
  for (var i = 0; i < 60; i++) {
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
    // Minimal server model: each registration is a new row; DELETE disables it.
    final active = <String>{};
    var next = 0;
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      if (r.method == 'POST' && r.path.endsWith('push-devices')) {
        final id = 'device-${++next}';
        active.add(id);
        return response(200, {'id': id});
      }
      if (r.method == 'GET' && r.path.endsWith('push-devices')) {
        return response(200, [
          for (final id in active) {'id': id, 'enabled': true},
        ]);
      }
      if (r.method == 'DELETE') active.remove(r.path.split('/').last);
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
    // Rotation retires the old row first, so it never consumes the device limit.
    expect(active, {'device-2'});
    expect(await store.read('push_device_owner'), 'device-2');
    expect(await store.read('push_token_pending_owner'), null);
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
            r.path == 'mobile/customer/push-devices/device-2',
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
  test('rotation never re-enables a removed device and survives a pending write', () async {
    final transport = FakePush();
    var enabled = false;
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      if (r.method == 'GET' && r.path.endsWith('push-devices')) {
        return response(200, [
          {'id': 'device-1', 'enabled': enabled},
        ]);
      }
      if (r.method == 'POST') return response(200, {'id': 'device-2'});
      return response(200, null);
    });
    final store = MemoryStore();
    await store.write('push_device_owner', 'device-1');
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final writes = Writes(api);
    final push = PushService(
      api,
      writes,
      native: true,
      settings: configured,
      transport: transport,
    );
    await push.check();
    // Removed elsewhere (e.g. on the Web): the refresh must not register again.
    transport.tokens.add('rotated-after-removal');
    await settle();
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    expect(await store.read('push_device_owner'), null);
    // Still enabled, but another write is pending: keep the newest token, sync after it resolves.
    enabled = true;
    await store.write('push_device_owner', 'device-1');
    writes.pending = PendingWrite(
      owner: 'owner',
      method: 'POST',
      path: 'cart/items',
      body: const <String, dynamic>{},
      replayable: true,
    );
    transport.tokens.add('rotated-while-pending');
    await settle();
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    expect(
      await store.read('push_token_pending_owner'),
      'rotated-while-pending',
    );
    // Resolving the other write (no manual check) must trigger the sync by itself.
    await writes.retry();
    await settle();
    final post = adapter.requests.lastWhere(
      (r) => r.method == 'POST' && r.path.endsWith('push-devices'),
    );
    expect((post.data as Map)['token'], 'rotated-while-pending');
    expect(await store.read('push_device_owner'), 'device-2');
    expect(await store.read('push_token_pending_owner'), null);
    push.dispose();
    await transport.dispose();
  });
  test(
    'a lost DELETE response during rotation is not mistaken for user removal',
    () async {
      final transport = FakePush();
      final adapter = Adapter((r) async {
        if (r.path.endsWith('push/config')) {
          return response(200, {'enabled': false, 'fcmEnabled': true});
        }
        if (r.method == 'GET' && r.path.endsWith('push-devices')) {
          // The server already retired device-1 (its DELETE response never arrived).
          return response(200, [
            {'id': 'device-1', 'enabled': false},
          ]);
        }
        if (r.method == 'POST') return response(200, {'id': 'device-2'});
        return response(200, null);
      });
      final store = MemoryStore();
      await store.write('push_device_owner', 'device-1');
      await store.write('push_retiring_owner', 'device-1');
      await store.write('push_token_pending_owner', 'rotated-token');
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
      await settle();
      final post = adapter.requests.lastWhere((r) => r.method == 'POST');
      expect((post.data as Map)['token'], 'rotated-token');
      expect(await store.read('push_device_owner'), 'device-2');
      expect(await store.read('push_retiring_owner'), null);
      expect(await store.read('push_token_pending_owner'), null);
      push.dispose();
      await transport.dispose();
    },
  );
  test('a rejected registration does not loop and a refresh during an unknown first registration is kept', () async {
    final transport = FakePush();
    var posts = 0;
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      if (r.method == 'GET' && r.path.endsWith('push-devices')) {
        return response(200, [
          {'id': 'device-1', 'enabled': true},
        ]);
      }
      if (r.method == 'POST') {
        posts++;
        return response(409, {'code': 1, 'message': 'rejected'});
      }
      return response(200, null);
    });
    final store = MemoryStore();
    await store.write('push_device_owner', 'device-1');
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final writes = Writes(api);
    final push = PushService(
      api,
      writes,
      native: true,
      settings: configured,
      transport: transport,
    );
    await push.check();
    transport.tokens.add('rejected-token');
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    expect(posts, 1, reason: 'no automatic retry loop after a rejection');
    expect(await store.read('push_token_pending_owner'), 'rejected-token');
    push.dispose();
    await transport.dispose();

    // First registration result unknown (only Writes.pending knows it): a refresh must still be recorded.
    final store2 = MemoryStore();
    final api2 = apiFor(adapter, store2)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final writes2 = Writes(api2)
      ..pending = PendingWrite(
        owner: 'owner',
        method: 'POST',
        path: 'push-devices',
        body: const <String, dynamic>{},
        replayable: true,
      );
    final transport2 = FakePush();
    final push2 = PushService(
      api2,
      writes2,
      native: true,
      settings: configured,
      transport: transport2,
    );
    await push2.check();
    transport2.tokens.add('newer-token');
    await settle();
    expect(await store2.read('push_token_pending_owner'), 'newer-token');
    push2.dispose();
    await transport2.dispose();
  });
  Future<(PushService, MemoryStore, Adapter, FakePush, Writes)> rotationRig(
    Future<ResponseBody> Function(RequestOptions) respond,
  ) async {
    final transport = FakePush();
    final adapter = Adapter((r) async {
      if (r.path.endsWith('push/config')) {
        return response(200, {'enabled': false, 'fcmEnabled': true});
      }
      return respond(r);
    });
    final store = MemoryStore();
    await store.write('push_device_owner', 'device-1');
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final writes = Writes(api);
    final push = PushService(
      api,
      writes,
      native: true,
      settings: configured,
      transport: transport,
    );
    await push.check();
    return (push, store, adapter, transport, writes);
  }

  test('removing this phone while a rotation awaits its device list stops the rotation', () async {
    final list = Completer<ResponseBody>();
    final (push, store, adapter, transport, _) = await rotationRig((r) {
      if (r.method == 'GET') return list.future;
      if (r.method == 'POST') {
        return Future.value(response(200, {'id': 'device-2'}));
      }
      return Future.value(response(200, null));
    });
    transport.tokens.add('rotated-token');
    await settle();
    // The user removes device-1 (its DELETE already succeeded) before the stale list arrives.
    await push.forgetLocal('device-1');
    list.complete(
      response(200, [
        {'id': 'device-1', 'enabled': true},
      ]),
    );
    await settle();
    expect(adapter.requests.where((r) => r.method != 'GET'), isEmpty);
    expect(await store.read('push_device_owner'), null);
    expect(await store.read('push_token_pending_owner'), null);
    push.dispose();
    await transport.dispose();
  });

  test('push becoming unavailable mid-rotation keeps the recorded token for the next check', () async {
    final retire = Completer<ResponseBody>();
    final (push, store, adapter, transport, _) = await rotationRig((r) {
      if (r.method == 'GET') {
        return Future.value(
          response(200, [
            {'id': 'device-1', 'enabled': true},
          ]),
        );
      }
      if (r.method == 'DELETE') return retire.future;
      return Future.value(response(200, {'id': 'device-2'}));
    });
    transport.tokens.add('rotated-token');
    await settle();
    push.available = false; // e.g. a concurrent check() failed
    retire.complete(response(200, null));
    await settle();
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    expect(await store.read('push_token_pending_owner'), 'rotated-token');
    await push.check();
    await settle();
    expect(await store.read('push_device_owner'), 'device-2');
    expect(await store.read('push_token_pending_owner'), null);
    push.dispose();
    await transport.dispose();
  });

  test('an unknown retirement result still auto-syncs when another write is released', () async {
    var failRetire = true;
    final (push, store, adapter, transport, writes) = await rotationRig((
      r,
    ) async {
      if (r.method == 'GET') {
        return response(200, [
          {'id': 'device-1', 'enabled': true},
        ]);
      }
      if (r.method == 'DELETE' && failRetire) {
        throw DioException(
          requestOptions: r,
          type: DioExceptionType.connectionError,
        );
      }
      if (r.method == 'POST' && r.path.endsWith('push-devices')) {
        return response(200, {'id': 'device-2'});
      }
      return response(200, {'ok': true});
    });
    transport.tokens.add('rotated-token');
    await settle();
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    failRetire = false;
    writes.pending = PendingWrite(
      owner: 'owner',
      method: 'POST',
      path: 'cart/items',
      body: const <String, dynamic>{},
      replayable: true,
    );
    await writes.retry();
    await settle();
    expect(await store.read('push_device_owner'), 'device-2');
    expect(await store.read('push_token_pending_owner'), null);
    push.dispose();
    await transport.dispose();
  });

  test('removing the old device after a failed rotation still stops re-registration', () async {
    final (push, store, adapter, transport, _) = await rotationRig((r) async {
      if (r.method == 'GET') {
        return response(200, [
          {'id': 'device-1', 'enabled': true},
        ]);
      }
      if (r.method == 'POST') {
        return response(409, {'code': 1, 'message': 'rejected'});
      }
      return response(200, null);
    });
    transport.tokens.add('rotated-token');
    await settle();
    expect(await store.read('push_device_owner'), null);
    expect(await store.read('push_retiring_owner'), 'device-1');
    // The user's removal of device-1 finishes after the rotation gave up.
    await push.forgetLocal('device-1');
    expect(await store.read('push_token_pending_owner'), null);
    expect(await store.read('push_retiring_owner'), null);
    push.dispose();
    await transport.dispose();
  });
}
