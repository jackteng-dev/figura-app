import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/connected_accounts.dart';
import 'package:figura/features/engagement.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, response;
import 'engagement_test.dart' show preferences, page, notice;
import 'support_test.dart' show mount, tap, uuid;

const inboxPath = '/account/notifications';
const preferencesPath = '/account/notification-preferences';
const devicesPath = '/account/push-devices';
const identitiesPath = '/account/identities';
const cutoff = '2026-12-01T09:30:00.123456';

Json device({bool enabled = true}) => {
  'id': 'device/1',
  'kind': 'FCM',
  'label': '測試裝置',
  'endpoint': 'secret-token-123456',
  'enabled': enabled,
};
Json identity() => {'provider': 'google', 'linked_at': cutoff};
List<RequestOptions> mutations(Adapter a) =>
    a.requests.where((r) => r.method != 'GET').toList();

Adapter fixture(Future<ResponseBody?> Function(RequestOptions) handle) =>
    Adapter((r) async {
      if (r.path.endsWith('/me')) return response(200, {});
      if (r.path.endsWith('/notifications/unread-count')) {
        return response(200, {'unread': 3});
      }
      final result = await handle(r);
      if (result != null) return result;
      throw StateError('Unexpected ${r.method} ${r.path}');
    });

Future<void> openUnlink(WidgetTester tester) async {
  await tap(tester, '解除綁定');
  expect(find.text('解除 Google 綁定？'), findsOneWidget);
}

Future<void> password(WidgetTester tester) => tester.enterText(
  find.widgetWithText(TextFormField, '目前密碼'),
  'test-only-password',
);

void main() {
  test(
    'category defaults match legacy settings, promotion opt-in, inbox locked',
    () {
      final settings = notificationPreferences(preferences());
      expect(settings, hasLength(15));
      expect(
        settings
            .where((p) => p['category'] == 'PROMOTION')
            .every((p) => p['enabled'] == false),
        true,
      );
      expect(
        settings
            .where((p) => p['channel'] == 'EMAIL')
            .every((p) => p['enabled'] == false),
        true,
      );
      final explicit = notificationPreferences({
        ...preferences(),
        'channels': [
          {'category': 'PROMOTION', 'channel': 'PUSH', 'enabled': true},
          {'category': 'ORDER', 'channel': 'INBOX', 'enabled': false},
        ],
      });
      expect(explicit.first['enabled'], true);
      expect(
        explicit.firstWhere(
          (p) => p['category'] == 'PROMOTION' && p['channel'] == 'PUSH',
        )['enabled'],
        true,
      );
      expect(
        notificationPreferencesSummary({...preferences(), 'version': 7}),
        contains('版本：7'),
      );
    },
  );

  test(
    'cutoff picks newest loaded timestamp and preserves exact microseconds',
    () {
      expect(newestNotificationTime([]), null);
      expect(
        newestNotificationTime([
          {'createdAt': 'invalid'},
        ]),
        null,
      );
      expect(
        newestNotificationTime([
          {'createdAt': '2026-11-30T23:59:59.999999'},
          {'createdAt': cutoff},
          {'createdAt': '2026-12-01T09:30:00.123455'},
        ]),
        cutoff,
      );
    },
  );

  test(
    'push display and pending summaries never expose credential prefixes',
    () {
      expect(maskedPushSuffix(device()['endpoint']), '******123456');
      expect(maskedPushSuffix('******abc123'), '******abc123');
      expect(maskedPushSuffix(null), '未提供');
      expect(pushDevicesSummary([device()]), isNot(contains('secret-token')));
      expect(identitiesSummary([identity()]), contains('Google'));
    },
  );

  testWidgets(
    'empty inbox disables read-all and never sends a guessed cutoff',
    (tester) async {
      final a = fixture((r) async => response(200, page([], total: 0)));
      await mount(tester, a, inboxPath);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '全部標為已讀'))
            .onPressed,
        null,
      );
      expect(mutations(a), isEmpty);
    },
  );

  testWidgets(
    'read-all retains original UUID and loaded cutoff across restart, then retries explicitly',
    (tester) async {
      var fail = true;
      final store = MemoryStore();
      final a = fixture((r) async {
        if (r.method == 'POST') {
          return response(fail ? 503 : 200, {'updated': 1, 'unread': 1});
        }
        return response(
          200,
          page([
            {...notice(1), 'createdAt': cutoff},
          ]),
        );
      });
      final first = await mount(tester, a, inboxPath, store: store);
      await tap(tester, '全部標為已讀');
      final original = object(mutations(a).single.data);
      expect(original, {'requestId': uuid, 'before': cutoff});
      expect(
        mutations(a).single.path,
        'mobile/customer/notifications/read-all',
      );
      expect(
        mutations(a).single.headers['Authorization'],
        'Bearer test-access',
      );
      expect(first.writes.pending!.replayable, true);
      expect(store.values['pending_owner'], contains(cutoff));
      await tester.pumpWidget(const SizedBox());
      final second = await mount(tester, a, inboxPath, store: store);
      expect(mutations(a), hasLength(1));
      expect(second.writes.pending!.body, original);
      fail = false;
      await tap(tester, '以原編號核對／重試');
      expect(mutations(a).last.data, original);
      expect(second.writes.pending, null);
      expect(store.values.containsKey('pending_owner'), false);
    },
  );

  testWidgets(
    'read-all ACK followed by GET failure only offers reading again',
    (tester) async {
      var posted = false;
      final a = fixture((r) async {
        if (r.method == 'POST') {
          posted = true;
          return response(200, {'updated': 1, 'unread': 0});
        }
        return posted
            ? response(503, null)
            : response(
                200,
                page([
                  {...notice(1), 'createdAt': cutoff},
                ]),
              );
      });
      final session = await mount(tester, a, inboxPath);
      await tap(tester, '全部標為已讀');
      expect(session.writes.pending, null);
      await tap(tester, '重新讀取');
      expect(mutations(a), hasLength(1));
    },
  );

  testWidgets('pending read-all conflict clears pending and refreshes inbox', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.write(
      'pending_owner',
      jsonEncode({
        'owner': 'owner',
        'method': 'POST',
        'path': 'notifications/read-all',
        'body': {'requestId': 'original-id', 'before': cutoff},
        'replayable': true,
      }),
    );
    final a = fixture(
      (r) async => r.method == 'POST'
          ? response(409, null)
          : response(200, page([notice(1)])),
    );
    final session = await mount(tester, a, inboxPath, store: store);
    await tap(tester, '以原編號核對／重試');
    expect(session.writes.pending, null);
    expect(
      a.requests.where((r) => r.path.contains('/notifications?')),
      hasLength(2),
    );
  });

  testWidgets(
    'preference inbox locks, promotion defaults off and version body has only channels',
    (tester) async {
      final a = fixture((r) async => response(200, preferences(version: 4)));
      await mount(tester, a, preferencesPath);
      for (final category in ['ORDER', 'PREORDER']) {
        await tester.scrollUntilVisible(
          find.byKey(ValueKey('$category/INBOX')),
          150,
        );
        final tile = tester.widget<SwitchListTile>(
          find.byKey(ValueKey('$category/INBOX')),
        );
        expect(tile.value, true);
        expect(tile.onChanged, null);
      }
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('PROMOTION/INBOX')),
        150,
      );
      final tile = tester.widget<SwitchListTile>(
        find.byKey(const ValueKey('PROMOTION/INBOX')),
      );
      expect(tile.value, false);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('優惠活動／站內通知'));
      await tester.pumpAndSettle();
      final body = object(mutations(a).single.data);
      expect(body.keys.toSet(), {'expectedVersion', 'channels'});
      expect(body['expectedVersion'], 4);
      expect(
        objects(body['channels'])
            .where((p) => lockedInbox(p['category'], p['channel']))
            .every((p) => p['enabled'] == true),
        true,
      );
    },
  );

  testWidgets(
    'unknown preference only reads full channel summary before unlocking',
    (tester) async {
      final a = fixture(
        (r) async =>
            response(r.method == 'PUT' ? 503 : 200, preferences(version: 9)),
      );
      final session = await mount(tester, a, preferencesPath);
      await tap(tester, '訂單通知／Email');
      expect(session.writes.pending!.replayable, false);
      await tap(tester, '重讀目前資料並核對');
      expect(find.textContaining('優惠活動／推播：關'), findsOneWidget);
      await tap(tester, '已核對，解除鎖定');
      expect(session.writes.pending, null);
      expect(mutations(a), hasLength(1));
    },
  );

  testWidgets(
    'push devices mask suffix, do not register and remove via DELETE',
    (tester) async {
      var enabled = true;
      final a = fixture((r) async {
        if (r.method == 'DELETE') enabled = false;
        return response(
          200,
          r.method == 'GET' ? [device(enabled: enabled)] : null,
        );
      });
      await mount(tester, a, devicesPath);
      expect(find.text('此裝置未設定 Android 推播，或目前平台不支援。'), findsOneWidget);
      expect(find.text('FCM · ******123456'), findsOneWidget);
      expect(find.textContaining('secret-token'), findsNothing);
      await tap(tester, '移除裝置');
      expect(mutations(a).single.method, 'DELETE');
      expect(
        mutations(a).single.path,
        'mobile/customer/push-devices/device%2F1',
      );
      expect(find.text('已停用'), findsOneWidget);
    },
  );

  testWidgets(
    'unknown push removal reconciles masked list without another delete',
    (tester) async {
      final store = MemoryStore();
      final a = fixture((r) async => response(200, [device(enabled: false)]));
      // A pre-existing uncertain removal is restored just as after an app restart.
      await store.write(
        'pending_owner',
        jsonEncode({
          'owner': 'owner',
          'method': 'DELETE',
          'path': 'push-devices/d1',
          'body': {},
          'replayable': false,
        }),
      );
      final session = await mount(tester, a, devicesPath, store: store);
      await tap(tester, '重讀目前資料並核對');
      expect(find.textContaining('******123456'), findsWidgets);
      expect(find.textContaining('secret-token'), findsNothing);
      await tap(tester, '已核對，解除鎖定');
      expect(session.writes.pending, null);
      expect(mutations(a), isEmpty);
    },
  );

  testWidgets(
    'linked account cancel and required password prevent writes; successful reauth precedes delete',
    (tester) async {
      var linked = true;
      final store = MemoryStore();
      final a = fixture((r) async {
        if (r.method == 'DELETE') linked = false;
        return response(
          200,
          r.method == 'GET' ? [if (linked) identity()] : null,
        );
      });
      await mount(tester, a, identitiesPath, store: store);
      await openUnlink(tester);
      await tap(tester, '取消');
      expect(mutations(a), isEmpty);
      await openUnlink(tester);
      await tap(tester, '確認解除綁定');
      expect(find.text('請填寫目前密碼'), findsOneWidget);
      expect(mutations(a), isEmpty);
      await password(tester);
      await tap(tester, '確認解除綁定');
      expect(mutations(a).map((r) => '${r.method} ${r.path}'), [
        'POST mobile/customer/auth/reauth',
        'DELETE mobile/customer/identities/google',
      ]);
      expect(mutations(a).first.data, {'password': 'test-only-password'});
      expect(mutations(a).last.data, {});
      expect(store.values.toString(), isNot(contains('test-only-password')));
      expect(find.text('目前沒有綁定第三方帳號'), findsOneWidget);
    },
  );

  testWidgets(
    'reauth failure clears password, does not delete or persist credentials',
    (tester) async {
      final store = MemoryStore();
      final a = fixture(
        (r) async => response(
          r.method == 'POST' ? 403 : 200,
          r.method == 'GET' ? [identity()] : null,
        ),
      );
      final session = await mount(tester, a, identitiesPath, store: store);
      await openUnlink(tester);
      await password(tester);
      await tap(tester, '確認解除綁定');
      expect(mutations(a), hasLength(1));
      expect(session.writes.pending, null);
      expect(store.values.toString(), isNot(contains('test-only-password')));
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.text('解除 Google 綁定？'), findsOneWidget);
    },
  );

  testWidgets(
    'wrong reauth password (400) is sent once and explained without refresh',
    (tester) async {
      final a = fixture(
        (r) async => response(
          r.method == 'POST' ? 400 : 200,
          r.method == 'GET' ? [identity()] : null,
        ),
      );
      final session = await mount(tester, a, identitiesPath);
      await openUnlink(tester);
      await password(tester);
      await tap(tester, '確認解除綁定');
      expect(mutations(a), hasLength(1));
      expect(find.text('密碼不正確'), findsOneWidget);
      expect(session.writes.pending, null);
    },
  );

  testWidgets(
    'unlink 409 explains that at least one login method must remain',
    (tester) async {
      final a = fixture(
        (r) async => response(
          r.method == 'DELETE' ? 409 : 200,
          r.method == 'GET' ? [identity()] : null,
        ),
      );
      final session = await mount(tester, a, identitiesPath);
      await openUnlink(tester);
      await password(tester);
      await tap(tester, '確認解除綁定');
      expect(find.text('至少保留一種登入方式'), findsOneWidget);
      expect(session.writes.pending, null);
      expect(
        a.requests.where(
          (r) => r.method == 'GET' && r.path.endsWith('/identities'),
        ),
        hasLength(2),
      );
    },
  );

  testWidgets(
    'unknown unlink keeps only safe DELETE body, restored banner only re-reads identities',
    (tester) async {
      final store = MemoryStore();
      final a = fixture(
        (r) async => response(
          r.method == 'DELETE' ? 503 : 200,
          r.method == 'GET' ? [identity()] : null,
        ),
      );
      final first = await mount(tester, a, identitiesPath, store: store);
      await openUnlink(tester);
      await password(tester);
      await tap(tester, '確認解除綁定');
      expect(first.writes.pending!.body, {});
      expect(
        store.values['pending_owner'],
        isNot(contains('test-only-password')),
      );
      await tester.pumpWidget(const SizedBox());
      final second = await mount(tester, a, identitiesPath, store: store);
      await tap(tester, '重讀目前資料並核對');
      expect(find.textContaining('Google · 綁定於'), findsOneWidget);
      await tap(tester, '已核對，解除鎖定');
      expect(second.writes.pending, null);
      expect(mutations(a), hasLength(2));
    },
  );

  testWidgets('unlink ACK then GET failure does not restore the write', (
    tester,
  ) async {
    var removed = false;
    final a = fixture((r) async {
      if (r.method == 'DELETE') {
        removed = true;
        return response(200, null);
      }
      if (r.method == 'POST') return response(200, null);
      return removed ? response(503, null) : response(200, [identity()]);
    });
    final session = await mount(tester, a, identitiesPath);
    await openUnlink(tester);
    await password(tester);
    await tap(tester, '確認解除綁定');
    expect(session.writes.pending, null);
    await tap(tester, '重新讀取');
    expect(mutations(a), hasLength(2));
  });

  testWidgets(
    'session owner change during reauth never unlinks the next customer',
    (tester) async {
      final gate = Completer<ResponseBody>();
      final a = fixture(
        (r) async =>
            r.method == 'POST' ? gate.future : response(200, [identity()]),
      );
      final session = await mount(tester, a, identitiesPath);
      await openUnlink(tester);
      await password(tester);
      await tester.tap(find.text('確認解除綁定'));
      await tester.pump();
      session.api.customer = {'id': 'other-owner'};
      gate.complete(response(200, null));
      await tester.pumpAndSettle();
      expect(mutations(a), hasLength(1));
      expect(find.text('請使用原帳號操作'), findsOneWidget);
    },
  );

  testWidgets(
    'account entries use unread-count badge and link to device and identity pages',
    (tester) async {
      final a = fixture((r) async {
        if (r.path.endsWith('/push-devices') ||
            r.path.endsWith('/identities')) {
          return response(200, []);
        }
        return null;
      });
      final session = await mount(tester, a, '/account');
      await tester.scrollUntilVisible(find.text('通知（3 則未讀）'), 150);
      expect(tester.widget<Badge>(find.byType(Badge)).label, isA<Text>());
      expect(
        a.requests.any((r) => r.path.endsWith('/notifications/unread-count')),
        true,
      );
      // The account list is longer since P11; scroll in small steps so lazily built entries are not skipped.
      await tester.scrollUntilVisible(find.text('推播裝置'), 40, continuous: true);
      await tap(tester, '推播裝置');
      expect(find.text('此裝置未設定 Android 推播，或目前平台不支援。'), findsOneWidget);
      session.router.go('/account');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('已綁定帳號'), 40, continuous: true);
      await tap(tester, '已綁定帳號');
      expect(find.text('目前沒有綁定第三方帳號'), findsOneWidget);
    },
  );

  for (final path in [
    identitiesPath,
    devicesPath,
    preferencesPath,
    inboxPath,
  ]) {
    testWidgets('$path is login protected with no OIDC buttons or requests', (
      tester,
    ) async {
      final a = fixture((r) async => throw StateError('No request expected'));
      await mount(tester, a, path, signedIn: false);
      expect(find.text('手機或 Email'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);
      expect(find.textContaining('LINE'), findsNothing);
      expect(find.textContaining('Apple'), findsNothing);
      expect(a.requests, isEmpty);
    });
  }
}
