import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:figura/app.dart';
import 'package:figura/core/locale_settings.dart';
import 'package:figura/core/providers.dart';
import 'package:figura/core/reference_currency.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/api.dart';
import 'package:figura/features/catalog_model.dart';
import 'package:figura/features/catalog_specs.dart';
import 'package:figura/features/display_settings.dart';
import 'package:figura/features/common.dart';
import 'package:figura/features/shopping.dart';
import 'package:figura/features/reviews.dart';
import 'package:figura/features/finance.dart';
import 'package:figura/features/orders.dart';
import 'package:figura/features/support.dart';
import 'package:figura/features/shipments.dart';
import 'package:figura/features/account_security.dart';
import 'package:figura/features/translation_notice.dart';
import 'package:figura/l10n/app_localizations.dart';
import 'package:figura/l10n/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, apiFor, response;

const notice = '外幣金額僅供參考，依 {生效時間} 匯率換算，實際以新台幣結帳';
const effectiveAt = '2026-12-01T12:00:00+08:00';
Map<String, dynamic> ratesData({bool yen = true}) => {
  'base': 'TWD',
  'rates': [
    {
      'currency': 'USD',
      'twdPerUnit': '32.00000001',
      'effectiveAt': effectiveAt,
    },
    if (yen)
      {'currency': 'JPY', 'twdPerUnit': '0.2', 'effectiveAt': effectiveAt},
  ],
  'notice': notice,
};

Widget localized(Widget child, {Locale locale = const Locale('en')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: const [traditionalChinese, Locale('en'), Locale('ja')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    );

class _FailOnceStore extends MemoryStore {
  final String failingKey;
  final reads = <String>[];
  bool failed = false;
  _FailOnceStore(this.failingKey);

  @override
  Future<String?> read(String key) async {
    reads.add(key);
    if (key == failingKey && !failed) {
      failed = true;
      throw StateError('Storage temporarily unavailable');
    }
    return super.read(key);
  }
}

void main() {
  testWidgets('every numbered UI accessor matches its ARB in all app locales', (
    tester,
  ) async {
    final zh =
        jsonDecode(File('lib/l10n/app_zh.arb').readAsStringSync()) as Map;
    final hant =
        jsonDecode(File('lib/l10n/app_zh_Hant.arb').readAsStringSync()) as Map;
    final keys = zh.keys
        .whereType<String>()
        .where((k) => !k.startsWith('@'))
        .toSet();
    expect({
      ...keys,
      ...hant.keys.whereType<String>().where((k) => !k.startsWith('@')),
    }, keys);
    for (final entry in zh.entries.where(
      (e) =>
          RegExp(r'^ui\d+$').hasMatch('${e.key}') &&
          int.parse('${e.key}'.substring(2)) >= 426,
    )) {
      expect(
        hant[entry.key],
        entry.value,
        reason: 'new zh-Hant labels match zh',
      );
    }
    for (final locale in [
      traditionalChinese,
      const Locale('en'),
      const Locale('ja'),
    ]) {
      final language = locale.languageCode;
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map;
      late BuildContext context;
      await tester.pumpWidget(
        localized(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();
      for (final key in keys.where((k) => RegExp(r'^ui\d+$').hasMatch(k))) {
        final values = List.generate(6, (i) => '原文 $i {p0}');
        final expected = (arb[key] as String).replaceAllMapped(
          RegExp(r'\{p(\d+)\}'),
          (m) => values[int.parse(m[1]!)],
        );
        expect(
          ui(context, zh[key] as String, values),
          expected,
          reason: '$language:$key',
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'owned errors translate while server details and unknown codes stay verbatim',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        localized(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        shopErrorText(context, ShopError.ui('連線失敗，請稍後重試')),
        'Connection failed. Try again later.',
      );
      expect(shopErrorText(context, ShopError('等待付款')), '等待付款');
      expect(
        errorText(context, ShopError.ui('請檢查輸入內容', detail: '等待付款')),
        '等待付款',
      );
      expect(statusLabel('PAID', context), 'Paid');
      expect(statusLabel('登入', context), '登入');
      expect(shipmentStatus({'status': '登入'}, context), '登入');
      expect(
        shipmentStatus({'status': 'WAITING', 'waitingFor': '登入'}, context),
        'Waiting · 登入',
      );
      expect(
        invoiceProfileSummary({
          'type': 'PERSONAL',
          'carrierType': 'NONE',
          'companyName': '登入',
          'version': 2,
        }, context),
        contains('Company name: 登入'),
      );
      expect(
        ui(context, '建立尾款模擬付款（{p0}）', ['NT\$ 100']),
        'Create simulated balance payment (NT\$ 100)',
      );
    },
  );

  test('registration keeps server details outside the UI dictionary', () async {
    final api = apiFor(
      Adapter(
        (_) async => ResponseBody.fromString(
          jsonEncode({'code': 1, 'message': '等待付款'}),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        ),
      ),
      MemoryStore(),
    );
    await expectLater(
      api.register(
        email: 'member@example.test',
        phone: '0912345678',
        password: 'fixture-only',
      ),
      throwsA(
        isA<ShopError>()
            .having((e) => e.message, 'server message', '等待付款')
            .having((e) => e.translateMessage, 'translateMessage', isFalse),
      ),
    );
  });

  for (final language in ['en', 'ja']) {
    testWidgets(
      '$language order, invoice and support screens translate UI and preserve API text',
      (tester) async {
        final adapter = Adapter(
          (r) async => switch (r.path) {
            final p when p.startsWith('mobile/customer/order-center') =>
              response(200, {
                'items': [
                  {
                    'id': 'o1',
                    'kind': 'STOCK',
                    'stage': 'TO_SHIP',
                    'title': '等待付款',
                    'lineCount': 2,
                    'quantity': 3,
                    'totalTwd': 100,
                    'createdAt': '2026-12-01',
                  },
                ],
                'total': 1,
                'pageSize': 10,
              }),
            'mobile/customer/invoices' => response(200, [
              {
                'number': '等待付款',
                'status': 'ISSUED',
                'orderKind': 'STOCK',
                'orderId': 'o1',
                'issuedAt': '2026-12-01',
                'amountTwd': 100,
                'taxTwd': 5,
                'allowanceTwd': 0,
              },
            ]),
            final p when p.startsWith('mobile/customer/support-tickets?') =>
              response(200, {
                'items': [
                  {
                    'id': 's1',
                    'subject': '等待付款',
                    'status': 'WAITING_STAFF',
                    'category': 'RETURN_DEFECT',
                    'updatedAt': '2026-12-01',
                  },
                ],
                'total': 1,
              }),
            _ => response(200, []),
          },
        );
        for (final screen in [
          const OrdersScreen(),
          const InvoicesScreen(),
          const SupportTicketsScreen(),
        ]) {
          final api = apiFor(adapter, MemoryStore())
            ..accessToken = 'test'
            ..customer = {'id': 'owner'};
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [apiProvider.overrideWith((_) => api)],
              child: localized(screen, locale: Locale(language)),
            ),
          );
          await tester.pumpAndSettle();
          if (screen is OrdersScreen) {
            expect(
              find.textContaining(language == 'en' ? 'To be shipped' : '発送待ち'),
              findsWidgets,
            );
            expect(
              find.textContaining(
                language == 'en'
                    ? '等待付款 and other styles (2 total) · 3 items'
                    : '等待付款など2種 · 計3点',
              ),
              findsOneWidget,
            );
          } else if (screen is InvoicesScreen) {
            expect(
              find.text(
                language == 'en'
                    ? 'Simulated invoice, not a government-issued e-invoice'
                    : '模擬発票です。政府発行の電子発票ではありません',
              ),
              findsOneWidget,
            );
            expect(
              find.text(language == 'en' ? 'Issued' : '発行済み'),
              findsOneWidget,
            );
            expect(find.text('等待付款'), findsOneWidget);
          } else {
            expect(
              find.textContaining(
                language == 'en'
                    ? 'Awaiting support reply · Returns / defects'
                    : 'サポートの返信待ち · 返品・交換／不良品',
              ),
              findsOneWidget,
            );
            expect(find.text('等待付款'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
        expect(adapter.requests.every((r) => r.method == 'GET'), isTrue);
      },
    );
  }

  test(
    'failed locale restore retries both reads and caches only success',
    () async {
      for (final key in ['display_language', 'reference_currency']) {
        final store = _FailOnceStore(key);
        await store.write('display_language', 'ja');
        await store.write('reference_currency', 'USD');
        final settings = LocaleSettings(store);
        addTearDown(settings.dispose);
        final first = settings.restore();
        expect(identical(first, settings.restore()), isTrue);
        await expectLater(first, throwsStateError);
        expect(settings.language, 'system');
        expect(settings.currency, 'TWD');
        final retry = settings.restore();
        expect(identical(first, retry), isFalse);
        await retry;
        expect(settings.language, 'ja');
        expect(settings.currency, 'USD');
        final reads = List<String>.of(store.reads);
        expect(reads.where((k) => k == 'display_language'), hasLength(2));
        expect(identical(retry, settings.restore()), isTrue);
        await settings.restore();
        expect(store.reads, reads);
      }
    },
  );

  testWidgets('startup reconnect retries failed locale storage', (
    tester,
  ) async {
    final store = _FailOnceStore('display_language');
    await store.write('display_language', 'en');
    await store.write('reference_currency', 'USD');
    final api = apiFor(
      Adapter(
        (_) async => response(200, {'items': [], 'total': 0, 'pageSize': 20}),
      ),
      store,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiProvider.overrideWith((_) => api)],
        child: const ShopApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重新連線'));
    await tester.pumpAndSettle();
    expect(api.contentLocale, 'en');
    expect(find.text('重新連線'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(store.reads.where((k) => k == 'display_language'), hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('UI templates with missing values fall back without throwing', (
    tester,
  ) async {
    await tester.pumpWidget(
      localized(
        Builder(
          builder: (context) => Column(
            children: [
              Text(ui(context, '數量 {p0}')),
              Text(ui(context, '第 {p0} 頁 · 共 {p1} 筆', [1])),
              Text(ui(context, '約 {p0} MB')),
              Text(ui(context, '數量 {p0}', [2])),
              infoCard('登入', const []),
              infoCard('登入', const [], translateTitle: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('數量 {p0}'), findsOneWidget);
    expect(find.text('第 {p0} 頁 · 共 {p1} 筆'), findsOneWidget);
    expect(find.text('約 {p0} MB'), findsOneWidget);
    expect(find.text('Quantity: 2'), findsOneWidget);
    expect(find.text('登入'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'recipient names and product and review dictionary keys render verbatim',
    (tester) async {
      for (final screen in [
        const AddressesScreen(),
        const CartScreen(),
        const MyReviewsScreen(),
      ]) {
        final api =
            apiFor(
                Adapter(
                  (r) async => switch (r.path) {
                    'mobile/customer/addresses' => response(200, [
                      {
                        'id': 'a1',
                        'recipientName': '數量 {p0}',
                        'phone': '0912345678',
                        'postalCode': '100',
                        'city': '登入',
                        'district': '',
                        'street': '數量 {p0}',
                      },
                    ]),
                    'mobile/customer/cart' => response(200, {
                      'version': 1,
                      'items': [
                        {
                          'title': '登入',
                          'label': '數量 {p0}',
                          'quantity': 1,
                          'unitPriceTwd': 100,
                          'lineTotalTwd': 100,
                        },
                      ],
                      'preorders': [],
                      'totalTwd': 100,
                    }),
                    'mobile/customer/reviews' => response(200, [
                      {
                        'id': 'r1',
                        'productId': 'p1',
                        'title': '登入',
                        'body': '數量 {p0}',
                        'status': 'APPROVED',
                        'rating': 5,
                        'version': 1,
                      },
                    ]),
                    _ => response(200, []),
                  },
                ),
                MemoryStore(),
              )
              ..accessToken = 'test'
              ..customer = {'id': 'owner'};
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [apiProvider.overrideWith((_) => api)],
            child: localized(screen),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('數量 {p0}'), findsOneWidget);
        if (screen is AddressesScreen) {
          expect(find.text('100 登入數量 {p0}'), findsOneWidget);
        } else {
          expect(find.text('登入'), findsOneWidget);
          expect(find.text('Sign in'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('API error dictionary keys remain verbatim in shared errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      localized(
        RequestView(
          load: () async => throw ShopError('登入'),
          render: (_, _) => const SizedBox(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('登入'), findsOneWidget);
    message(tester.element(find.byType(RequestView)), ShopError('數量 {p0}'));
    await tester.pumpAndSettle();
    expect(find.text('數量 {p0}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown API codes never become UI templates', (tester) async {
    final model = PublicModel.fromJson({
      'notices': ['登入'],
      'sourceType': '數量 {p0}',
      'attribution': '登入',
      'licenseName': '數量 {p0}',
    })!;
    await tester.pumpWidget(
      localized(
        Column(
          children: [
            ModelNotices(model: model),
            const ProductSpecs(
              product: {
                'specs': {'scale': '登入'},
              },
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Source: 數量 {p0}'), findsOneWidget);
    expect(find.text('License: 數量 {p0}'), findsOneWidget);
    expect(find.text('登入'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('reference prices use exact HALF_UP, carry and grouping', () {
    for (final (twd, rate, currency, expected) in [
      (395, '32', 'USD', r'約 US$12.34'),
      (1, '8', 'USD', r'約 US$0.13'),
      (1, '200', 'USD', r'約 US$0.01'),
      (1, '200.000001', 'USD', r'約 US$0.00'),
      (1, '199.999999', 'USD', r'約 US$0.01'),
      (1999, '200', 'USD', r'約 US$10.00'),
      (1, '2', 'JPY', '約 ¥1'),
      (1, '2.00000001', 'JPY', '約 ¥0'),
      (1, '1.99999999', 'JPY', '約 ¥1'),
      (247, '0.2', 'JPY', '約 ¥1,235'),
      (-1, '200', 'USD', r'約 US$-0.01'),
      (-1, '2', 'JPY', '約 ¥-1'),
      (0, '32.00000000', 'USD', r'約 US$0.00'),
      (9007199254740991, '32', 'USD', r'約 US$281,474,976,710,655.97'),
      (1, '1e-6', 'JPY', '約 ¥1,000,000'),
    ]) {
      expect(
        referencePrice(twd, rate, currency),
        expected,
        reason: '$twd / $rate $currency',
      );
    }
    for (final rate in ['0', '-1', 'NaN', ' 32', '1.123456789', '1e-99']) {
      expect(() => referencePrice(1, rate, 'USD'), throwsArgumentError);
    }
    expect(() => referencePrice(1, '32', 'EUR'), throwsArgumentError);
  });

  test('locale resolution handles system language and explicit overrides', () {
    for (final system in [
      const Locale('zh', 'CN'),
      const Locale('ko'),
      const Locale('fr'),
    ]) {
      expect(resolveAppLocale('system', system), traditionalChinese);
    }
    expect(
      resolveAppLocale('system', const Locale('en', 'GB')),
      const Locale('en'),
    );
    expect(
      resolveAppLocale('system', const Locale('ja', 'JP')),
      const Locale('ja'),
    );
    expect(resolveAppLocale('zh-Hant', const Locale('en')), traditionalChinese);
    expect(resolveAppLocale('ja', const Locale('en')), const Locale('ja'));
    expect(resolveAppLocale('en', const Locale('ja')), const Locale('en'));
  });

  test(
    'English and Japanese ARBs contain every template key and placeholder',
    () {
      final zh =
          jsonDecode(File('lib/l10n/app_zh.arb').readAsStringSync()) as Map;
      final keys = zh.keys
          .whereType<String>()
          .where((k) => !k.startsWith('@'))
          .toSet();
      for (final lang in ['en', 'ja']) {
        final arb = jsonDecode(
          File('lib/l10n/app_$lang.arb').readAsStringSync(),
        ) as Map;
        expect(
          arb.keys.whereType<String>().where((k) => !k.startsWith('@')).toSet(),
          keys,
        );
        for (final key in keys) {
          expect(arb[key], isA<String>());
          expect((arb[key] as String).trim(), isNotEmpty);
          final pattern = RegExp(r'\{\w+\}');
          expect(
            pattern.allMatches(arb[key] as String).map((m) => m[0]).toSet(),
            pattern.allMatches(zh[key] as String).map((m) => m[0]).toSet(),
            reason: '$lang:$key',
          );
        }
      }
    },
  );

  test(
    'rate projection ignores invalid or unsupported entries and binary doubles',
    () {
      final data = ratesData();
      data['rates'] = [
        ...data['rates'] as List,
        null,
        {'currency': 'EUR', 'twdPerUnit': '1', 'effectiveAt': effectiveAt},
        {'currency': 'USD', 'twdPerUnit': '0', 'effectiveAt': effectiveAt},
        {
          'currency': 'JPY',
          'twdPerUnit': 0.123456789,
          'effectiveAt': effectiveAt,
        },
        {'currency': 'USD', 'twdPerUnit': '5', 'effectiveAt': 'invalid'},
      ];
      final rates = ReferenceRates.parse(data);
      expect(rates.rates.keys, ['USD', 'JPY']);
      expect(rates.rates['USD']!.rate, '32.00000001');
      expect(ReferenceRates.parse({'base': 'TWD', 'rates': []}).rates, isEmpty);
      expect(ReferenceRates.parse(null).rates, isEmpty);
    },
  );

  test('public rates preserve JSON decimal tokens and are fetched once per session', () async {
    final adapter = Adapter(
      (_) async => ResponseBody.fromString(
        '{"code":0,"data":{"base":"TWD","rates":[{"currency":"USD","twdPerUnit":32.00000001,"effectiveAt":"$effectiveAt"},{"currency":"JPY","twdPerUnit":1e-6,"effectiveAt":"$effectiveAt"}],"notice":"$notice"}}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );
    final api = apiFor(adapter, MemoryStore());
    final values = await Future.wait([
      api.exchangeRates(),
      api.exchangeRates(),
    ]);
    expect(ReferenceRates.parse(values[0]).rates['USD']!.rate, '32.00000001');
    expect(ReferenceRates.parse(values[0]).rates['JPY']!.rate, '1e-6');
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.path, 'mobile/catalog/exchange-rates');
    expect(adapter.requests.single.headers['Authorization'], isNull);
    await api.exchangeRates();
    expect(adapter.requests, hasLength(1));
  });

  test(
    'catalog locale preserves filters and never changes transaction payloads',
    () async {
      final adapter = Adapter((_) async => response(200, {}));
      final api = apiFor(adapter, MemoryStore())
        ..accessToken = 'test'
        ..customer = {'id': 'owner'};
      api.contentLocale = 'en';
      await api.publicGet('products?brandId=a&brandId=b&q=figure');
      final query = Uri.parse(adapter.requests.last.path).queryParametersAll;
      expect(query['locale'], ['en']);
      expect(query['brandId'], ['a', 'b']);
      api.contentLocale = 'ja';
      await api.request('GET', 'catalog/products/p1');
      expect(
        Uri.parse(adapter.requests.last.path).queryParameters['locale'],
        'ja',
      );
      await api.request('GET', 'browsing');
      expect(
        Uri.parse(adapter.requests.last.path).queryParameters['locale'],
        'ja',
      );
      await api.request('POST', 'checkout', body: {'expectedTotalTwd': 395});
      expect(adapter.requests.last.path, 'mobile/customer/checkout');
      expect(adapter.requests.last.data, {'expectedTotalTwd': 395});
      api.contentLocale = 'zh-Hant';
      await api.publicGet('products');
      expect(adapter.requests.last.path, 'catalog/products');
    },
  );

  testWidgets(
    'settings switch all UI immediately and persist across app restart',
    (tester) async {
      final store = MemoryStore();
      final adapter = Adapter((r) async {
        if (r.path == 'mobile/catalog/exchange-rates') {
          return response(200, ratesData());
        }
        return response(200, {
          'items': [],
          'page': 1,
          'pageSize': 20,
          'total': 0,
        });
      });
      final api = apiFor(adapter, store);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiProvider.overrideWith((_) => api)],
          child: const ShopApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('會員').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(find.text('Account'), findsWidgets);
      expect(find.text('Language'), findsOneWidget);
      expect(await store.read('display_language'), 'en');
      expect(api.contentLocale, 'en');
      final currency = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.tap(currency);
      await tester.pumpAndSettle();
      await tester.tap(find.text('USD').last);
      await tester.pumpAndSettle();
      expect(await store.read('reference_currency'), 'USD');
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('日本語').last);
      await tester.pumpAndSettle();
      expect(find.text('言語'), findsOneWidget);
      expect(api.contentLocale, 'ja');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final restartedApi = apiFor(adapter, store);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiProvider.overrideWith((_) => restartedApi)],
          child: const ShopApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(restartedApi.contentLocale, 'ja');
      final restored = LocaleSettings(store);
      await restored.restore();
      expect(restored.currency, 'USD');
      expect(restored.language, 'ja');
      expect(
        adapter.requests.where(
          (r) => r.path == 'mobile/catalog/exchange-rates',
        ),
        hasLength(2),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'system preference follows platform changes and unsupported languages use Hant',
    (tester) async {
      final api = apiFor(
        Adapter((r) async => response(200, {'items': [], 'total': 0})),
        MemoryStore(),
      );
      tester.binding.platformDispatcher.localeTestValue = const Locale(
        'ja',
        'JP',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiProvider.overrideWith((_) => api)],
          child: const ShopApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(api.contentLocale, 'ja');
      tester.binding.platformDispatcher.localeTestValue = const Locale(
        'en',
        'GB',
      );
      await tester.pumpAndSettle();
      expect(api.contentLocale, 'en');
      tester.binding.platformDispatcher.localeTestValue = const Locale('fr');
      await tester.pumpAndSettle();
      expect(api.contentLocale, 'zh-Hant');
      expect(
        Localizations.localeOf(tester.element(find.byType(NavigationBar))),
        traditionalChinese,
      );
    },
  );

  testWidgets(
    'fallback notice is per displayed field, handles malformed metadata and empty fields',
    (tester) async {
      Future<void> show(
        Map<String, dynamic> data, {
        Locale locale = const Locale('en'),
      }) async {
        await tester.pumpWidget(
          localized(
            TranslationNotice(
              data: data,
              fields: const ['title', 'description', 'specNote'],
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
      }

      final data = <String, dynamic>{
        'title': 'Translated title',
        'description': '原文',
        'contentLocale': 'zh-Hant',
        'translatedFields': ['title', 7],
        'specs': {'specNote': ''},
      };
      await show(data);
      expect(
        find.textContaining('Traditional Chinese is shown below'),
        findsOneWidget,
      );
      await show({
        ...data,
        'translatedFields': ['title', 'description'],
      });
      expect(find.byType(Text), findsNothing);
      await show({
        ...data,
        'translatedFields': 'bad',
      }, locale: const Locale('ja'));
      expect(find.textContaining('以下は繁体字中国語です'), findsOneWidget);
      await show(data, locale: traditionalChinese);
      expect(find.byType(Text), findsNothing);
      await tester.pumpWidget(localized(const UiText('未翻譯的鍵')));
      await tester.pumpAndSettle();
      expect(find.text('未翻譯的鍵'), findsOneWidget);
    },
  );

  testWidgets(
    'localized UI preserves authoritative content and model notices',
    (tester) async {
      final model = PublicModel.fromJson({
        'notices': ['登入', '現貨'],
        'sourceType': 'OFFICIAL',
        'attribution': '最新',
      })!;
      await tester.pumpWidget(
        localized(
          Column(
            children: [
              ModelNotices(model: model),
              ProductSpecs(
                product: {
                  'brand': '最新',
                  'specs': {'specNote': '登入', 'productType': 'ACTION_FIGURE'},
                },
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('登入'), findsNWidgets(2));
      expect(find.text('現貨'), findsOneWidget);
      expect(find.text('最新'), findsOneWidget);
      expect(find.text('Attribution: 最新'), findsOneWidget);
      expect(find.text('Action figure'), findsOneWidget);
      expect(find.text('Source: Provided by manufacturer'), findsOneWidget);
    },
  );

  testWidgets(
    'currency selector and amounts stay hidden for empty, failed or unavailable rates',
    (tester) async {
      for (final data in [
        null,
        {'base': 'TWD', 'rates': [], 'notice': notice},
      ]) {
        final store = MemoryStore();
        await store.write('reference_currency', 'USD');
        final api = apiFor(
          Adapter((_) async => response(data == null ? 503 : 200, data)),
          store,
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [apiProvider.overrideWith((_) => api)],
            child: localized(
              const Column(
                children: [
                  DisplaySettings(),
                  ReferenceAmount(395),
                  ReferenceNotice(),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
        expect(find.text('Reference currency'), findsNothing);
        expect(find.textContaining(r'US$'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'only returned currencies are selectable, with localized reference and verbatim API notice',
    (tester) async {
      final api = apiFor(
        Adapter((_) async => response(200, ratesData(yen: false))),
        MemoryStore(),
      );
      final settings = LocaleSettings(api.store);
      await settings.setCurrency('USD');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiProvider.overrideWith((_) => api),
            localeSettingsProvider.overrideWith((_) => settings),
          ],
          child: localized(
            const Column(
              children: [
                DisplaySettings(),
                ReferenceAmount(395),
                ReferenceNotice(),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(r'Approx. US$12.34'), findsOneWidget);
      expect(
        find.text(notice.replaceAll('{生效時間}', effectiveAt)),
        findsOneWidget,
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
      await tester.pumpAndSettle();
      expect(find.text('TWD'), findsWidgets);
      expect(find.text('USD'), findsWidgets);
      expect(find.text('JPY'), findsNothing);
    },
  );
  for (final language in ['en', 'ja']) {
    testWidgets(
      '$language catalog, detail, cart and checkout keep TWD authoritative',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = MemoryStore();
        await store.write('display_language', language);
        await store.write('reference_currency', 'USD');
        final product = <String, dynamic>{
          'id': 'p1',
          'title': 'Figure title',
          'brand': '品牌甲',
          'category': '模型',
          'description': '商品原文',
          'availability': 'IN_STOCK',
          'minPriceTwd': 395,
          'contentLocale': 'zh-Hant',
          'translatedFields': ['title'],
          'skus': [
            {'id': 's1', 'label': '標準款', 'priceTwd': 395, 'available': true},
          ],
        };
        final line = {
          'skuId': 's1',
          'title': '最新',
          'label': '標準款',
          'quantity': 1,
          'unitPriceTwd': 395,
          'lineTotalTwd': 395,
        };
        final adapter = Adapter((r) async {
          final path = Uri.parse(r.path).path;
          if (path == 'mobile/catalog/exchange-rates') {
            return response(200, ratesData());
          }
          if (path == 'catalog/products') {
            return response(200, {
              'items': [product],
              'total': 1,
              'page': 1,
              'pageSize': 20,
            });
          }
          if (path == 'catalog/products/p1') return response(200, product);
          if (path == 'mobile/customer/cart') {
            return response(200, {
              'items': [line],
              'preorders': [],
              'version': 4,
              'totalTwd': 395,
              'subtotalTwd': 395,
              'checkoutReady': true,
            });
          }
          if (path == 'mobile/customer/addresses') {
            return response(200, [
              {
                'id': 'a1',
                'version': 2,
                'recipientName': '測試收件人',
                'phone': '0912345678',
                'postalCode': '100',
                'city': '台北市',
                'district': '中正區',
                'street': '測試路',
              },
            ]);
          }
          if (path == 'mobile/customer/checkout/quote') {
            return response(200, {
              'cartVersion': 4,
              'ready': true,
              'totalTwd': 395,
              'subtotalTwd': 395,
              'shippingTwd': 0,
              'payNowTwd': 395,
              'methods': [],
              'shipments': [],
              'groups': [
                {
                  'kind': 'STOCK',
                  'title': '現貨',
                  'lines': [line],
                  'totalTwd': 395,
                },
              ],
            });
          }
          if (path == 'mobile/customer/favorites/ids') {
            return response(200, {'productIds': []});
          }
          if (path == 'mobile/customer/personalization') {
            return response(200, {'enabled': false});
          }
          // Reject this fixture's submit after capturing the real checkout body.
          if (path == 'mobile/customer/checkout' && r.method == 'POST') {
            return response(400, null);
          }
          return response(200, []);
        });
        final api = apiFor(adapter, store)
          ..accessToken = 'test'
          ..customer = {'id': 'owner'};
        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiProvider.overrideWith((_) => api)],
            child: const ShopApp(),
          ),
        );
        await tester.pumpAndSettle();
        final reference = language == 'en' ? r'Approx. US$12.34' : r'約US$12.34';
        expect(find.text(reference), findsOneWidget);
        expect(
          find.textContaining(
            language == 'en'
                ? 'Traditional Chinese is shown below'
                : '以下は繁体字中国語です',
          ),
          findsOneWidget,
        );
        expect(
          Uri.parse(
            adapter.requests
                .firstWhere((r) => Uri.parse(r.path).path == 'catalog/products')
                .path,
          ).queryParameters['locale'],
          language,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ShopApp)),
        );
        final router = container.read(routerProvider);
        router.go('/products/p1');
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(reference),
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        expect(find.text(r'NT$ 395'), findsOneWidget);
        expect(
          find.text(notice.replaceAll('{生效時間}', effectiveAt)),
          findsOneWidget,
        );
        router.go('/cart');
        await tester.pumpAndSettle();
        expect(find.text(reference), findsWidgets);
        expect(find.text('最新'), findsOneWidget);
        expect(
          find.text(notice.replaceAll('{生效時間}', effectiveAt)),
          findsOneWidget,
        );
        router.go('/checkout/stock');
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(NavigationBar));
        final summary = ui(context, '金額確認');
        await tester.scrollUntilVisible(
          find.text(summary),
          300,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text(reference), findsWidgets);
        expect(
          find.text(notice.replaceAll('{生效時間}', effectiveAt)),
          findsOneWidget,
        );
        final submit = find.text(ui(context, '建立訂單'));
        await tester.scrollUntilVisible(
          submit,
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.tap(submit);
        await tester.pumpAndSettle();
        final posted =
            adapter.requests
                    .singleWhere(
                      (r) =>
                          r.method == 'POST' &&
                          r.path == 'mobile/customer/checkout',
                    )
                    .data
                as Map;
        expect(posted['expectedTotalTwd'], 395);
        expect(
          posted.keys,
          containsAll(['requestId', 'cartVersion', 'addressVersion']),
        );
        expect(
          posted.keys.any(
            (k) => RegExp(
              'currency|exchangeRate|twdPerUnit|usd|jpy',
              caseSensitive: false,
            ).hasMatch(k.toString()),
          ),
          isFalse,
        );
        expect(
          adapter.requests.where(
            (r) => r.path == 'mobile/catalog/exchange-rates',
          ),
          hasLength(1),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
