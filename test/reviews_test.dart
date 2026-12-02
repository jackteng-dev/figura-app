import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/reviews.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, response;
import 'engagement_test.dart' as widgets;
import 'promotions_test.dart' show tall;
import 'support_test.dart' show mount, tap, uuid;

const editor = '/account/reviews/products/p1';
Json review({int version = 3, String status = 'APPROVED'}) => {
  'id': 'r1',
  'productId': 'p1',
  'rating': 4,
  'title': '收藏心得',
  'body': '細節很完整，整體造型非常喜歡。',
  'status': status,
  'version': version,
  'displayName': '王小明',
  'purchased': true,
  'helpfulCount': 2,
  'isDemo': true,
  'demoLabel': '伺服器示範標示',
  'replyBody': '謝謝分享',
  'images': <Json>[],
};
Json product({bool ai = false, Json? summary}) => {
  'id': 'p1',
  'title': '收藏模型',
  'brand': '品牌',
  'category': '模型',
  'description': '',
  'skus': <Json>[],
  'contentOrigin': ai ? 'AI_CONCEPT' : 'REAL',
  'ratingSummary': summary ?? {'average': 0, 'total': 0, 'stars': {}},
};

Adapter fixture(Future<ResponseBody?> Function(RequestOptions) handle) =>
    Adapter((r) async {
      final result = await handle(r);
      if (result != null) return result;
      if (r.path == 'catalog/products/p1') return response(200, product());
      if (r.path == 'mobile/customer/reviews') return response(200, []);
      if (r.path == 'mobile/customer/me') return response(200, {});
      if (r.path.endsWith('/notifications/unread-count')) {
        return response(200, {'unread': 0});
      }
      if (r.path.endsWith('/image') ||
          r.path.contains('/reviews?') ||
          r.path.endsWith('/recommendations')) {
        return response(200, []);
      }
      if (r.path == 'mobile/customer/personalization') {
        return response(200, {'enabled': false});
      }
      if (r.path == 'mobile/customer/favorites/ids') {
        return response(200, {'productIds': []});
      }
      if (r.path == 'mobile/customer/product-alerts') return response(200, []);
      throw StateError('Unexpected ${r.method} ${r.path}');
    });
List<RequestOptions> mutations(Adapter a) =>
    a.requests.where((r) => r.method != 'GET').toList();
Future<void> fill(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, '評價標題（選填）'),
    '新的心得',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, '評價內容'),
    '這是超過十個字的商品使用心得。',
  );
}

Future<void> publicReviews(
  WidgetTester tester,
  Adapter a, {
  Json? data,
  bool signedIn = true,
}) => widgets.mount(
  tester,
  a,
  ListView(children: [ProductReviews(product: data ?? product())]),
  signedIn: signedIn,
);

void main() {
  test(
    'rating summary parses numeric stars and never displays zero as a rating',
    () {
      expect(RatingSummary({}).label, '尚無評價');
      final summary = RatingSummary({
        'average': 4.5,
        'total': 2,
        'stars': {'4': 1, '5': 1},
      });
      expect(summary.label, '4.5 / 5（2 則評價）');
      expect(summary.stars, {1: 0, 2: 0, 3: 0, 4: 1, 5: 1});
    },
  );

  test(
    'public and own projections parse independently; Unicode names stay masked',
    () {
      final public = CustomerReview(
        review()
          ..remove('productId')
          ..remove('status'),
      );
      expect(public.displayName, '王**');
      expect(public.demoLabel, '伺服器示範標示');
      expect(public.helpfulCount, 2);
      expect(public.stateLabel, '已公開');
      final own = CustomerReview({
        'id': 'r1',
        'productId': 'p1',
        'rating': 5,
        'version': 1,
        'status': 'PENDING',
        'title': '',
        'body': '本人內容',
        'images': [
          {
            'position': 2,
            'width': 30,
            'height': 40,
            'url': '/api/mobile/customer/reviews/r1/images/2',
          },
        ],
      });
      expect(own.productId, 'p1');
      expect(own.images.single['position'], 2);
      expect(own.stateLabel, '審核中');
      expect(own.displayName, '*');
      expect(reviewDisplayName('𠮷小明同學'), '𠮷***');
      expect(reviewDisplayName('王**'), '王**');
      expect(reviewDisplayName(null), '*');
      expect(reviewDisplayName('  '), '*');
      expect(reviewDisplayName('王'), '王');
      expect(canReviewProduct({'contentOrigin': 'AI_CONCEPT'}), false);
    },
  );

  testWidgets('empty public gate is neutral and never renders 0 stars', (
    tester,
  ) async {
    final a = fixture((_) async => null);
    await publicReviews(tester, a, signedIn: false);
    expect(find.text('尚無評價'), findsOneWidget);
    expect(find.text(reviewsUnavailable), findsOneWidget);
    expect(find.textContaining('0 星'), findsNothing);
    expect(find.textContaining('0.0 / 5'), findsNothing);
    expect(
      a.requests.every(
        (r) =>
            r.path.startsWith('catalog/') && r.headers['Authorization'] == null,
      ),
      true,
    );
  });

  testWidgets(
    'approved review shows masked name, server demo label and merchant reply only',
    (tester) async {
      final a = fixture(
        (r) async => r.path.contains('/reviews?')
            ? response(200, [
                {
                  ...review(),
                  'customerId': 'private-id',
                  'email': 'private@example.test',
                  'replyBy': 'private-staff',
                  'images': [
                    {
                      'position': 0,
                      'url': 'https://untrusted.example/image',
                      'width': 10,
                      'height': 10,
                    },
                  ],
                },
              ])
            : null,
      );
      await publicReviews(
        tester,
        a,
        data: product(
          summary: {
            'average': 4,
            'total': 1,
            'stars': {'4': 1},
          },
        ),
        signedIn: false,
      );
      expect(find.text('4.0 / 5（1 則評價）'), findsOneWidget);
      expect(find.text('4 星：1 則'), findsOneWidget);
      expect(find.text('4 星 · 王**'), findsOneWidget);
      expect(find.text('伺服器示範標示'), findsOneWidget);
      expect(find.text('商家回覆'), findsOneWidget);
      expect(find.text('已購買'), findsOneWidget);
      expect(find.textContaining('private'), findsNothing);
      expect(find.text('王小明'), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      final source = image.image as NetworkImage;
      expect(
        source.url,
        'https://shop.example/figura/api/catalog/reviews/r1/images/0',
      );
      expect(source.headers, isNull);
      expect(find.text('有幫助'), findsNothing);
    },
  );

  testWidgets(
    'helpful and withdrawal use Bearer, exact DTO and refreshed version',
    (tester) async {
      var version = 3;
      final a = fixture((r) async {
        if (r.path.contains('/reviews?')) {
          return response(200, [review(version: version)]);
        }
        if (r.path.endsWith('/vote')) {
          version++;
          return response(200, {});
        }
        return null;
      });
      await publicReviews(tester, a);
      await tap(tester, '有幫助');
      await tap(tester, '撤回有幫助');
      final writes = mutations(a);
      expect(
        writes.map((r) => r.path),
        everyElement('mobile/customer/reviews/r1/vote'),
      );
      expect(
        writes.map((r) => r.headers['Authorization']),
        everyElement('Bearer test-access'),
      );
      expect(object(writes.first.data)..remove('requestId'), {
        'expectedVersion': 3,
        'helpful': true,
      });
      expect(object(writes.last.data)..remove('requestId'), {
        'expectedVersion': 4,
        'helpful': false,
      });
      for (final r in writes) {
        expect(r.data['requestId'], uuid);
        expect(r.method, 'PUT');
      }
    },
  );

  testWidgets('report sends only reason note version and original requestId', (
    tester,
  ) async {
    final a = fixture((r) async {
      if (r.path.contains('/reviews?')) return response(200, [review()]);
      if (r.path.endsWith('/reports')) return response(200, {});
      return null;
    });
    await publicReviews(tester, a);
    await tap(tester, '檢舉');
    await tester.enterText(
      find.widgetWithText(TextField, '補充說明（選填）'),
      ' 補充內容 ',
    );
    await tap(tester, '送出檢舉');
    final r = mutations(a).single;
    expect(r.method, 'POST');
    expect(r.path, 'mobile/customer/reviews/r1/reports');
    expect(r.data['requestId'], uuid);
    expect(object(r.data)..remove('requestId'), {
      'expectedVersion': 3,
      'reason': 'SPAM',
      'note': '補充內容',
    });
  });

  testWidgets(
    'AI concept detail and direct editor never expose a review form',
    (tester) async {
      final a = fixture(
        (r) async => r.path == 'catalog/products/p1'
            ? response(200, product(ai: true))
            : null,
      );
      await mount(tester, a, editor);
      expect(find.text('概念展示商品不開放評價'), findsOneWidget);
      expect(find.byType(ReviewForm), findsNothing);
      expect(mutations(a), isEmpty);
      await publicReviews(tester, a, data: product(ai: true));
      expect(find.text('撰寫／編輯我的評價'), findsNothing);
      expect(a.requests.where((r) => r.path.contains('/reviews?')), isEmpty);
    },
  );

  for (final existing in [false, true]) {
    testWidgets(
      '${existing ? 'edit' : 'create'} review validates and sends strict versioned text body',
      (tester) async {
        Json? own = existing ? review() : null;
        final a = fixture((r) async {
          if (r.path == 'mobile/customer/reviews') {
            return response(200, [?own]);
          }
          if (r.method == 'PUT') {
            own = {...review(version: 4, status: 'PENDING'), ...object(r.data)};
            return response(200, {});
          }
          return null;
        });
        await mount(tester, a, editor);
        await tall(tester);
        if (!existing) {
          await tap(tester, '送出評價');
          expect(find.text('評價內容須為 10–2000 字'), findsOneWidget);
          expect(mutations(a), isEmpty);
        }
        await fill(tester);
        await tap(tester, '送出評價');
        final r = mutations(a).single;
        expect(r.path, 'mobile/customer/reviews/products/p1');
        expect(r.headers['Authorization'], 'Bearer test-access');
        expect(r.data['requestId'], uuid);
        expect(object(r.data)..remove('requestId'), {
          'expectedVersion': existing ? 3 : 0,
          'rating': existing ? 4 : 5,
          'title': '新的心得',
          'body': '這是超過十個字的商品使用心得。',
        });
        expect(find.text('審核中'), findsOneWidget);
      },
    );
  }

  testWidgets('write 404 replaces editor with neutral unavailable state', (
    tester,
  ) async {
    final a = fixture(
      (r) async => r.method == 'PUT' ? response(404, null) : null,
    );
    await mount(tester, a, editor);
    await tall(tester);
    await fill(tester);
    await tap(tester, '送出評價');
    expect(find.text(reviewsUnavailable), findsOneWidget);
    expect(find.text('送出評價'), findsNothing);
  });

  testWidgets('409 reloads own version and never automatically resends', (
    tester,
  ) async {
    var version = 3;
    final a = fixture((r) async {
      if (r.path == 'mobile/customer/reviews') {
        return response(200, [review(version: version)]);
      }
      if (r.method == 'PUT') {
        version = 7;
        return response(409, null);
      }
      return null;
    });
    await mount(tester, a, editor);
    await tall(tester);
    await fill(tester);
    await tap(tester, '送出評價');
    expect(mutations(a), hasLength(1));
    await tap(tester, '送出評價');
    expect(mutations(a).last.data['expectedVersion'], 7);
  });

  testWidgets('delete sends command and tombstone prevents recreation', (
    tester,
  ) async {
    var status = 'APPROVED';
    final a = fixture((r) async {
      if (r.path == 'mobile/customer/reviews') {
        return response(200, [review(status: status)]);
      }
      if (r.method == 'DELETE') {
        status = 'DELETED';
        return response(200, {});
      }
      return null;
    });
    await mount(tester, a, editor);
    await tall(tester);
    await tap(tester, '刪除評價');
    await tap(tester, '確認刪除');
    final r = mutations(a).single;
    expect(r.path, 'mobile/customer/reviews/r1');
    expect(object(r.data)..remove('requestId'), {'expectedVersion': 3});
    expect(r.data['requestId'], uuid);
    expect(find.text('評價已刪除，不能復原或重新建立'), findsOneWidget);
    expect(find.byType(ReviewForm), findsNothing);
  });

  testWidgets(
    'unknown review write survives rebuild and only explicit retry reuses exact body',
    (tester) async {
      final store = MemoryStore();
      var fail = true;
      final a = fixture(
        (r) async => r.method == 'PUT' ? response(fail ? 503 : 200, {}) : null,
      );
      final first = await mount(tester, a, editor, store: store);
      await tall(tester);
      await fill(tester);
      await tap(tester, '送出評價');
      final original = object(mutations(a).single.data);
      expect(first.writes.pending!.body, original);
      expect(
        object(jsonDecode((await store.read('pending_owner'))!))['body'],
        original,
      );
      final next = await mount(tester, a, editor, store: store);
      expect(next.writes.pending!.body, original);
      expect(mutations(a), hasLength(1));
      fail = false;
      await tap(tester, '以原編號核對／重試');
      expect(mutations(a).last.data, original);
      expect(next.writes.pending, isNull);
    },
  );

  testWidgets('ACK then failed read only retries GET', (tester) async {
    var ack = false;
    var fail = true;
    final a = fixture((r) async {
      if (r.method == 'PUT') {
        ack = true;
        return response(200, {});
      }
      if (r.path == 'mobile/customer/reviews' && ack && fail) {
        return response(503, null);
      }
      return null;
    });
    final session = await mount(tester, a, editor);
    await tall(tester);
    await fill(tester);
    await tap(tester, '送出評價');
    expect(session.writes.pending, isNull);
    expect(find.text('重新讀取'), findsOneWidget);
    fail = false;
    await tap(tester, '重新讀取');
    expect(mutations(a), hasLength(1));
  });

  testWidgets('my reviews shows own states and links to editing', (
    tester,
  ) async {
    final a = fixture(
      (r) async => r.path == 'mobile/customer/reviews'
          ? response(200, [review(status: 'REJECTED')])
          : null,
    );
    await mount(tester, a, '/account/reviews');
    expect(find.text('未通過審核'), findsOneWidget);
    await tap(tester, '編輯／刪除評價');
    expect(find.byType(ReviewForm), findsOneWidget);
  });
}
