import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/catalog_search.dart';
import 'package:figura/features/support.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, apiFor, response;
import 'catalog_search_test.dart' as catalog;
import 'support_test.dart' as support;

const assistantPath = '/account/support-ai';
const disclaimer = 'AI 依政策頁整理，內容以政策頁原文為準';
Json answer({bool answered = true}) => {
  'answered': answered,
  'answer': '<b>依政策申請</b>\n請先聯繫客服。',
  'citations': [
    {
      'slug': 'returns',
      'title': '退換貨政策',
      'revision': 3,
      'excerpt': '<p>請保留包裝</p>',
    },
  ],
  'disclaimer': disclaimer,
  'links': {'support': '/shop/support', 'policies': '/shop/pages'},
};

List<RequestOptions> semantics(Adapter adapter) => adapter.requests
    .where((r) => Uri.parse(r.path).path == 'mobile/catalog/semantic-search')
    .toList();
List<RequestOptions> questions(Adapter adapter) => adapter.requests
    .where((r) => r.method == 'POST' && r.path == 'mobile/support/ai/ask')
    .toList();

ResponseBody csrfResponse(String token) {
  final result = response(200, {'token': token});
  result.headers['set-cookie'] = [
    'unrelated-cookie=ignored; Path=/',
    'XSRF-TOKEN=$token; Path=/; Secure; HttpOnly; SameSite=Strict',
  ];
  return result;
}

ResponseBody csrfInvalid() => ResponseBody.fromString(
  jsonEncode({'code': 1, 'errorCode': 'CSRF_INVALID', 'message': '操作驗證失效'}),
  403,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Adapter policyAdapter(Future<ResponseBody> Function(RequestOptions) respond) =>
    Adapter(
      (r) async =>
          r.path == 'auth/csrf' ? csrfResponse('test-csrf') : respond(r),
    );

Future<void> search(WidgetTester tester, String query) async {
  await tester.enterText(find.widgetWithText(TextField, '搜尋商品'), query);
  await tester.tap(find.byTooltip('送出搜尋'));
  await tester.pumpAndSettle();
}

Future<void> ask(WidgetTester tester, [String question = '  如何退貨？  ']) async {
  await tester.enterText(find.widgetWithText(TextFormField, '政策問題'), question);
  await support.tap(tester, '詢問政策助理');
}

void main() {
  for (final reason in ['UNAVAILABLE', 'NOT_INDEXED', 'RATE_LIMITED']) {
    testWidgets('semantic $reason renders keyword note and ordinary tiles', (
      tester,
    ) async {
      final adapter = policyAdapter((r) async {
        if (Uri.parse(r.path).path == 'mobile/catalog/semantic-search') {
          return response(200, {
            'mode': 'KEYWORD',
            'fallbackReason': reason,
            'items': [catalog.product(7)],
          });
        }
        return response(200, catalog.page(1, total: 1));
      });
      await catalog.mount(tester, adapter, const ProductSearch());
      expect(semantics(adapter), isEmpty);
      await search(tester, '  星 & 月  ');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(catalog.query(semantics(adapter).single), {
        'q': '星 & 月',
        'limit': '20',
      });
      expect(find.text('目前以關鍵字搜尋顯示結果'), findsOneWidget);
      expect(find.text('商品 7'), findsOneWidget);
      expect(find.text('NT\$ 1280 起'), findsOneWidget);
      expect(find.text('智慧搜尋（實驗）'), findsOneWidget);
      expect(
        adapter.requests.every((r) => r.headers['Authorization'] == null),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'semantic opt-in waits for query; switching off restores search and sort',
    (tester) async {
      final adapter = policyAdapter(
        (r) async => response(
          200,
          Uri.parse(r.path).path == 'mobile/catalog/semantic-search'
              ? {
                  'mode': 'SEMANTIC',
                  'items': [catalog.product(8)],
                }
              : catalog.page(1, total: 1),
        ),
      );
      await catalog.mount(tester, adapter, const ProductSearch());
      await tester.tap(find.text('最新'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('價格低到高').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(semantics(adapter), isEmpty);
      await search(tester, '星 月');
      expect(find.text('商品 8'), findsOneWidget);
      expect(find.text('目前以關鍵字搜尋顯示結果'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(catalog.query(catalog.searches(adapter).last), {
        'q': '星 月',
        'sort': 'PRICE_ASC',
        'page': '1',
        'pageSize': '20',
      });
      expect(find.text('商品 1'), findsOneWidget);
      expect(semantics(adapter), hasLength(1));
    },
  );

  testWidgets('filters use normal search while semantic switch is on', (
    tester,
  ) async {
    final adapter = policyAdapter((r) async {
      final path = Uri.parse(r.path).path;
      if (path == 'catalog/facets') return response(200, catalog.facets());
      if (path == 'mobile/catalog/semantic-search') {
        return response(200, {
          'mode': 'SEMANTIC',
          'items': [catalog.product(8)],
        });
      }
      return response(200, catalog.page(1, total: 1));
    });
    await catalog.mount(tester, adapter, const ProductSearch());
    await search(tester, '星 月');
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('篩選'));
    await tester.pumpAndSettle();
    await catalog.chip(tester, 'availability', 'IN_STOCK');
    await tester.tap(find.text('套用篩選'));
    await tester.pumpAndSettle();
    expect(find.text('已套用篩選，使用一般搜尋'), findsOneWidget);
    expect(
      catalog.query(catalog.searches(adapter).last)['availability'],
      'IN_STOCK',
    );
    expect(semantics(adapter), hasLength(1));
    expect(find.text('商品 1'), findsOneWidget);
  });

  testWidgets(
    'DISABLED hides switch across navigation; next query stays normal',
    (tester) async {
      final adapter = policyAdapter(
        (r) async => response(
          200,
          Uri.parse(r.path).path == 'mobile/catalog/semantic-search'
              ? {
                  'mode': 'KEYWORD',
                  'fallbackReason': 'DISABLED',
                  'items': [catalog.product(7)],
                }
              : catalog.page(1, total: 1),
        ),
      );
      final session = await support.mount(
        tester,
        adapter,
        '/products',
        signedIn: false,
      );
      await search(tester, '星 月');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('商品 1'), findsOneWidget);
      expect(find.text('商品 7'), findsNothing);
      expect(find.text('智慧搜尋（實驗）'), findsNothing);
      await search(tester, '模型');
      expect(catalog.query(catalog.searches(adapter).last)['q'], '模型');
      session.router.go(assistantPath);
      await tester.pumpAndSettle();
      session.router.go('/products');
      await tester.pumpAndSettle();
      expect(find.text('智慧搜尋（實驗）'), findsNothing);
      await search(tester, '再搜尋');
      expect(semantics(adapter), hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DISABLED restores selected sort, normal pagination and refresh',
    (tester) async {
      final adapter = policyAdapter((r) async {
        if (Uri.parse(r.path).path == 'mobile/catalog/semantic-search') {
          return response(200, {
            'mode': 'KEYWORD',
            'fallbackReason': 'DISABLED',
            'items': [catalog.product(99)],
          });
        }
        return response(
          200,
          catalog.page(int.parse(catalog.query(r)['page']!)),
        );
      });
      await catalog.mount(tester, adapter, const ProductSearch());
      await tester.tap(find.text('最新'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('價格低到高').last);
      await tester.pumpAndSettle();
      await search(tester, '星 月');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('智慧搜尋（實驗）'), findsNothing);
      expect(find.text('商品 99'), findsNothing);
      expect(find.text('共 21 筆'), findsOneWidget);
      expect(catalog.query(catalog.searches(adapter).last), {
        'q': '星 月',
        'sort': 'PRICE_ASC',
        'page': '1',
        'pageSize': '20',
      });
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .onChanged,
        isNotNull,
      );
      final beforeRefresh = catalog.searches(adapter).length;
      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(catalog.searches(adapter), hasLength(beforeRefresh + 1));
      expect(
        catalog.query(catalog.searches(adapter).last)['sort'],
        'PRICE_ASC',
      );
      expect(catalog.query(catalog.searches(adapter).last)['page'], '1');
      await catalog.reachSecondPage(tester, adapter);
      await tester.pumpAndSettle();
      expect(catalog.query(catalog.searches(adapter).last), {
        'q': '星 月',
        'sort': 'PRICE_ASC',
        'page': '2',
        'pageSize': '20',
      });
      expect(semantics(adapter), hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('late semantic response cannot replace restored normal results', (
    tester,
  ) async {
    final pending = Completer<ResponseBody>();
    final adapter = policyAdapter(
      (r) async => Uri.parse(r.path).path == 'mobile/catalog/semantic-search'
          ? pending.future
          : response(200, catalog.page(1, total: 1)),
    );
    await catalog.mount(tester, adapter, const ProductSearch());
    await search(tester, '星 月');
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    pending.complete(
      response(200, {
        'mode': 'SEMANTIC',
        'items': [catalog.product(8)],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('商品 1'), findsOneWidget);
    expect(find.text('商品 8'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'guest answer and citations are plain text; citation opens existing policy',
    (tester) async {
      final store = MemoryStore();
      final adapter = policyAdapter((r) async {
        if (r.path == 'site-pages/returns') {
          return response(200, {
            'title': '退換貨政策',
            'published': true,
            'body': '目前政策原文',
          });
        }
        return response(200, answer());
      });
      await support.mount(
        tester,
        adapter,
        assistantPath,
        signedIn: false,
        store: store,
      );
      expect(find.byType(PolicyAssistantScreen), findsOneWidget);
      await ask(tester);
      expect(object(questions(adapter).single.data), {'question': '如何退貨？'});
      expect(
        questions(adapter).single.receiveTimeout,
        const Duration(seconds: 40),
      );
      expect(find.text('<b>依政策申請</b>\n請先聯繫客服。'), findsOneWidget);
      expect(find.text('退換貨政策'), findsOneWidget);
      expect(find.text('版本：3'), findsOneWidget);
      expect(find.text('<p>請保留包裝</p>'), findsOneWidget);
      await tester.ensureVisible(find.text(disclaimer));
      expect(find.text(disclaimer), findsOneWidget);
      await support.tap(tester, '退換貨政策');
      expect(find.byType(SitePageScreen), findsOneWidget);
      expect(find.text('目前政策原文'), findsOneWidget);
      expect(
        adapter.requests.every((r) => r.headers['Authorization'] == null),
        isTrue,
      );
      expect(store.values, isEmpty);
    },
  );

  testWidgets(
    'unanswered hides answer/citations and points to authenticated support',
    (tester) async {
      final adapter = policyAdapter(
        (r) async => response(
          200,
          r.path.startsWith('mobile/customer/support-tickets')
              ? support.paged([])
              : answer(answered: false),
        ),
      );
      await support.mount(tester, adapter, assistantPath);
      await ask(tester);
      expect(find.text('找不到相關政策內容'), findsOneWidget);
      expect(find.text('<b>依政策申請</b>\n請先聯繫客服。'), findsNothing);
      expect(find.text('退換貨政策'), findsNothing);
      expect(find.text(disclaimer), findsOneWidget);
      await support.tap(tester, '前往客服中心');
      expect(find.byType(SupportTicketsScreen), findsOneWidget);
      expect(questions(adapter), hasLength(1));
      expect(
        questions(adapter).single.headers['Authorization'],
        'Bearer test-access',
      );
    },
  );

  testWidgets('429 displays retry-later without automatic repeat or history', (
    tester,
  ) async {
    final store = MemoryStore();
    final adapter = policyAdapter((_) async => response(429, null));
    await support.mount(tester, adapter, assistantPath, store: store);
    final requestsBefore = adapter.requests.length;
    await ask(tester);
    expect(find.text('請稍後再試'), findsOneWidget);
    expect(questions(adapter), hasLength(1));
    expect(adapter.requests.length - requestsBefore, 2);
    expect(store.values, isEmpty);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'question validates trimmed 2–500 code points and submits only question',
    (tester) async {
      final adapter = policyAdapter(
        (_) async => response(200, answer(answered: false)),
      );
      await support.mount(tester, adapter, assistantPath, signedIn: false);
      for (final value in ['', ' ', ' 字 ', 'e${'\u0301' * 500}']) {
        await ask(tester, value);
        expect(find.text('請輸入 2–500 字的問題'), findsOneWidget);
        expect(questions(adapter), isEmpty);
      }
      await ask(tester, ' 字字 ');
      expect(object(questions(adapter).last.data), {'question': '字字'});
      await ask(tester, '字' * 500);
      expect(object(questions(adapter).last.data), {'question': '字' * 500});
      expect(questions(adapter), hasLength(2));
    },
  );

  testWidgets('leaving assistant clears question and answer on next visit', (
    tester,
  ) async {
    final store = MemoryStore();
    final adapter = policyAdapter((_) async => response(200, answer()));
    final session = await support.mount(
      tester,
      adapter,
      assistantPath,
      signedIn: false,
      store: store,
    );
    await ask(tester);
    session.router.go('/account');
    await tester.pumpAndSettle();
    await support.tap(tester, '政策助理（實驗）');
    expect(find.byType(PolicyAssistantScreen), findsOneWidget);
    expect(find.text('<b>依政策申請</b>\n請先聯繫客服。'), findsNothing);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      isEmpty,
    );
    expect(store.values, isEmpty);
    expect(questions(adapter), hasLength(1));
  });

  testWidgets('support center provides policy assistant entry', (tester) async {
    final adapter = policyAdapter(
      (_) async => response(200, support.paged([])),
    );
    await support.mount(tester, adapter, support.root);
    await support.tap(tester, '政策助理（實驗）');
    expect(find.byType(PolicyAssistantScreen), findsOneWidget);
  });

  testWidgets(
    'in-flight question disables duplicate asks and ignores late result after exit',
    (tester) async {
      final pending = Completer<ResponseBody>();
      final adapter = policyAdapter((_) => pending.future);
      final session = await support.mount(
        tester,
        adapter,
        assistantPath,
        signedIn: false,
      );
      await tester.enterText(find.byType(TextFormField), '如何退貨？');
      await tester.tap(find.text('詢問政策助理'));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '詢問政策助理'))
            .onPressed,
        isNull,
      );
      session.router.go('/account');
      await tester.pumpAndSettle();
      pending.complete(response(200, answer()));
      await tester.pumpAndSettle();
      expect(questions(adapter), hasLength(1));
      expect(find.byType(PolicyAssistantScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'policy failures preserve ShopError status/uncertainty without replay',
    () async {
      for (final status in [401, 403, 429, 503]) {
        final adapter = policyAdapter((_) async => response(status, null));
        final api = apiFor(adapter, MemoryStore())
          ..accessToken = 'test-access'
          ..customer = {'id': 'owner'};
        await expectLater(
          api.askPolicy('如何退貨？'),
          throwsA(
            isA<ShopError>()
                .having((e) => e.status, 'status', status)
                .having((e) => e.uncertain, 'uncertain', status >= 500),
          ),
        );
        expect(adapter.requests, hasLength(2));
        expect(questions(adapter), hasLength(1));
        expect(
          questions(adapter).single.headers['Authorization'],
          'Bearer test-access',
        );
      }
    },
  );

  for (final signedIn in [false, true]) {
    test(
      'policy CSRF cookie/token stay in memory; optional Bearer=$signedIn',
      () async {
        final store = MemoryStore();
        final adapter = policyAdapter((_) async => response(200, answer()));
        final api = apiFor(adapter, store);
        if (signedIn) {
          api.accessToken = 'test-access';
          api.customer = {'id': 'owner'};
        }
        await api.askPolicy('如何退貨？');
        await api.askPolicy('如何配送？');
        expect(
          adapter.requests.where((r) => r.path == 'auth/csrf'),
          hasLength(1),
        );
        for (final r in questions(adapter)) {
          expect(r.headers['X-XSRF-TOKEN'], 'test-csrf');
          expect(r.headers['Cookie'], 'XSRF-TOKEN=test-csrf');
          expect(
            r.headers['Authorization'],
            signedIn ? 'Bearer test-access' : null,
          );
        }
        await api.publicPageGet('site-pages');
        expect(adapter.requests.last.headers['Cookie'], isNull);
        expect(adapter.requests.last.headers['X-XSRF-TOKEN'], isNull);
        expect(store.values, isEmpty);
        // A new client cannot restore CSRF credentials from storage.
        await apiFor(adapter, store).askPolicy('如何退貨？');
        expect(
          adapter.requests.where((r) => r.path == 'auth/csrf'),
          hasLength(2),
        );
      },
    );
  }

  for (final rejectTwice in [false, true]) {
    test(
      'explicit CSRF_INVALID refreshes and resends once; rejectTwice=$rejectTwice',
      () async {
        var fetches = 0, asks = 0;
        final adapter = Adapter((r) async {
          if (r.path == 'auth/csrf') return csrfResponse('csrf-${++fetches}');
          asks++;
          return asks == 1 || rejectTwice
              ? csrfInvalid()
              : response(200, answer());
        });
        final store = MemoryStore();
        final api = apiFor(adapter, store)
          ..accessToken = 'test-access'
          ..customer = {'id': 'owner'};
        if (rejectTwice) {
          await expectLater(
            api.askPolicy('如何退貨？'),
            throwsA(
              isA<ShopError>().having(
                (e) => e.errorCode,
                'errorCode',
                'CSRF_INVALID',
              ),
            ),
          );
        } else {
          expect(await api.askPolicy('如何退貨？'), answer());
        }
        expect(fetches, 2);
        expect(asks, 2);
        expect(adapter.requests.map((r) => r.path), [
          'auth/csrf',
          'mobile/support/ai/ask',
          'auth/csrf',
          'mobile/support/ai/ask',
        ]);
        final sent = questions(adapter);
        expect(sent[0].headers['X-XSRF-TOKEN'], 'csrf-1');
        expect(sent[0].headers['Cookie'], 'XSRF-TOKEN=csrf-1');
        expect(sent[1].headers['X-XSRF-TOKEN'], 'csrf-2');
        expect(sent[1].headers['Cookie'], 'XSRF-TOKEN=csrf-2');
        expect(sent[0].data, {'question': '如何退貨？'});
        expect(sent[1].data, sent[0].data);
        expect(
          sent.every((r) => r.headers['Authorization'] == 'Bearer test-access'),
          isTrue,
        );
        expect(store.values, isEmpty);
      },
    );
  }

  test(
    'lost policy response never refreshes CSRF or resends question',
    () async {
      final adapter = policyAdapter(
        (r) async => throw DioException(
          requestOptions: r,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      final api = apiFor(adapter, MemoryStore());
      await expectLater(
        api.askPolicy('如何退貨？'),
        throwsA(isA<ShopError>().having((e) => e.uncertain, 'uncertain', true)),
      );
      expect(adapter.requests, hasLength(2));
      expect(questions(adapter), hasLength(1));
    },
  );

  test('missing or mismatched CSRF cookie prevents asking', () async {
    for (final cookie in [null, 'XSRF-TOKEN=different; Path=/']) {
      final adapter = Adapter((_) async {
        final result = response(200, {'token': 'csrf-token'});
        if (cookie != null) result.headers['set-cookie'] = [cookie];
        return result;
      });
      await expectLater(
        apiFor(adapter, MemoryStore()).askPolicy('如何退貨？'),
        throwsA(isA<ShopError>()),
      );
      expect(adapter.requests, hasLength(1));
      expect(questions(adapter), isEmpty);
    }
  });
}
