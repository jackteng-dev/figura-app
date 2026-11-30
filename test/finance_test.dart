import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, response;
import 'loyalty_test.dart' show summary;
import 'promotions_test.dart' show checkoutRead, conflict, tall;
import 'support_test.dart' show mount, tap;

const profilePath = '/account/invoice-profile';
Json profile({int version = 0, String type = 'PERSONAL'}) => {
  'type': type,
  'carrierType': 'NONE',
  'version': version,
  'mock': true,
  'label': '模擬',
};

Adapter fixture(Future<ResponseBody?> Function(RequestOptions) handle) =>
    Adapter((r) async {
      final result = await handle(r);
      if (result != null) return result;
      if (r.path.endsWith('/me')) return response(200, {});
      if (r.path.endsWith('/notifications/unread-count')) {
        return response(200, {'unread': 0});
      }
      if (r.path.endsWith('/loyalty')) return response(200, summary());
      if (r.path.contains('/loyalty/entries?')) return response(200, []);
      return checkoutRead(r) ??
          (throw StateError('Unexpected ${r.method} ${r.path}'));
    });

List<RequestOptions> puts(Adapter a) =>
    a.requests.where((r) => r.method == 'PUT').toList();
Finder input(String label) => find.widgetWithText(TextFormField, label);
Future<void> choose(WidgetTester tester, String label, String value) async {
  final finder = find.widgetWithText(DropdownButtonFormField<String>, label);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
  await tester.tap(find.text(value).last);
  await tester.pumpAndSettle();
}

void main() {
  for (final carrier in ['手機條碼', '自然人憑證']) {
    testWidgets(
      '$carrier shows format hints, blocks invalid input and sends versioned body',
      (tester) async {
        var current = profile(version: 4);
        final a = fixture((r) async {
          if (!r.path.endsWith('/invoice-profile')) return null;
          if (r.method == 'PUT') current = {...object(r.data), 'version': 5};
          return response(200, current);
        });
        await mount(tester, a, profilePath);
        await choose(tester, '載具類型', carrier);
        final mobile = carrier == '手機條碼';
        expect(
          find.text(mobile ? '/ 加 7 碼大寫英數字或 + - .' : '2 個大寫英文字母加 14 位數字'),
          findsOneWidget,
        );
        await tester.enterText(
          input('載具號碼'),
          mobile ? '/abc1234' : 'ab12345678901234',
        );
        await tap(tester, '儲存發票設定');
        expect(
          find.text(
            mobile ? '手機條碼須為 / 加 7 碼大寫英數字或 + - .' : '自然人憑證須為 2 個大寫英文字母加 14 位數字',
          ),
          findsOneWidget,
        );
        expect(puts(a), isEmpty);
        final id = mobile ? '/AB1+-.2' : 'AB12345678901234';
        await tester.enterText(input('載具號碼'), id);
        await tap(tester, '儲存發票設定');
        expect(puts(a).single.path, 'mobile/customer/invoice-profile');
        expect(puts(a).single.headers['Authorization'], 'Bearer test-access');
        expect(puts(a).single.data, {
          'expectedVersion': 4,
          'type': 'PERSONAL',
          'carrierType': mobile ? 'MOBILE' : 'CITIZEN',
          'carrierId': id,
          'taxId': null,
          'companyName': null,
          'donationCode': null,
        });
      },
    );
  }

  testWidgets(
    'member carrier uses the signed-in customer; NONE removes carrier id',
    (tester) async {
      var current = profile();
      final a = fixture((r) async {
        if (!r.path.endsWith('/invoice-profile')) return null;
        if (r.method == 'PUT') current = {...object(r.data), 'version': 1};
        return response(200, current);
      });
      await mount(tester, a, profilePath);
      await choose(tester, '載具類型', '會員載具');
      expect(find.text('會員載具只能使用本人會員編號'), findsOneWidget);
      final field = tester.widget<TextFormField>(input('載具號碼'));
      expect(field.controller!.text, 'owner');
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: input('載具號碼'),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        true,
      );
      await tap(tester, '儲存發票設定');
      expect(puts(a).single.data['carrierId'], 'owner');
      expect(puts(a).single.data['expectedVersion'], 0);
      await choose(tester, '載具類型', '不使用載具');
      expect(input('載具號碼'), findsNothing);
      await tap(tester, '儲存發票設定');
      expect(puts(a).last.data['carrierType'], 'NONE');
      expect(puts(a).last.data['carrierId'], isNull);
      expect(puts(a).last.data['expectedVersion'], 1);
    },
  );

  for (final taxId in ['24536806', '00000005', '00000074']) {
    testWidgets(
      'company validates checksum and title, accepts expanded tax ID $taxId',
      (tester) async {
        final a = fixture(
          (r) async => r.path.endsWith('/invoice-profile')
              ? response(200, profile())
              : null,
        );
        await mount(tester, a, profilePath);
        await choose(tester, '載具類型', '手機條碼');
        await tester.enterText(input('載具號碼'), '/ABC1234');
        await choose(tester, '發票類型', '公司發票');
        expect(input('載具號碼'), findsNothing);
        expect(find.text('公司發票須填有效統編與抬頭，不可混用載具或捐贈。'), findsOneWidget);
        await tester.enterText(input('統一編號'), '00000001');
        await tap(tester, '儲存發票設定');
        expect(find.text('請填寫有效的 8 碼統一編號（含檢查碼）'), findsOneWidget);
        expect(find.text('公司抬頭必填且最多 120 字'), findsOneWidget);
        expect(puts(a), isEmpty);
        await tester.enterText(input('統一編號'), taxId);
        await tester.enterText(input('公司抬頭'), 'a' * 121);
        await tap(tester, '儲存發票設定');
        expect(puts(a), isEmpty);
        await tester.enterText(input('公司抬頭'), '  測試公司  ');
        await tap(tester, '儲存發票設定');
        expect(puts(a).single.data, {
          'expectedVersion': 0,
          'type': 'COMPANY',
          'carrierType': 'NONE',
          'carrierId': null,
          'taxId': taxId,
          'companyName': '測試公司',
          'donationCode': null,
        });
      },
    );
  }

  testWidgets(
    'donation hints and validation; switching type clears incompatible data',
    (tester) async {
      final a = fixture(
        (r) async => r.path.endsWith('/invoice-profile')
            ? response(200, profile())
            : null,
      );
      await mount(tester, a, profilePath);
      await choose(tester, '發票類型', '公司發票');
      await tester.enterText(input('統一編號'), '24536806');
      await tester.enterText(input('公司抬頭'), '測試公司');
      await choose(tester, '發票類型', '捐贈發票');
      expect(input('統一編號'), findsNothing);
      expect(find.text('3–7 位數字'), findsOneWidget);
      for (final invalid in ['', '12', '12345678', 'ABC']) {
        await tester.enterText(input('捐贈碼'), invalid);
        await tap(tester, '儲存發票設定');
        expect(find.text('捐贈碼須為 3–7 位數字'), findsOneWidget);
        expect(puts(a), isEmpty);
      }
      await tester.enterText(input('捐贈碼'), ' 0012345 ');
      await tap(tester, '儲存發票設定');
      expect(puts(a).single.data, {
        'expectedVersion': 0,
        'type': 'DONATION',
        'carrierType': 'NONE',
        'carrierId': null,
        'taxId': null,
        'companyName': null,
        'donationCode': '0012345',
      });
    },
  );

  testWidgets(
    '409 reloads the latest profile and requires explicit save with new version',
    (tester) async {
      var version = 3;
      final a = fixture((r) async {
        if (!r.path.endsWith('/invoice-profile')) return null;
        if (r.method == 'PUT' && version == 3) {
          version = 8;
          return conflict('發票設定已變更，請重新核對');
        }
        return response(200, {
          ...profile(
            version: version,
            type: version == 3 ? 'PERSONAL' : 'DONATION',
          ),
          'donationCode': version == 3 ? null : '123',
        });
      });
      final session = await mount(tester, a, profilePath);
      await tap(tester, '儲存發票設定');
      expect(find.text('發票設定已變更，已重新讀取，請核對後再儲存'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(input('捐贈碼')).controller!.text,
        '123',
      );
      expect(puts(a), hasLength(1));
      expect(session.writes.pending, isNull);
      await tap(tester, '儲存發票設定');
      expect(puts(a).last.data['expectedVersion'], 8);
    },
  );

  testWidgets(
    'unknown PUT retains exact body across restart and only reads for confirmation',
    (tester) async {
      final a = fixture((r) async {
        if (!r.path.endsWith('/invoice-profile')) return null;
        return r.method == 'PUT'
            ? response(503, null)
            : response(200, profile(version: 6));
      });
      final store = MemoryStore();
      var session = await mount(tester, a, profilePath, store: store);
      await tap(tester, '儲存發票設定');
      final original = jsonDecode(jsonEncode(puts(a).single.data));
      expect(session.writes.pending!.replayable, false);
      session = await mount(tester, a, profilePath, store: store);
      expect(session.writes.pending!.body, original);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '儲存發票設定'))
            .onPressed,
        isNull,
      );
      expect(find.text('以原編號核對／重試'), findsNothing);
      await tap(tester, '重讀目前資料並核對');
      expect(find.textContaining('版本：6'), findsOneWidget);
      await tap(tester, '已核對，解除鎖定');
      expect(session.writes.pending, isNull);
      expect(puts(a), hasLength(1));
      expect(
        a.requests
            .where(
              (r) => r.path.endsWith('/invoice-profile') && r.method == 'GET',
            )
            .length,
        greaterThanOrEqualTo(3),
      );
    },
  );

  testWidgets('acknowledged PUT followed by GET failure offers only reload', (
    tester,
  ) async {
    var saved = false, failRead = true;
    final a = fixture((r) async {
      if (!r.path.endsWith('/invoice-profile')) return null;
      if (r.method == 'PUT') {
        saved = true;
        return response(200, profile(version: 1));
      }
      return saved && failRead
          ? response(503, null)
          : response(200, profile(version: saved ? 1 : 0));
    });
    final session = await mount(tester, a, profilePath);
    await tap(tester, '儲存發票設定');
    expect(session.writes.pending, isNull);
    expect(find.text('重新讀取'), findsOneWidget);
    expect(find.text('儲存發票設定'), findsNothing);
    failRead = false;
    await tap(tester, '重新讀取');
    expect(find.text('儲存發票設定'), findsOneWidget);
    expect(puts(a), hasLength(1));
  });

  testWidgets(
    'invoices show mock badges, server amounts, allowances and void status',
    (tester) async {
      final a = fixture(
        (r) async => r.path.endsWith('/invoices')
            ? response(200, [
                {
                  'number': 'MK12345678',
                  'status': 'ISSUED',
                  'orderKind': 'STOCK',
                  'orderId': 's1',
                  'amountTwd': 1050,
                  'taxTwd': 50,
                  'allowanceTwd': 150,
                  'issuedAt': '2026-11-30T02:00:00Z',
                  'mock': true,
                  'allowances': [
                    {
                      'amountTwd': 100,
                      'createdAt': '2026-11-30T03:00:00Z',
                      'mock': true,
                    },
                    {
                      'amountTwd': 50,
                      'createdAt': '2026-11-30T04:00:00Z',
                      'mock': true,
                    },
                  ],
                },
                {
                  'number': 'MK87654321',
                  'status': 'VOIDED',
                  'orderKind': 'PREORDER',
                  'orderId': 'p1',
                  'amountTwd': 2100,
                  'taxTwd': 100,
                  'allowanceTwd': 0,
                  'issuedAt': '2026-11-29T10:00:00+08:00',
                  'voidedAt': '2026-11-30T10:00:00+08:00',
                  'allowances': [],
                  'mock': true,
                },
              ])
            : null,
      );
      await mount(tester, a, '/account/invoices');
      await tall(tester);
      expect(find.text('模擬發票，非政府核發電子發票'), findsOneWidget);
      expect(find.widgetWithText(Chip, '模擬'), findsNWidgets(2));
      for (final text in [
        'MK12345678',
        'MK87654321',
        '已開立',
        '已作廢',
        '現貨訂單：s1',
        '預購訂單：p1',
        'NT\$ 1050',
        'NT\$ 150',
        '模擬折讓 NT\$ 100',
        '模擬折讓 NT\$ 50',
        '作廢時間：2026/11/30 10:00',
        '開立時間：2026/11/30 10:00',
        '沒有折讓紀錄',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(
        a.requests
            .where((r) => r.path.endsWith('/invoices'))
            .single
            .headers['Authorization'],
        'Bearer test-access',
      );
      expect(puts(a), isEmpty);
    },
  );

  testWidgets('empty list and failed list read can be reloaded', (
    tester,
  ) async {
    var fail = true;
    final a = fixture(
      (r) async => r.path.endsWith('/invoices')
          ? response(fail ? 503 : 200, fail ? null : [])
          : null,
    );
    await mount(tester, a, '/account/invoices');
    fail = false;
    await tap(tester, '重新讀取');
    expect(find.text('目前沒有發票'), findsOneWidget);
  });

  for (final path in ['/account', '/account/loyalty', '/checkout/stock']) {
    testWidgets('$path links to invoice settings', (tester) async {
      final a = fixture(
        (r) async => r.path.endsWith('/invoice-profile')
            ? response(200, profile())
            : r.path.endsWith('/invoices')
            ? response(200, [])
            : null,
      );
      final session = await mount(tester, a, path);
      await tap(tester, '發票設定');
      expect(find.text('儲存發票設定'), findsOneWidget);
      expect(
        a.requests.where((r) => r.path.endsWith('/invoice-profile')),
        hasLength(1),
      );
      if (path != '/checkout/stock') {
        session.router.pop();
        await tester.pumpAndSettle();
        await tap(tester, '我的發票');
        expect(find.text('目前沒有發票'), findsOneWidget);
      }
    });
  }

  for (final path in [profilePath, '/account/invoices']) {
    testWidgets('$path requires sign-in', (tester) async {
      final a = fixture((r) async => throw StateError('Unexpected request'));
      final session = await mount(tester, a, path, signedIn: false);
      expect(session.router.routeInformationProvider.value.uri.path, '/login');
      expect(a.requests, isEmpty);
    });
  }
}
