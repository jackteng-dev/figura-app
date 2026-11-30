import 'package:figura/core/api.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/providers.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/catalog.dart';
import 'package:figura/features/catalog_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, apiFor, response;

const aiNotice = 'AI 生成示意圖，非實物攝影；此圖組不代表可操作的 3D 模型。';
const failureNotice = '更多商品圖片暫時無法載入，目前仍可查看主圖。';
Json product() => {
  'id': 'p1',
  'title': '圖庫測試商品',
  'brand': '測試品牌',
  'category': '模型',
  'description': '商品說明仍可閱讀',
  'image': {'id': 'original', 'url': 'https://untrusted.example/main'},
  'skus': <Json>[],
};
List<Json> gallery() => [
  for (final index in [4, 1, 3, 0, 2])
    {
      'id': 'image$index',
      'url': 'https://untrusted.example/image$index',
      'alt': '商品圖片',
      'type': ['MAIN', 'ANGLE', 'FACE', 'DETAIL', 'SCENE'][index],
      'position': index,
      'primary': index == 2,
      'width': 800,
      'height': 800,
    },
];

Finder thumbnail(String purpose, int number) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics && widget.properties.label == '$purpose，第 $number 張',
);

Future<ShopApi> mount(
  WidgetTester tester, {
  List<Json>? images,
  bool fail = false,
  Json? data,
  bool galleryOnly = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final item = data ?? product();
  final adapter = Adapter((request) async {
    expect(request.method, 'GET');
    expect(request.headers['Authorization'], isNull);
    if (request.path == 'catalog/products/p1/image') {
      return response(fail ? 503 : 200, fail ? null : images ?? gallery());
    }
    if (request.path.contains('/reviews?') ||
        request.path.endsWith('/recommendations')) {
      return response(200, []);
    }
    expect(request.path, 'catalog/products/p1');
    return response(200, item);
  });
  final api = apiFor(adapter, MemoryStore());
  if (galleryOnly) api.accessToken = 'must-not-be-attached';
  // Flutter's widget-test HTTP client returns 400 without connecting to the
  // network. Every network image handles that response via its errorBuilder.
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiProvider.overrideWith((_) => api)],
      child: MaterialApp(
        home: Scaffold(
          body: galleryOnly
              ? ProductGallery(product: item)
              : const ProductScreen(id: 'p1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('without primary the first image in position order is selected', (
    tester,
  ) async {
    final images = gallery();
    for (final image in images) {
      image['primary'] = false;
    }
    await mount(tester, images: images);
    expect(find.text('完整主圖　第 1／5 張'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sorts five images by position and initially selects primary', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('臉部特寫　第 3／5 張'), findsOneWidget);
    final expected = ['完整主圖', '另一視角', '臉部特寫', '配件／底座特寫', '情境展示'];
    double previous = -1;
    for (var index = 0; index < expected.length; index++) {
      final finder = thumbnail(expected[index], index + 1);
      expect(finder, findsOneWidget);
      final semantics = tester.widget<Semantics>(finder);
      expect(semantics.properties.selected, index == 2);
      final x = tester.getTopLeft(finder).dx;
      expect(x, greaterThan(previous));
      previous = x;
    }
    final selected = thumbnail('臉部特寫', 3);
    final container = tester.widget<Container>(
      find.descendant(of: selected, matching: find.byType(Container)).first,
    );
    final border = (container.decoration! as BoxDecoration).border! as Border;
    expect(border.top.width, 2);
    expect(border.top.color, isNot(Colors.transparent));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'swiping and tapping a thumbnail update the caption and selection',
    (tester) async {
      await mount(tester);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('配件／底座特寫　第 4／5 張'), findsOneWidget);
      await tester.tap(thumbnail('完整主圖', 1));
      await tester.pumpAndSettle();
      expect(find.text('完整主圖　第 1／5 張'), findsOneWidget);
      expect(
        tester.widget<Semantics>(thumbnail('完整主圖', 1)).properties.selected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'main image opens zoomable fullscreen gallery with swipe and close',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byType(PageView));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsWidgets);
      final dialog = find.byType(Dialog);
      final pages = find.descendant(
        of: dialog,
        matching: find.byType(PageView),
      );
      await tester.drag(pages, const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: dialog, matching: find.text('配件／底座特寫　第 4／5 張')),
        findsOneWidget,
      );
      final viewer = find.byType(InteractiveViewer).hitTestable();
      final transform = tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!;
      final center = tester.getCenter(viewer);
      final left = await tester.createGesture(pointer: 1);
      final right = await tester.createGesture(pointer: 2);
      await left.down(center - const Offset(30, 0));
      await right.down(center + const Offset(30, 0));
      await tester.pump();
      await left.moveTo(center - const Offset(60, 0));
      await right.moveTo(center + const Offset(60, 0));
      await tester.pump();
      await left.moveTo(center - const Offset(90, 0));
      await right.moveTo(center + const Offset(90, 0));
      await tester.pump();
      expect(transform.value.getMaxScaleOnAxis(), greaterThan(1));
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      await tester.tap(find.text('關閉'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('配件／底座特寫　第 4／5 張'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AI alt on any image shows the notice even when not selected', (
    tester,
  ) async {
    final images = gallery();
    images.first['alt'] = 'AI \n 生成情境';
    await mount(tester, images: images);
    expect(find.text('臉部特寫　第 3／5 張'), findsOneWidget);
    expect(find.text(aiNotice), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI concept keeps its chip and notice when gallery fails', (
    tester,
  ) async {
    await mount(
      tester,
      fail: true,
      data: product()..['contentOrigin'] = 'AI_CONCEPT',
    );
    expect(find.text(aiNotice), findsOneWidget);
    expect(find.text('AI 虛構展示商品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'gallery failure falls back to main image and preserves product content',
    (tester) async {
      await mount(tester, fail: true);
      expect(find.byType(ProductImage), findsOneWidget);
      expect(find.text(failureNotice), findsOneWidget);
      expect(find.text('圖庫測試商品'), findsOneWidget);
      expect(find.text('商品說明仍可閱讀'), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      expect(find.byIcon(Icons.toys_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'empty gallery quietly falls back and single image hides thumbnails and count',
    (tester) async {
      await mount(tester, images: []);
      expect(find.byType(ProductImage), findsOneWidget);
      expect(find.text(failureNotice), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      final image = gallery().first..['type'] = 'REAR';
      await mount(tester, images: [image]);
      expect(find.text('已定稿背面'), findsOneWidget);
      expect(find.textContaining('／1 張'), findsNothing);
      expect(thumbnail('已定稿背面', 1), findsNothing);
      expect(find.text(aiNotice), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'image routes use baseUrl and IDs without response URLs or bearer headers',
    (tester) async {
      final api = await mount(tester, galleryOnly: true);
      expect(
        api.galleryImageUrl('p/1', 'i?2'),
        'https://shop.example/figura/api/catalog/products/p%2F1/image/i%3F2',
      );
      expect(api.imageUrl(product()), api.galleryImageUrl('p1', 'original'));
      final images = tester.widgetList<Image>(find.byType(Image));
      expect(images, isNotEmpty);
      for (final image in images) {
        final provider = image.image as NetworkImage;
        expect(
          provider.url,
          startsWith(
            'https://shop.example/figura/api/catalog/products/p1/image/image',
          ),
        );
        expect(provider.url, isNot(contains('untrusted')));
        expect(provider.headers, isNull);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'system back from fullscreen keeps the page the customer viewed',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byType(PageView));
      await tester.pumpAndSettle();
      final dialog = find.byType(Dialog);
      await tester.drag(
        find.descendant(of: dialog, matching: find.byType(PageView)),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      // Android back key / back gesture, not the close button.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('配件／底座特寫　第 4／5 張'), findsOneWidget);
    },
  );

  testWidgets('zooming back out through the controller unlocks swiping', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    final pages = find.descendant(of: dialog, matching: find.byType(PageView));
    final transform = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer).hitTestable())
        .transformationController!;
    // Inertia or animation changes the matrix without interaction callbacks.
    transform.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pump();
    expect(
      tester.widget<PageView>(pages).physics,
      isA<NeverScrollableScrollPhysics>(),
    );
    transform.value = Matrix4.identity();
    await tester.pump();
    expect(tester.widget<PageView>(pages).physics, isNull);
    await tester.drag(pages, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: dialog, matching: find.text('配件／底座特寫　第 4／5 張')),
      findsOneWidget,
    );
  });

  testWidgets('fallback main image with AI alt still shows the AI notice', (
    tester,
  ) async {
    final item = product()..['image'] = {'id': 'original', 'alt': 'AI 生成概念圖'};
    await mount(tester, fail: true, data: item);
    expect(find.byType(ProductImage), findsOneWidget);
    expect(find.text(aiNotice), findsOneWidget);
  });
}
