import 'dart:async';

import 'package:dio/dio.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/discovery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, apiFor, response;
import 'engagement_test.dart' as widgets;
import 'reviews_test.dart' show fixture, mutations, product;
import 'support_test.dart' show mount, tap;

ShopApi signedApi(Adapter adapter) => apiFor(adapter, MemoryStore())
  ..accessToken = 'test-access'
  ..customer = {'id': 'owner'};

Json event({
  String type = 'RELEASE',
  String? start = '2027-02-10',
  String? end = '2027-02-11',
  bool monthOnly = false,
  String? month,
}) => {
  'type': type,
  'id': type == 'RELEASE' ? 'p1' : 'b1',
  'productId': 'p1',
  'title': '模型時程',
  'start': start,
  'end': end,
  'allDay': type != 'PREORDER_DEADLINE',
  'monthOnly': monthOnly,
  'month': month,
  'estimated': type == 'PREORDER_ARRIVAL',
};

void main() {
  test(
    'exclusive all-day end maps to the previous calendar day (DST safe)',
    () {
      expect(exclusiveEndToLastDay('2027-03-15'), '2027-03-14');
      expect(exclusiveEndToLastDay('2027-03-01'), '2027-02-28');
      expect(exclusiveEndToLastDay('2028-01-01T00:00:00'), '2027-12-31');
    },
  );

  test('recommendation card reasons parse without inventing price', () {
    final card = DiscoveryProduct({
      'productId': 'p1',
      'title': '模型',
      'reason': 'SAME_WORK',
    });
    expect(card.productId, 'p1');
    expect(card.reasonLabel, '同作品');
    expect(
      DiscoveryProduct({'productId': 'p2', 'title': '模型', 'reason': 'FUTURE'})
          .reasonLabel,
      '推薦商品',
    );
  });

  test('calendar distinguishes month-only, Taipei deadline and exclusive arrival end', () {
    final unknown = ReleaseEvent(
      event(monthOnly: true, month: '2027-03', start: null, end: null),
    );
    expect(unknown.dateText, '2027-03（日期未定）');
    expect(unknown.dateText, isNot(contains('-01')));
    final release = ReleaseEvent(event());
    expect(release.dateText, '2027-02-10');
    final arrival = ReleaseEvent(
      event(type: 'PREORDER_ARRIVAL', start: '2027-02-01', end: '2027-03-01'),
    );
    expect(arrival.dateText, '2027-02-01 ～ 2027-02-28');
    expect(arrival.estimated, true);
    final deadline = ReleaseEvent(
      event(
        type: 'PREORDER_DEADLINE',
        start: '2027-02-15T12:30:00Z',
        end: null,
      ),
    );
    expect(deadline.dateText, '2027/02/15 20:30');
    final groups = groupReleaseEvents([unknown, release, arrival]);
    expect(groups.keys, ['2027-02', '2027-03']);
    expect(groups['2027-02'], hasLength(2));
    final spanning = ReleaseEvent(
      event(type: 'PREORDER_ARRIVAL', start: '2027-02-20', end: '2027-03-11'),
    );
    expect(groupReleaseEvents([spanning], fromMonth: '2027-03').keys, [
      '2027-03',
    ]);
  });

  test('detail GET completes before explicit browsing POST, which carries Bearer only', () async {
    final detail = Completer<ResponseBody>();
    final started = Completer<void>();
    final posted = Completer<void>();
    final a = Adapter((r) async {
      if (r.path.startsWith('catalog/')) {
        started.complete();
        return detail.future;
      }
      if (r.path.endsWith('/personalization')) {
        return response(200, {'enabled': true});
      }
      posted.complete();
      return response(200, null);
    });
    final api = signedApi(a);
    final future = loadProductDetail(api, Writes(api), 'p1');
    await started.future;
    expect(a.requests.map((r) => r.path), ['catalog/products/p1']);
    detail.complete(response(200, product()));
    expect(await future, product());
    await posted.future;
    expect(a.requests.map((r) => '${r.method} ${r.path}'), [
      'GET catalog/products/p1',
      'GET mobile/customer/personalization',
      'POST mobile/customer/browsing/p1',
    ]);
    expect(a.requests.first.headers['Authorization'], isNull);
    expect(a.requests.last.headers['Authorization'], 'Bearer test-access');
    expect(a.requests.last.data, isNull);
  });

  test('personalization off skips browsing POST entirely', () async {
    final a = Adapter((_) async => response(200, {'enabled': false}));
    final api = signedApi(a);
    await recordProductBrowsing(api, Writes(api), 'p1');
    expect(a.requests.map((r) => '${r.method} ${r.path}'), [
      'GET mobile/customer/personalization',
    ]);
  });

  test(
    'guest, pending command and changed customer skip optional browsing',
    () async {
      final a = Adapter((_) async => response(200, {'enabled': true}));
      final api = apiFor(a, MemoryStore());
      await recordProductBrowsing(api, Writes(api), 'p1');
      expect(a.requests, isEmpty);
      api.accessToken = 'test-access';
      api.customer = {'id': 'owner'};
      final writes = Writes(api)
        ..pending = PendingWrite(
          owner: 'owner',
          method: 'PUT',
          path: 'cart',
          body: {},
          replayable: false,
        );
      await recordProductBrowsing(api, writes, 'p1');
      expect(a.requests, isEmpty);
      final ready = Completer<ResponseBody>();
      final other = Adapter((_) => ready.future);
      final switched = signedApi(other);
      final recording = recordProductBrowsing(switched, Writes(switched), 'p1');
      switched.customer = {'id': 'other'};
      ready.complete(response(200, {'enabled': true}));
      await recording;
      expect(other.requests, hasLength(1));
    },
  );

  test('personalization GET and browsing POST failures are silent and never retried', () async {
    for (final failPreference in [true, false]) {
      final a = Adapter(
        (r) async => r.path.endsWith('/personalization') && !failPreference
            ? response(200, {'enabled': true})
            : response(503, null),
      );
      final api = signedApi(a);
      final writes = Writes(api);
      await recordProductBrowsing(api, writes, 'p1');
      expect(a.requests, hasLength(failPreference ? 1 : 2));
      expect(writes.pending, isNull);
    }
  });

  test(
    'failed detail and a session change during loading never record browsing',
    () async {
      final a = Adapter((_) async => response(503, null));
      final api = signedApi(a);
      await expectLater(
        loadProductDetail(api, Writes(api), 'p1'),
        throwsA(isA<ShopError>()),
      );
      expect(a.requests, hasLength(1));
      final ready = Completer<ResponseBody>();
      final b = Adapter((_) => ready.future);
      final next = signedApi(b);
      final load = loadProductDetail(next, Writes(next), 'p1');
      next.customer = {'id': 'other'};
      ready.complete(response(200, product()));
      await load;
      expect(b.requests, hasLength(1));
    },
  );

  testWidgets(
    'public recommendations show server reasons and navigate to product',
    (tester) async {
      final a = Adapter(
        (_) async => response(200, [
          {'productId': 'p2', 'title': '推薦模型', 'reason': 'BOUGHT_TOGETHER'},
        ]),
      );
      await widgets.mount(
        tester,
        a,
        ListView(children: [const ProductRecommendations(productId: 'p1')]),
        signedIn: false,
      );
      expect(a.requests.single.path, 'catalog/products/p1/recommendations');
      expect(a.requests.single.headers['Authorization'], isNull);
      expect(find.text('經常一起購買'), findsOneWidget);
      await tap(tester, '推薦模型');
      expect(find.text('目的地 /products/p2'), findsOneWidget);
    },
  );

  testWidgets(
    'browsing clear-all and switch send strict authenticated DTOs and reload',
    (tester) async {
      var enabled = true;
      var hasProducts = true;
      final a = fixture((r) async {
        if (r.path == 'mobile/customer/personalization') {
          if (r.method == 'PUT') {
            enabled = r.data['enabled'] == true;
            if (!enabled) hasProducts = false;
          }
          return response(200, {'enabled': enabled});
        }
        if (r.path == 'mobile/customer/browsing') {
          if (r.method == 'DELETE') hasProducts = false;
          return response(200, [
            if (hasProducts)
              {
                'productId': 'p1',
                'title': '最近看過模型',
                'reason': 'RECENTLY_VIEWED',
              },
          ]);
        }
        return null;
      });
      await mount(tester, a, '/account/browsing');
      expect(find.text('最近看過模型'), findsOneWidget);
      await tap(tester, '清除全部瀏覽紀錄');
      expect(find.text('目前沒有瀏覽紀錄'), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('個人化已關閉，不會記錄瀏覽紀錄'), findsOneWidget);
      expect(mutations(a).map((r) => '${r.method} ${r.path}'), [
        'DELETE mobile/customer/browsing',
        'PUT mobile/customer/personalization',
      ]);
      expect(mutations(a).last.data, {'enabled': false});
      expect(
        mutations(a)
            .every((r) => r.headers['Authorization'] == 'Bearer test-access'),
        true,
      );
    },
  );

  testWidgets(
    'unknown personalization result is recovered by GET and confirmation only',
    (tester) async {
      var enabled = true;
      final a = fixture((r) async {
        if (r.path == 'mobile/customer/browsing') return response(200, []);
        if (r.path == 'mobile/customer/personalization') {
          if (r.method == 'PUT') {
            enabled = false;
            return response(503, null);
          }
          return response(200, {'enabled': enabled});
        }
        return null;
      });
      final session = await mount(tester, a, '/account/browsing');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(session.writes.pending!.body, {'enabled': false});
      await tap(tester, '重讀目前資料並核對');
      expect(find.text('個人化：關'), findsOneWidget);
      await tap(tester, '已核對，解除鎖定');
      expect(session.writes.pending, isNull);
      expect(mutations(a), hasLength(1));
      expect(find.text('個人化已關閉，不會記錄瀏覽紀錄'), findsOneWidget);
    },
  );

  testWidgets(
    'calendar is public, groups events and preserves month-only precision',
    (tester) async {
      final a = fixture(
        (r) async => r.path.startsWith('catalog/calendar?')
            ? response(200, [
                event(
                  monthOnly: true,
                  month: '2027-03',
                  start: null,
                  end: null,
                ),
                event(
                  type: 'PREORDER_ARRIVAL',
                  start: '2027-02-01',
                  end: '2027-03-01',
                ),
                event(
                  type: 'PREORDER_DEADLINE',
                  start: '2027-02-15T20:00:00+08:00',
                  end: null,
                ),
              ])
            : null,
      );
      final session = await mount(tester, a, '/calendar', signedIn: false);
      expect(
        session.router.routeInformationProvider.value.uri.path,
        '/calendar',
      );
      expect(find.text('2027-03'), findsOneWidget);
      expect(find.textContaining('2027-03（日期未定）'), findsOneWidget);
      expect(
        find.textContaining('2027-02-01 ～ 2027-02-28（預估）'),
        findsOneWidget,
      );
      expect(a.requests.single.headers['Authorization'], isNull);
      final first = Uri.parse(a.requests.single.path).queryParameters['from'];
      await tap(tester, '下個月');
      expect(
        Uri.parse(a.requests.last.path).queryParameters['from'],
        isNot(first),
      );
      expect(
        a.requests.every((r) => !r.path.contains('.ics') && r.method == 'GET'),
        true,
      );
    },
  );

  testWidgets(
    'account exposes reviews and browsing while guests are redirected to login',
    (tester) async {
      final a = fixture((_) async => null);
      await mount(tester, a, '/account');
      expect(find.text('我的評價'), findsOneWidget);
      expect(find.text('最近瀏覽與個人化'), findsOneWidget);
      await tap(tester, '我的評價');
      expect(find.text('目前沒有評價'), findsOneWidget);
      final guest = await mount(
        tester,
        a,
        '/account/browsing',
        signedIn: false,
      );
      expect(guest.router.routeInformationProvider.value.uri.path, '/login');
    },
  );
}
