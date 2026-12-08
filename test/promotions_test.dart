import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/promotions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, response;
import 'preorder_deposit_test.dart' show depositOrder;
import 'support_test.dart' show mount, tap, uuid;

Adapter fixtureAdapter(Future<ResponseBody> Function(RequestOptions) respond) =>
    Adapter((r) async {
      if (r.path.endsWith('/me')) return response(200, {});
      if (r.path.endsWith('/notifications/unread-count')) {
        return response(200, {'unread': 0});
      }
      if (r.path.contains('/order-tenders/')) return response(200, []);
      return respond(r);
    });

const couponId = '11111111-1111-4111-8111-111111111111';
const couponId2 = '22222222-2222-4222-8222-222222222222';
Json coupon({
  String id = couponId,
  String name = '會員折抵券',
  String status = 'AVAILABLE',
  bool usable = true,
}) => {
  'id': id,
  'promotionId': 'p1',
  'name': name,
  'description': '購物車使用',
  'kind': 'AMOUNT_OFF',
  'scope': 'ALL',
  'status': status,
  'usable': usable,
  'expiresAt': '2026-12-30T23:59:59+08:00',
  'amountTwd': 100,
  'minSubtotalTwd': 500,
};
Json promotion({
  String id = 'p1',
  bool claimed = false,
  bool soldOut = false,
  String mode = 'CLAIM',
}) => {
  'id': id,
  'name': '冬日優惠',
  'description': '冬日收藏活動',
  'kind': 'AMOUNT_OFF',
  'triggerMode': mode,
  'scope': 'ALL',
  'audience': 'ALL',
  'endsAt': '2026-12-30T23:59:59+08:00',
  'amountTwd': 100,
  'minSubtotalTwd': 500,
  'claimed': claimed,
  'soldOut': soldOut,
};
Json quote({bool discounted = false, String? rejected}) => {
  'cartVersion': 7,
  'ready': true,
  'shippingMethod': 'HOME',
  'deliveryStrategy': 'SPLIT',
  'groups': [
    {
      'key': 'STOCK',
      'kind': 'STOCK',
      'title': '現貨',
      'lines': <Json>[],
      'discountTwd': discounted ? 120 : 0,
      'totalTwd': discounted ? 940 : 1060,
      'payNowTwd': discounted ? 940 : 1060,
      'payLaterTwd': 0,
    },
    {
      'key': 'PREORDER:b1',
      'kind': 'PREORDER',
      'title': '冬日預購',
      'lines': <Json>[],
      'discountTwd': discounted ? 239 : 0,
      'totalTwd': discounted ? 1761 : 2000,
      'payNowTwd': 400,
      'payLaterTwd': discounted ? 1361 : 1600,
      'paymentMode': 'DEPOSIT',
    },
  ],
  'subtotalTwd': 3000,
  'shippingTwd': 60,
  'discountTwd': discounted ? 359 : 0,
  'totalTwd': discounted ? 2701 : 3060,
  'payNowTwd': discounted ? 1340 : 1460,
  'payLaterTwd': discounted ? 1361 : 1600,
  'methods': <Json>[],
  'shipments': <Json>[],
  'promotions': {
    'discountTwd': discounted ? 359 : 0,
    'applied': [
      if (discounted)
        {
          'promotionId': 'p1',
          'name': '冬日折扣',
          'kind': 'AMOUNT_OFF',
          'code': 'WINTER',
          'couponId': null,
          'goodsDiscountTwd': 299,
          'shippingDiscountTwd': 60,
        },
    ],
    'rejected': [
      if (rejected != null)
        {
          'promotionId': null,
          'name': null,
          'code': 'BAD',
          'couponId': null,
          'reason': rejected,
        },
    ],
  },
};

ResponseBody? checkoutRead(
  RequestOptions r, {
  String? rejection,
  List<Json>? coupons,
}) {
  if (r.path.contains('checkout/quote')) {
    return response(
      200,
      quote(
        discounted: Uri.parse(r.path).queryParametersAll
            .containsKey('couponCodes'),
        rejected: rejection,
      ),
    );
  }
  if (r.path.endsWith('/addresses')) {
    return response(200, [
      {
        'id': 'a1',
        'version': 2,
        'recipientName': '收件人',
        'phone': '0912345678',
        'postalCode': '100',
        'city': '台北市',
        'district': '中正區',
        'street': '測試路',
      },
    ]);
  }
  if (r.path.endsWith('/pickup-stores')) return response(200, []);
  if (r.path.endsWith('/coupons')) {
    return response(
      200,
      coupons ?? [coupon(), coupon(id: couponId2, name: '第二張券')],
    );
  }
  if (r.path.contains('order-center')) {
    return response(200, {'items': [], 'total': 0, 'pageSize': 10});
  }
  return null;
}

Future<void> tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 4000);
  await tester.pumpAndSettle();
}

Future<void> addCode(WidgetTester tester, String code) async {
  await tester.enterText(find.widgetWithText(TextField, '優惠碼'), code);
  await tap(tester, '加入優惠碼');
}

List<RequestOptions> quotes(Adapter a) =>
    a.requests.where((r) => r.path.contains('checkout/quote')).toList();
List<RequestOptions> posts(Adapter a) =>
    a.requests.where((r) => r.method == 'POST').toList();

ResponseBody conflict(String reason) => ResponseBody.fromString(
  jsonEncode({'code': 1, 'message': reason, 'data': null}),
  409,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  testWidgets(
    'checkout conflict re-quotes original selections without another place attempt',
    (tester) async {
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') return conflict('優惠名額已用完');
        return checkoutRead(r) ?? response(200, {});
      });
      final session = await mount(tester, adapter, '/checkout/stock');
      await tall(tester);
      await addCode(tester, 'WINTER');
      final reads = quotes(adapter).length;
      await tap(tester, '建立訂單');
      expect(find.text('優惠名額已用完'), findsOneWidget);
      expect(quotes(adapter), hasLength(reads + 1));
      expect(
        Uri.parse(quotes(adapter).last.path).queryParametersAll['couponCodes'],
        ['WINTER'],
      );
      expect(posts(adapter), hasLength(1));
      expect(session.writes.pending, isNull);
    },
  );

  testWidgets(
    'claim conflict displays backend reason and refreshes sold-out state',
    (tester) async {
      var attempted = false;
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') {
          attempted = true;
          return conflict('優惠券已領完');
        }
        if (r.path.endsWith('/coupons')) return response(200, []);
        return response(200, [promotion(soldOut: attempted)]);
      });
      final session = await mount(tester, adapter, '/account/coupons');
      await tap(tester, '領券中心');
      await tap(tester, '領取優惠券');
      expect(find.text('優惠券已領完'), findsOneWidget);
      expect(find.text('名額已滿'), findsOneWidget);
      expect(session.writes.pending, isNull);
      expect(posts(adapter), hasLength(1));
    },
  );

  testWidgets(
    'unknown claim conflict clears pending and refreshes coupon center',
    (tester) async {
      var attempts = 0;
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') {
          return attempts++ == 0 ? response(503, null) : conflict('活動已結束');
        }
        if (r.path.endsWith('/coupons')) return response(200, []);
        return response(200, attempts > 1 ? [] : [promotion()]);
      });
      final session = await mount(tester, adapter, '/account/coupons');
      await tap(tester, '領券中心');
      await tap(tester, '領取優惠券');
      // 讓第一次連線錯誤的提示結束，再核對下一次回應的原因。
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tap(tester, '以原編號核對／重試');
      expect(session.writes.pending, isNull);
      expect(find.text('活動已結束'), findsOneWidget);
      expect(posts(adapter).last.data, posts(adapter).first.data);
      await tap(tester, '領券中心');
      expect(find.text('目前沒有可領取的活動'), findsOneWidget);
    },
  );

  testWidgets(
    'member and public catalog entries navigate to coupon center and promotions',
    (tester) async {
      final adapter = fixtureAdapter((r) async {
        if (r.path.endsWith('/coupons') || r.path.endsWith('/promotions')) {
          return response(200, []);
        }
        return response(200, {'items': [], 'total': 0, 'pageSize': 20});
      });
      final session = await mount(tester, adapter, '/account');
      await tap(tester, '優惠券中心');
      expect(find.byType(CouponCenterScreen), findsOneWidget);
      session.router.go('/products');
      await tester.pumpAndSettle();
      await tap(tester, '優惠活動');
      expect(find.text('目前沒有優惠活動'), findsOneWidget);
      expect(adapter.requests.last.path, 'catalog/promotions');
      expect(adapter.requests.last.headers.containsKey('Authorization'), false);
    },
  );

  testWidgets(
    'checkout repeats coupon query keys, uses server totals and restores original place body for unknown ACK',
    (tester) async {
      var attempts = 0;
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') {
          return attempts++ == 0
              ? response(503, null)
              : response(200, {'orders': []});
        }
        return checkoutRead(r) ?? response(200, {});
      });
      final store = MemoryStore();
      await mount(tester, adapter, '/checkout/stock', store: store);
      await tall(tester);
      await addCode(tester, ' winter ');
      await addCode(tester, 'SAVE_20');
      await tap(tester, '選擇優惠券');
      await tap(tester, '會員折抵券');
      await tap(tester, '第二張券');
      await tap(tester, '套用優惠券');
      final params = Uri.parse(quotes(adapter).last.path).queryParametersAll;
      expect(params['couponCodes'], ['WINTER', 'SAVE_20']);
      expect(params['couponIds'], [couponId, couponId2]);
      expect(
        quotes(adapter).last.headers['Authorization'],
        'Bearer test-access',
      );
      expect(find.text('已套用：冬日折扣（WINTER）'), findsOneWidget);
      expect(find.text('NT\$ -120'), findsOneWidget);
      expect(find.text('NT\$ -239'), findsOneWidget);
      expect(find.text('NT\$ -359'), findsOneWidget);
      expect(find.text('NT\$ 1340'), findsOneWidget);
      expect(find.text('NT\$ 2701'), findsOneWidget);
      await tap(tester, '建立訂單');
      final original = jsonDecode(jsonEncode(posts(adapter).single.data));
      expect(original['requestId'], uuid);
      expect(original['couponCodes'], ['WINTER', 'SAVE_20']);
      expect(original['couponIds'], [couponId, couponId2]);
      expect(original['expectedTotalTwd'], 2701);
      expect(original['cartVersion'], 7);
      await mount(tester, adapter, '/checkout/stock', store: store);
      await tall(tester);
      expect(find.text('WINTER'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, '選擇優惠券'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester.widget<TextField>(find.widgetWithText(TextField, '優惠碼')).enabled,
        false,
      );
      expect(find.text('NT\$ -359'), findsNothing);
      await tap(tester, '以原編號核對／重試');
      expect(posts(adapter), hasLength(2));
      expect(posts(adapter).last.data, original);
      expect(await store.read('pending_owner'), isNull);
    },
  );

  testWidgets(
    'checkout shows server rejection and validates duplicate format and three-code limit',
    (tester) async {
      final adapter = fixtureAdapter(
        (r) async =>
            checkoutRead(r, rejection: '未達最低消費 NT\$ 1000') ?? response(200, {}),
      );
      await mount(tester, adapter, '/checkout/stock');
      await tall(tester);
      await addCode(tester, '!');
      expect(quotes(adapter), hasLength(1));
      expect(find.text('優惠碼需為 3–32 位英數字、底線或連字號'), findsOneWidget);
      await addCode(tester, 'bad');
      expect(find.text('未套用：BAD：未達最低消費 NT\$ 1000'), findsOneWidget);
      await addCode(tester, 'Bad');
      expect(quotes(adapter), hasLength(2));
      expect(find.text('已加入此優惠碼'), findsOneWidget);
      await addCode(tester, 'TWO');
      await addCode(tester, 'THREE');
      expect(find.byType(InputChip), findsNWidgets(3));
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, '加入優惠碼'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(InputChip, 'BAD'),
          matching: find.byTooltip('Delete'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Uri.parse(quotes(adapter).last.path).queryParametersAll['couponCodes'],
        ['TWO', 'THREE'],
      );
    },
  );

  testWidgets(
    'coupon picker only offers usable coupons and caps selection at three',
    (tester) async {
      final adapter = fixtureAdapter(
        (r) async =>
            checkoutRead(
              r,
              coupons: [
                for (var i = 1; i <= 4; i++)
                  {'id': 'c$i', 'name': '券$i', 'usable': true},
                coupon(name: '不可用券', usable: false),
              ],
            ) ??
            response(200, {}),
      );
      await mount(tester, adapter, '/checkout/stock');
      await tall(tester);
      await tap(tester, '選擇優惠券');
      expect(find.text('不可用券'), findsNothing);
      for (var i = 1; i <= 4; i++) {
        await tap(tester, '券$i');
      }
      expect(find.text('最多選擇 3 張優惠券'), findsOneWidget);
      await tap(tester, '套用優惠券');
      expect(
        Uri.parse(quotes(adapter).last.path).queryParametersAll['couponIds'],
        ['c1', 'c2', 'c3'],
      );
      await tap(tester, '選擇優惠券');
      await tap(tester, '券1');
      await tap(tester, '取消');
      expect(
        Uri.parse(quotes(adapter).last.path).queryParametersAll['couponIds'],
        ['c1', 'c2', 'c3'],
      );
    },
  );

  testWidgets(
    'coupon center claims with Bearer and UUID then refreshes available coupons',
    (tester) async {
      var claimed = false;
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') {
          claimed = true;
          return response(200, coupon());
        }
        if (r.path.endsWith('/coupons')) {
          return response(200, claimed ? [coupon()] : []);
        }
        return response(200, [promotion(claimed: claimed)]);
      });
      await mount(tester, adapter, '/account/coupons');
      await tap(tester, '領券中心');
      await tap(tester, '領取優惠券');
      final request = posts(adapter).single;
      expect(request.path, 'mobile/customer/promotions/p1/claim');
      expect(request.headers['Authorization'], 'Bearer test-access');
      expect(object(request.data).keys, ['requestId']);
      expect(object(request.data)['requestId'], uuid);
      expect(find.text('已領取'), findsOneWidget);
      await tester.tap(find.text('可使用'));
      await tester.pumpAndSettle();
      expect(find.text('會員折抵券'), findsOneWidget);
    },
  );

  testWidgets(
    'unknown claim survives rebuild and only replays original requestId',
    (tester) async {
      var attempts = 0;
      final adapter = fixtureAdapter((r) async {
        if (r.method == 'POST') {
          return attempts++ == 0
              ? response(503, null)
              : response(200, coupon());
        }
        if (r.path.endsWith('/coupons')) return response(200, []);
        return response(200, [promotion(claimed: attempts > 1)]);
      });
      final store = MemoryStore();
      final session = await mount(
        tester,
        adapter,
        '/account/coupons',
        store: store,
      );
      await tap(tester, '領券中心');
      await tap(tester, '領取優惠券');
      final original = object(posts(adapter).single.data);
      expect(session.writes.pending!.body, original);
      await mount(tester, adapter, '/account/coupons', store: store);
      expect(posts(adapter), hasLength(1));
      await tap(tester, '以原編號核對／重試');
      expect(posts(adapter).last.data, original);
      expect(await store.read('pending_owner'), isNull);
      await tap(tester, '領券中心');
      expect(find.text('已領取'), findsOneWidget);
    },
  );

  testWidgets('claim ACK followed by failed GET is read-only retry', (
    tester,
  ) async {
    var claimed = false, reads = 0;
    final adapter = fixtureAdapter((r) async {
      if (r.method == 'POST') {
        claimed = true;
        return response(200, coupon());
      }
      if (r.path.endsWith('/coupons')) return response(200, []);
      reads++;
      return reads == 2
          ? response(503, null)
          : response(200, [promotion(claimed: claimed)]);
    });
    final session = await mount(tester, adapter, '/account/coupons');
    await tap(tester, '領券中心');
    await tap(tester, '領取優惠券');
    expect(session.writes.pending, isNull);
    expect(find.text('重新讀取'), findsOneWidget);
    await tap(tester, '重新讀取');
    expect(find.text('已領取'), findsOneWidget);
    expect(posts(adapter), hasLength(1));
  });

  testWidgets(
    'coupon tabs use server status including reserved revoked and unusable',
    (tester) async {
      final adapter = fixtureAdapter(
        (r) async => response(
          200,
          r.path.endsWith('/coupons')
              ? [
                  coupon(),
                  coupon(
                    id: 'used',
                    name: '使用過的券',
                    status: 'USED',
                    usable: false,
                  ),
                  coupon(
                    id: 'expired',
                    name: '逾期券',
                    status: 'EXPIRED',
                    usable: false,
                  ),
                  coupon(
                    id: 'reserved',
                    name: '保留券',
                    status: 'RESERVED',
                    usable: false,
                  ),
                  coupon(
                    id: 'revoked',
                    name: '撤銷券',
                    status: 'REVOKED',
                    usable: false,
                  ),
                ]
              : [],
        ),
      );
      await mount(tester, adapter, '/account/coupons');
      expect(find.text('會員折抵券'), findsOneWidget);
      expect(find.text('訂單保留中'), findsOneWidget);
      await tester.tap(find.text('已使用').first);
      await tester.pumpAndSettle();
      expect(find.text('使用過的券'), findsOneWidget);
      await tester.tap(find.text('已過期').first);
      await tester.pumpAndSettle();
      expect(find.text('逾期券'), findsOneWidget);
      expect(find.text('已撤銷'), findsOneWidget);
    },
  );

  testWidgets(
    'public promotions are accessible as guest without Bearer and coupon center requires login',
    (tester) async {
      final adapter = fixtureAdapter(
        (r) async => response(200, [
          promotion(soldOut: true),
          promotion(id: 'auto', mode: 'AUTO'),
        ]),
      );
      final session = await mount(
        tester,
        adapter,
        '/promotions',
        signedIn: false,
      );
      expect(find.text('冬日優惠'), findsNWidgets(2));
      expect(find.text('名額已滿'), findsOneWidget);
      expect(find.text('購物車結帳自動試算'), findsOneWidget);
      expect(adapter.requests.single.path, 'catalog/promotions');
      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        false,
      );
      session.router.go('/account/coupons');
      await tester.pumpAndSettle();
      expect(find.text('手機或 Email'), findsOneWidget);
    },
  );

  for (final kind in ['STOCK', 'PREORDER']) {
    testWidgets(
      '$kind order shows discount and goods shipping allocations with reversal',
      (tester) async {
        final order = depositOrder()..['discountTwd'] = 359;
        order['items'] = <Json>[
          {'skuId': 's1', 'title': '月梨信差', 'label': '標準款', 'quantity': 1},
        ];
        final adapter = fixtureAdapter((r) async {
          if (r.path.contains('order-discounts')) {
            return response(200, [
              {
                'promotionId': 'p1',
                'name': '冬日折扣',
                'code': 'WINTER',
                'lineType': 'GOODS',
                'skuId': 's1',
                'amountTwd': 299,
                'reversed': false,
              },
              {
                'promotionId': 'p2',
                'name': '免運活動',
                'code': null,
                'lineType': 'SHIPPING',
                'skuId': null,
                'amountTwd': 60,
                'reversed': true,
              },
            ]);
          }
          if (r.path.endsWith('/mock-payments')) {
            return response(200, {'items': []});
          }
          return response(200, order);
        });
        await mount(tester, adapter, '/orders/${kind.toLowerCase()}/pre-1');
        await tall(tester);
        expect(find.text('優惠折抵'), findsOneWidget);
        expect(find.text('NT\$ -359'), findsOneWidget);
        expect(find.text('冬日折扣（WINTER）'), findsOneWidget);
        expect(find.text('商品折抵'), findsOneWidget);
        expect(
          find.text(kind == 'STOCK' ? '商品：月梨信差 · 標準款' : '商品：露珠採集員 · 展示款'),
          findsOneWidget,
        );
        expect(find.text('運費折抵'), findsOneWidget);
        expect(find.text('NT\$ 299'), findsOneWidget);
        expect(find.text('已回沖'), findsOneWidget);
        final request = adapter.requests.singleWhere(
          (r) => r.path.contains('order-discounts'),
        );
        expect(request.path, 'mobile/customer/order-discounts/$kind/pre-1');
        expect(request.headers['Authorization'], 'Bearer test-access');
      },
    );
  }

  testWidgets(
    'allocation read failure leaves order totals visible and retries only GET',
    (tester) async {
      var reads = 0;
      final adapter = fixtureAdapter((r) async {
        if (r.path.contains('order-discounts')) {
          return reads++ == 0 ? response(503, null) : response(200, []);
        }
        if (r.path.endsWith('/mock-payments')) {
          return response(200, {'items': []});
        }
        return response(200, depositOrder()..['discountTwd'] = 100);
      });
      await mount(tester, adapter, '/orders/preorder/pre-1');
      await tall(tester);
      expect(find.text('訂單合計'), findsOneWidget);
      await tap(tester, '重新讀取');
      expect(find.text('沒有優惠分攤明細'), findsOneWidget);
      expect(posts(adapter), isEmpty);
    },
  );

  testWidgets('direct preorder offers coupons through unified quote', (
    tester,
  ) async {
    final adapter = fixtureAdapter((r) async {
      if (r.path.endsWith('/addresses')) return checkoutRead(r)!;
      if (r.path.endsWith('/pickup-stores')) return response(200, []);
      return response(200, quote());
    });
    await mount(tester, adapter, '/checkout/preorder/b1');
    expect(find.text(cartCouponNotice), findsOneWidget);
    expect(find.text('加入優惠碼'), findsOneWidget);
    expect(
      adapter.requests.any(
        (r) =>
            r.path.startsWith('mobile/customer/checkout/quote') &&
            Uri.parse(r.path).queryParameters['batchId'] == 'b1',
      ),
      true,
    );
    expect(adapter.requests.any((r) => r.path.contains('/coupons')), false);
  });
}
