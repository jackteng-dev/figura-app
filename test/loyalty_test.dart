import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, response;
import 'preorder_deposit_test.dart' show depositOrder;
import 'promotions_test.dart' show checkoutRead, quote, quotes, tall, conflict;
import 'support_test.dart' show mount, tap, uuid;

Json summary({
  bool birthdaySet = false,
  bool available = true,
  String? code = 'FABC2345',
  bool enabled = true,
}) => {
  'enabled': enabled,
  'tier': {
    'name': '銀卡會員',
    'pointRateBp': 100,
    'birthdayPoints': 50,
    'benefits': '會員專屬回饋',
  },
  'nextTier': {'name': '金卡會員', 'thresholdTwd': 10000},
  'spendTwd': 4000,
  'nextTierGapTwd': 6000,
  'tierValidUntil': '2027-11-30T10:00:00+08:00',
  'pointsBalance': 300,
  'pointsExpiringSoon': 80,
  'nextExpiryAt': '2026-12-10T10:00:00+08:00',
  'creditBalance': 200,
  'birthday': birthdaySet ? '1990-05-20' : null,
  'birthdayEditable': !birthdaySet,
  'referralCode': code,
  'referralAvailable': available,
};

Json entry({String account = 'POINTS', String id = 'e1'}) => {
  'id': id,
  'account': account,
  'kind': account == 'POINTS' ? 'EARN' : 'ADJUST',
  'delta': 100,
  'balanceAfter': 300,
  'remaining': account == 'POINTS' ? 80 : null,
  'expiresAt': account == 'POINTS' ? '2026-12-10T10:00:00+08:00' : null,
  'note': '明細備註',
  'createdAt': '2026-11-30T10:00:00+08:00',
};

Adapter adapterFor(Future<ResponseBody?> Function(RequestOptions) handle) =>
    Adapter((r) async {
      if (r.path.endsWith('/me')) return response(200, {});
      if (r.path.endsWith('/notifications/unread-count')) {
        return response(200, {'unread': 0});
      }
      final result = await handle(r);
      if (result != null) return result;
      if (r.path.contains('/loyalty/entries?')) return response(200, []);
      return checkoutRead(r) ??
          (throw StateError('Unexpected ${r.method} ${r.path}'));
    });

List<RequestOptions> mutations(Adapter a) =>
    a.requests.where((r) => r.method != 'GET').toList();
Finder input(String label) => find.widgetWithText(TextField, label);

Json tenderQuote(RequestOptions r) {
  final params = Uri.parse(r.path).queryParameters;
  final points = int.parse(params['pointsToUse'] ?? '0').clamp(0, 40);
  final credit = int.parse(params['creditToUse'] ?? '0').clamp(0, 20);
  final j = quote();
  j.addAll({
    'pointsBalance': 300,
    'creditBalance': 200,
    'pointsTwd': points,
    'creditTwd': credit,
    'totalTwd': 3060 - points - credit,
  });
  for (final g in j['groups']) {
    g['pointsTwd'] = points ~/ 2;
    g['creditTwd'] = credit ~/ 2;
    g['totalTwd'] -= (points + credit) ~/ 2;
  }
  return j;
}

void main() {
  testWidgets(
    'checkout quotes inputs and places server-capped tenders; unknown ACK restores the exact body',
    (tester) async {
      var attempts = 0;
      final adapter = adapterFor((r) async {
        if (r.path.contains('checkout/quote')) {
          return response(200, tenderQuote(r));
        }
        if (r.method == 'POST') {
          return attempts++ == 0
              ? response(503, null)
              : response(200, {'orders': []});
        }
        return null;
      });
      final store = MemoryStore();
      final session = await mount(
        tester,
        adapter,
        '/checkout/stock',
        store: store,
      );
      await tall(tester);
      expect(find.text('點數餘額：300 點'), findsOneWidget);
      expect(find.text('購物金餘額：NT\$ 200'), findsOneWidget);
      await tester.enterText(input('使用點數'), '9999');
      await tester.enterText(input('使用購物金'), '8888');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '建立訂單'))
            .onPressed,
        isNull,
      );
      await tap(tester, '更新折抵報價');
      final params = Uri.parse(quotes(adapter).last.path).queryParameters;
      expect(params['pointsToUse'], '9999');
      expect(params['creditToUse'], '8888');
      expect(find.text('點數折抵'), findsNWidgets(3));
      expect(find.text('購物金折抵'), findsNWidgets(3));
      await tap(tester, '建立訂單');
      final original = jsonDecode(jsonEncode(mutations(adapter).single.data));
      expect(original['requestId'], uuid);
      expect(original['pointsToUse'], 40);
      expect(original['creditToUse'], 20);
      expect(original['expectedTotalTwd'], 3000);
      expect(session.writes.pending!.body, original);
      await mount(tester, adapter, '/checkout/stock', store: store);
      await tall(tester);
      expect(tester.widget<TextField>(input('使用點數')).enabled, false);
      expect(tester.widget<TextField>(input('使用點數')).controller!.text, '40');
      expect(tester.widget<TextField>(input('使用購物金')).controller!.text, '20');
      expect(find.text('原操作點數折抵'), findsOneWidget);
      expect(find.text('原操作購物金折抵'), findsOneWidget);
      await tap(tester, '以原編號核對／重試');
      expect(mutations(adapter), hasLength(2));
      expect(mutations(adapter).last.data, original);
      expect(await store.read('pending_owner'), isNull);
    },
  );

  testWidgets(
    'use all re-quotes balances; invalid input cannot place and 409 only re-reads quote',
    (tester) async {
      final adapter = adapterFor((r) async {
        if (r.path.contains('checkout/quote')) {
          return response(200, tenderQuote(r));
        }
        if (r.method == 'POST') return conflict('點數餘額已變更');
        return null;
      });
      await mount(tester, adapter, '/checkout/stock');
      await tall(tester);
      await tester.enterText(input('使用點數'), '00030');
      await tap(tester, '更新折抵報價');
      expect(tester.widget<TextField>(input('使用點數')).controller!.text, '30');
      await tap(tester, '全部使用點數');
      await tap(tester, '全部使用購物金');
      final params = Uri.parse(quotes(adapter).last.path).queryParameters;
      expect(params['pointsToUse'], '300');
      expect(params['creditToUse'], '200');
      await tester.enterText(input('使用點數'), '100000000');
      await tap(tester, '更新折抵報價');
      expect(find.text('請輸入 0–99999999 的整數'), findsOneWidget);
      await tap(tester, '全部使用點數');
      final reads = quotes(adapter).length;
      await tap(tester, '建立訂單');
      expect(find.text('點數餘額已變更'), findsOneWidget);
      expect(quotes(adapter), hasLength(reads + 1));
      expect(mutations(adapter), hasLength(1));
      expect(
        Uri.parse(quotes(adapter).last.path).queryParameters['pointsToUse'],
        '300',
      );
    },
  );

  testWidgets(
    'account entry renders tier progress balances expiry and ledger tabs',
    (tester) async {
      final adapter = adapterFor((r) async {
        if (r.path.endsWith('/loyalty')) return response(200, summary());
        if (r.path.contains('/entries?')) {
          return response(200, [
            entry(account: Uri.parse(r.path).queryParameters['account']!),
          ]);
        }
        return null;
      });
      await mount(tester, adapter, '/account');
      await tap(tester, '會員權益中心');
      await tall(tester);
      expect(find.text('銀卡會員'), findsOneWidget);
      expect(find.text('距離 金卡會員 尚差 NT\$ 6000'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        .4,
      );
      expect(find.text('點數餘額：300 點'), findsOneWidget);
      expect(find.text('30 天內將到期：80 點'), findsOneWidget);
      expect(find.text('最近到期日：2026/12/10 10:00'), findsOneWidget);
      expect(find.text('NT\$ 200'), findsOneWidget);
      expect(find.text('消費回饋'), findsOneWidget);
      expect(find.textContaining('剩餘點數：80'), findsOneWidget);
      await tap(tester, '購物金明細');
      expect(find.text('人工調整'), findsOneWidget);
      expect(find.text('消費回饋'), findsNothing);
      final ledger = adapter.requests
          .where((r) => r.path.contains('/entries?'))
          .last;
      expect(Uri.parse(ledger.path).queryParameters, {
        'account': 'CREDIT',
        'page': '1',
        'pageSize': '20',
      });
      expect(ledger.headers['Authorization'], 'Bearer test-access');
    },
  );

  testWidgets('ledger pages plain lists and tab switches reset paging', (
    tester,
  ) async {
    final adapter = adapterFor((r) async {
      if (r.path.endsWith('/loyalty')) return response(200, summary());
      if (r.path.contains('/entries?')) {
        final p = Uri.parse(r.path).queryParameters;
        return response(
          200,
          p['account'] == 'CREDIT'
              ? []
              : p['page'] == '1'
              ? List.generate(20, (i) => entry(id: '$i'))
              : [entry()..['note'] = '第二頁'],
        );
      }
      return null;
    });
    await mount(tester, adapter, '/account/loyalty');
    await tall(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -2500));
    await tester.pumpAndSettle();
    await tap(tester, '下一頁');
    expect(find.textContaining('第二頁'), findsOneWidget);
    expect(find.text('第 2 頁'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '下一頁'))
          .onPressed,
      isNull,
    );
    await tap(tester, '購物金明細');
    expect(find.text('第 1 頁'), findsOneWidget);
    expect(find.text('目前沒有帳戶明細'), findsOneWidget);
  });

  testWidgets('birthday saves once with exact body and disables after ACK', (
    tester,
  ) async {
    var saved = false;
    final adapter = adapterFor((r) async {
      if (r.method == 'PUT') {
        saved = true;
        return response(200, summary(birthdaySet: true));
      }
      if (r.path.endsWith('/loyalty')) {
        return response(200, summary(birthdaySet: saved));
      }
      return null;
    });
    final session = await mount(tester, adapter, '/account/loyalty');
    await tall(tester);
    await tester.enterText(input('生日（YYYY-MM-DD）'), '1990-02-31');
    await tap(tester, '設定生日');
    expect(mutations(adapter), isEmpty);
    await tester.enterText(input('生日（YYYY-MM-DD）'), '1990-05-20');
    await tap(tester, '設定生日');
    expect(mutations(adapter).single.path, 'mobile/customer/birthday');
    expect(mutations(adapter).single.data, {'birthday': '1990-05-20'});
    expect(find.text('已設定生日：1990/05/20'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '生日已設定'))
          .onPressed,
      isNull,
    );
    expect(tester.widget<TextField>(input('生日（YYYY-MM-DD）')).enabled, false);
    expect(session.writes.pending, isNull);
  });

  testWidgets(
    'birthday unknown result persists and is read-confirmed without replay',
    (tester) async {
      var saved = false;
      final adapter = adapterFor((r) async {
        if (r.method == 'PUT') {
          saved = true;
          return response(503, null);
        }
        if (r.path.endsWith('/loyalty')) {
          return response(200, summary(birthdaySet: saved));
        }
        return null;
      });
      final store = MemoryStore();
      await mount(tester, adapter, '/account/loyalty', store: store);
      await tall(tester);
      await tester.enterText(input('生日（YYYY-MM-DD）'), '1990-05-20');
      await tap(tester, '設定生日');
      final session = await mount(
        tester,
        adapter,
        '/account/loyalty',
        store: store,
      );
      await tall(tester);
      expect(session.writes.pending!.body, {'birthday': '1990-05-20'});
      expect(session.writes.pending!.replayable, false);
      expect(find.text('以原編號核對／重試'), findsNothing);
      await tap(tester, '重讀目前資料並核對');
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('生日：1990/05/20'),
        ),
        findsOneWidget,
      );
      await tap(tester, '已核對，解除鎖定');
      expect(mutations(adapter), hasLength(1));
      expect(session.writes.pending, isNull);
    },
  );

  testWidgets(
    'referral generates shows and copies own code, applies normalized code once',
    (tester) async {
      String? code;
      var available = true;
      final clipboard = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') clipboard.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final adapter = adapterFor((r) async {
        if (r.path.endsWith('/referral')) {
          if (r.method == 'GET') {
            code = 'FABC2345';
            return response(200, {'code': code});
          }
          available = false;
          return response(200, summary(code: code, available: false));
        }
        if (r.path.endsWith('/loyalty')) {
          return response(200, summary(code: code, available: available));
        }
        return null;
      });
      await mount(tester, adapter, '/account/loyalty');
      await tall(tester);
      await tap(tester, '產生我的推薦碼');
      expect(find.text('我的推薦碼：FABC2345'), findsOneWidget);
      await tap(tester, '複製推薦碼');
      expect(clipboard.single.arguments, {'text': 'FABC2345'});
      await tester.enterText(input('好友推薦碼'), ' fxyz6789 ');
      await tap(tester, '套用推薦碼');
      expect(mutations(adapter).single.path, 'mobile/customer/referral');
      expect(mutations(adapter).single.data, {'code': 'FXYZ6789'});
      expect(find.text('目前無法填寫推薦碼'), findsOneWidget);
      expect(find.text('套用推薦碼'), findsNothing);
    },
  );

  testWidgets(
    'referral validation and server conflict refresh availability without replay',
    (tester) async {
      var available = true;
      final adapter = adapterFor((r) async {
        if (r.method == 'POST') {
          available = false;
          return conflict('已填寫過推薦碼');
        }
        if (r.path.endsWith('/loyalty')) {
          return response(200, summary(available: available));
        }
        return null;
      });
      await mount(tester, adapter, '/account/loyalty');
      await tall(tester);
      await tester.enterText(input('好友推薦碼'), 'bad');
      await tap(tester, '套用推薦碼');
      expect(find.text('推薦碼格式不正確'), findsOneWidget);
      expect(mutations(adapter), isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.enterText(input('好友推薦碼'), 'FABC2345');
      await tap(tester, '套用推薦碼');
      expect(find.text('已填寫過推薦碼'), findsOneWidget);
      expect(find.text('目前無法填寫推薦碼'), findsOneWidget);
      expect(mutations(adapter), hasLength(1));
    },
  );

  testWidgets(
    'unknown referral is read-confirmed after restart without resending code',
    (tester) async {
      var available = true;
      final adapter = adapterFor((r) async {
        if (r.method == 'POST') {
          available = false;
          return response(503, null);
        }
        if (r.path.endsWith('/loyalty')) {
          return response(200, summary(available: available));
        }
        return null;
      });
      final store = MemoryStore();
      await mount(tester, adapter, '/account/loyalty', store: store);
      await tall(tester);
      await tester.enterText(input('好友推薦碼'), 'FXYZ6789');
      await tap(tester, '套用推薦碼');
      final session = await mount(
        tester,
        adapter,
        '/account/loyalty',
        store: store,
      );
      await tall(tester);
      expect(session.writes.pending!.body, {'code': 'FXYZ6789'});
      expect(session.writes.pending!.replayable, false);
      await tap(tester, '重讀目前資料並核對');
      expect(find.textContaining('原填寫推薦碼：FXYZ6789'), findsOneWidget);
      expect(find.textContaining('可填寫推薦碼：否'), findsOneWidget);
      await tap(tester, '已核對，解除鎖定');
      expect(session.writes.pending, isNull);
      expect(mutations(adapter), hasLength(1));
      expect(find.text('套用推薦碼'), findsNothing);
    },
  );

  testWidgets('referral ACK followed by failed summary only retries GET', (
    tester,
  ) async {
    var applied = false, failed = false;
    final adapter = adapterFor((r) async {
      if (r.method == 'POST') {
        applied = true;
        return response(200, summary(available: false));
      }
      if (r.path.endsWith('/loyalty')) {
        if (applied && !failed) {
          failed = true;
          return response(503, null);
        }
        return response(200, summary(available: !applied));
      }
      return null;
    });
    final session = await mount(tester, adapter, '/account/loyalty');
    await tall(tester);
    await tester.enterText(input('好友推薦碼'), 'FXYZ6789');
    await tap(tester, '套用推薦碼');
    expect(session.writes.pending, isNull);
    await tap(tester, '重新讀取');
    expect(find.text('目前無法填寫推薦碼'), findsOneWidget);
    expect(mutations(adapter), hasLength(1));
  });

  testWidgets('disabled loyalty and guest route do not permit loyalty writes', (
    tester,
  ) async {
    final adapter = adapterFor(
      (r) async => r.path.endsWith('/loyalty')
          ? response(200, summary(enabled: false, code: null, available: false))
          : null,
    );
    await mount(tester, adapter, '/account/loyalty');
    await tall(tester);
    expect(find.textContaining('會員點數功能尚未啟用'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '產生我的推薦碼'))
          .onPressed,
      isNull,
    );
    await mount(tester, adapter, '/account/loyalty', signedIn: false);
    expect(find.text('手機或 Email'), findsOneWidget);
    expect(mutations(adapter), isEmpty);
  });

  for (final kind in ['STOCK', 'PREORDER']) {
    testWidgets('$kind order reads tenders separately and retries failed GET', (
      tester,
    ) async {
      var reads = 0;
      final adapter = adapterFor((r) async {
        if (r.path.contains('/order-tenders/')) {
          return reads++ == 0
              ? response(503, null)
              : response(200, [
                  {'account': 'POINTS', 'amountTwd': 40, 'reversed': false},
                  {'account': 'CREDIT', 'amountTwd': 20, 'reversed': true},
                ]);
        }
        if (r.path.contains('/order-discounts/')) return response(200, []);
        if (r.path.endsWith('/mock-payments')) {
          return response(200, {'items': []});
        }
        if (r.path.contains('/orders/') || r.path.contains('/preorders/')) {
          return response(
            200,
            depositOrder()
              ..['discountTwd'] = 60
              ..['items'] = <Json>[],
          );
        }
        return null;
      });
      await mount(tester, adapter, '/orders/${kind.toLowerCase()}/pre-1');
      await tall(tester);
      expect(find.text('訂單合計'), findsOneWidget);
      await tap(tester, '重新讀取');
      expect(find.text('點數折抵'), findsOneWidget);
      expect(find.text('購物金折抵'), findsOneWidget);
      expect(find.text('NT\$ -40'), findsOneWidget);
      expect(find.text('NT\$ -20'), findsOneWidget);
      expect(find.text('已歸還'), findsOneWidget);
      final tenders = adapter.requests.where(
        (r) => r.path.contains('/order-tenders/'),
      );
      expect(tenders, hasLength(2));
      expect(tenders.last.path, 'mobile/customer/order-tenders/$kind/pre-1');
      expect(tenders.last.headers['Authorization'], 'Bearer test-access');
      expect(mutations(adapter), isEmpty);
    });
  }
}
