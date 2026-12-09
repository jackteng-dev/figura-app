import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';

import 'api_test.dart' show Adapter, response, apiFor;
import 'support_test.dart' show mount, tap, uuid;

void main() {
  testWidgets(
    'direct preorder quotes selected quantity and submits unified checkout with server totals',
    (tester) async {
      Json? posted;
      final quotes = <Uri>[];
      final adapter = Adapter((r) async {
        if (r.path == 'mobile/customer/addresses') {
          return response(200, [
            {
              'id': 'address-1',
              'version': 5,
              'recipientName': '收件人',
              'phone': '0912345678',
              'postalCode': '100',
              'city': '台北市',
              'district': '中正區',
              'street': '測試路',
            },
          ]);
        }
        if (r.path == 'mobile/customer/checkout/pickup-stores') {
          return response(200, []);
        }
        if (r.path.startsWith('mobile/customer/checkout/quote?')) {
          final uri = Uri.parse(r.path);
          quotes.add(uri);
          final quantity = int.parse(uri.queryParameters['quantity']!);
          return response(200, {
            'cartVersion': 999,
            'ready': true,
            'subtotalTwd': quantity * 100,
            'shippingTwd': 20,
            'totalTwd': quantity * 100 + 13,
            'pointsTwd': 3,
            'creditTwd': 4,
            'deliveryStrategy': 'SPLIT',
            'methods': [],
            'shipments': [],
            'groups': [
              {
                'kind': 'PREORDER',
                'title': '批次',
                'lines': [],
                'totalTwd': quantity * 100 + 13,
                'payNowTwd': 50,
                'payLaterTwd': quantity * 100 - 37,
              },
            ],
          });
        }
        if (r.path == 'mobile/customer/checkout' && r.method == 'POST') {
          posted = Map<String, dynamic>.from(r.data as Map);
          return response(200, {
            'groupId': 'g1',
            'orders': [
              {'kind': 'PREORDER', 'id': 'pre-1'},
            ],
            'totalTwd': 213,
            'replayed': false,
          });
        }
        return response(404, null);
      });
      final session = await mount(tester, adapter, '/checkout/preorder/b1');
      tester.view.physicalSize = const Size(390, 5000);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2 件').last);
      await tester.pumpAndSettle();
      final code = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == '優惠碼',
      );
      await tester.ensureVisible(code);
      await tester.enterText(code, 'SAVE');
      await tap(tester, '加入優惠碼');
      await tap(tester, '建立訂單');
      expect(posted, isNotNull);
      expect(posted!['requestId'], uuid);
      expect(posted!['direct'], {'batchId': 'b1', 'quantity': 2});
      expect(posted!['addressId'], 'address-1');
      expect(posted!['addressVersion'], 5);
      expect(posted!['expectedTotalTwd'], 213);
      expect(posted!['shippingMethod'], 'HOME');
      expect(posted!['deliveryStrategy'], 'SPLIT');
      expect(posted!['pointsToUse'], 3);
      expect(posted!['creditToUse'], 4);
      expect(posted!['couponCodes'], ['SAVE']);
      expect(posted!.containsKey('cartVersion'), false);
      expect(posted!.containsKey('expectedSubtotalTwd'), false);
      expect(quotes.last.queryParameters['batchId'], 'b1');
      expect(quotes.last.queryParameters['quantity'], '2');
      expect(quotes.last.queryParameters['couponCodes'], 'SAVE');
      expect(quotes.last.queryParameters['pointsToUse'], '0');
      expect(quotes.last.queryParameters['creditToUse'], '0');
      expect(
        session.router.routeInformationProvider.value.uri.path,
        '/orders/preorder/pre-1',
      );
      expect(
        adapter.requests.where((r) => r.method == 'POST').map((r) => r.path),
        ['mobile/customer/checkout'],
      );
    },
  );

  test(
    'legacy pending preorder replays the exact original path UUID and body',
    () async {
      final body = {
        'requestId': 'legacy-id',
        'batchId': 'b1',
        'quantity': 2,
        'expectedSubtotalTwd': 200,
      };
      final store = MemoryStore();
      await store.write(
        'pending_owner',
        jsonEncode(
          PendingWrite(
            owner: 'owner',
            method: 'POST',
            path: 'preorders',
            body: body,
            replayable: true,
          ).toJson(),
        ),
      );
      final adapter = Adapter(
        (r) async => response(200, {
          'order': {'id': 'old-order'},
          'replayed': true,
        }),
      );
      final api = apiFor(adapter, store)
        ..accessToken = 'test-access'
        ..customer = {'id': 'owner'};
      final writes = Writes(api);
      await writes.restore();
      await writes.retry();
      expect(adapter.requests.single.path, 'mobile/customer/preorders');
      expect(adapter.requests.single.data, body);
      expect(writes.pending, null);
    },
  );
}
