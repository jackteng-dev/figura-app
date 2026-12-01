import 'package:figura/core/api.dart';
import 'package:figura/core/models.dart';
import 'package:figura/core/providers.dart';
import 'package:figura/core/storage.dart';
import 'package:figura/features/catalog.dart';
import 'package:figura/features/catalog_gallery.dart';
import 'package:figura/features/catalog_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' show Adapter, apiFor, response;

const notice = '3D 模型僅供參考，實際商品以實物為準';
const aiNotice = '此 3D 模型由 AI 生成，為示意用途，不代表實際商品結構或細節';
Json modelJson({bool ar = true}) => {
  'id': 'm1',
  'url': '/api/catalog/products/p1/model/m1',
  'sizeBytes': 1572864,
  'aiGenerated': true,
  'sourceType': 'AI_GENERATED',
  'attribution': '<b>作者</b>',
  'licenseName': 'CC BY 4.0',
  'licenseUrl': 'https://example.com/license',
  'arEnabled': ar,
  'notices': [notice, aiNotice, '  <script>原文</script>\n保留空白  '],
};

Future<void> mount(
  WidgetTester tester, {
  dynamic model,
  ProductModelViewerBuilder? builder,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final api = apiFor(
    Adapter((request) async {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], isNull);
      if (request.path == 'catalog/products/p1') {
        return response(200, {
          'id': 'p1',
          'title': '模型測試商品',
          'brand': '品牌',
          'category': '模型',
          'description': '商品說明',
          'skus': <Json>[],
          'model': model,
        });
      }
      expect(
        request.path,
        anyOf(
          'catalog/products/p1/image',
          'catalog/products/p1/reviews?page=1',
          'catalog/products/p1/recommendations',
        ),
      );
      return response(200, []);
    }),
    MemoryStore(),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiProvider.overrideWith((_) => api),
        productModelViewerProvider.overrideWithValue(
          builder ??
              (
                context, {
                required src,
                required title,
                required arEnabled,
                required onError,
                required onLoad,
                required onProgress,
              }) {
                onLoad();
                return const Text('fake viewer');
              },
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: ProductScreen(id: 'p1')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'optional model parsing tolerates missing, null and non-object values',
    () {
      expect(PublicModel.fromJson(<String, dynamic>{}['model']), isNull);
      for (final value in [null, 'unknown', 5, [], false]) {
        expect(PublicModel.fromJson(value), isNull);
      }
      final model = PublicModel.fromJson({})!;
      expect(model.id, isEmpty);
      expect(model.notices, isEmpty);
      expect(model.arEnabled, isFalse);
    },
  );

  test('full projection preserves all public fields and notices verbatim', () {
    final json = modelJson();
    final model = PublicModel.fromJson(json)!;
    expect(model.id, 'm1');
    expect(model.url, json['url']);
    expect(model.sizeBytes, 1572864);
    expect(model.aiGenerated, isTrue);
    expect(model.sourceType, 'AI_GENERATED');
    expect(model.attribution, '<b>作者</b>');
    expect(model.licenseName, 'CC BY 4.0');
    expect(model.licenseUrl, json['licenseUrl']);
    expect(model.arEnabled, isTrue);
    expect(model.notices, json['notices']);
  });

  test('unknown and malformed fields do not break model parsing', () {
    final model = PublicModel.fromJson({
      ...modelJson(),
      'futureField': {'unknown': true},
      'sourceType': 'FUTURE_SOURCE',
      'sizeBytes': 'large',
      'licenseUrl': [],
      'arEnabled': 'true',
      'aiGenerated': 1,
      'attribution': {},
      'notices': [notice, 2, null],
    })!;
    expect(model.sourceType, 'FUTURE_SOURCE');
    expect(model.sizeBytes, isNull);
    expect(model.licenseUrl, isEmpty);
    expect(model.attribution, isEmpty);
    expect(model.arEnabled, isFalse);
    expect(model.aiGenerated, isFalse);
    expect(model.notices, [notice]);
  });

  test(
    'size uses approximate MiB with one decimal and handles absent values',
    () {
      for (final entry in <int?, String>{
        null: '大小待確認',
        -1: '大小待確認',
        0: '約 0.0 MB',
        1048576: '約 1.0 MB',
        1572864: '約 1.5 MB',
        15728640: '約 15.0 MB',
      }.entries) {
        expect(
          PublicModel.fromJson({'sizeBytes': entry.key})!.sizeLabel,
          entry.value,
        );
      }
    },
  );

  test('model URL always uses configured base and encoded mobile path IDs', () {
    final api = ShopApi(
      store: MemoryStore(),
      baseUrl: 'https://configured.example/figura/api/',
    );
    for (final url in [
      '/api/catalog/products/p1/model/m1',
      '/api/mobile/catalog/products/p1/model/m1',
      '/figura/api/mobile/catalog/products/p1/model/m1',
      'https://other.example/api/catalog/products/p1/model/m1?token=ignore',
      'javascript:alert(1)',
      null,
    ]) {
      final model = PublicModel.fromJson({'id': 'm/1?', 'url': url})!;
      expect(
        api.modelUrl('p/1?', model),
        'https://configured.example/figura/api/mobile/catalog/products/p%2F1%3F/model/m%2F1%3F',
      );
    }
  });

  testWidgets('detail hides entry for null or malformed optional model', (
    tester,
  ) async {
    for (final model in [null, 'invalid', []]) {
      await mount(tester, model: model);
      expect(find.byType(ProductGallery), findsOneWidget);
      expect(find.byType(ProductModelSection), findsNothing);
      expect(find.text('商品說明'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail keeps images default, entry below gallery, viewer lazy', (
    tester,
  ) async {
    var calls = 0;
    await mount(
      tester,
      model: modelJson(),
      builder:
          (
            context, {
            required src,
            required title,
            required arEnabled,
            required onError,
            required onLoad,
            required onProgress,
          }) {
            calls++;
            expect(
              src,
              'https://shop.example/figura/api/mobile/catalog/products/p1/model/m1',
            );
            expect(title, '模型測試商品');
            expect(arEnabled, isTrue);
            onLoad();
            return const Text('fake viewer');
          },
    );
    final entry = find.text('3D 檢視（約 1.5 MB）');
    expect(entry, findsOneWidget);
    expect(calls, 0);
    expect(find.text('fake viewer'), findsNothing);
    expect(find.textContaining('尚未提供裝置內'), findsNothing);
    expect(
      tester.getTopLeft(entry).dy,
      greaterThan(tester.getBottomLeft(find.byType(ProductGallery)).dy),
    );
    expect(find.text(notice), findsOneWidget);
    expect(find.text(aiNotice), findsOneWidget);
    expect(find.text('  <script>原文</script>\n保留空白  '), findsOneWidget);
    expect(find.text('來源標示：<b>作者</b>'), findsOneWidget);
    expect(find.text('授權：CC BY 4.0'), findsOneWidget);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('fake viewer'), findsOneWidget);
    expect(find.text(notice), findsOneWidget);
    expect(find.text(aiNotice), findsOneWidget);
    expect(find.text('以 AR 檢視（實際尺寸）'), findsOneWidget);
    expect(find.text('AR 依裝置支援而定，尺寸僅供參考'), findsOneWidget);
    await tester.ensureVisible(find.text('返回商品'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('返回商品'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductGallery), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'injected viewer receives disabled AR and screen hides AR captions',
    (tester) async {
      await mount(
        tester,
        model: modelJson(ar: false),
        builder:
            (
              context, {
              required src,
              required title,
              required arEnabled,
              required onError,
              required onLoad,
              required onProgress,
            }) {
              expect(arEnabled, isFalse);
              onLoad();
              return const Text('fake viewer');
            },
      );
      await tester.tap(find.text('3D 檢視（約 1.5 MB）'));
      await tester.pumpAndSettle();
      expect(find.text('fake viewer'), findsOneWidget);
      expect(find.text('以 AR 檢視（實際尺寸）'), findsNothing);
      expect(find.text('AR 依裝置支援而定，尺寸僅供參考'), findsNothing);
      expect(find.text(notice), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'viewer error callback preserves notices and returns to product',
    (tester) async {
      late VoidCallback fail;
      await mount(
        tester,
        model: modelJson(),
        builder:
            (
              context, {
              required src,
              required title,
              required arEnabled,
              required onError,
              required onLoad,
              required onProgress,
            }) {
              fail = onError;
              onLoad();
              return const Text('fake viewer');
            },
      );
      await tester.tap(find.text('3D 檢視（約 1.5 MB）'));
      await tester.pumpAndSettle();
      fail();
      await tester.pumpAndSettle();
      expect(find.text('此裝置無法顯示 3D 模型'), findsOneWidget);
      expect(find.text('fake viewer'), findsNothing);
      expect(find.text(notice), findsOneWidget);
      await tester.ensureVisible(find.text('返回商品'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('返回商品'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductGallery), findsOneWidget);
      fail(); // A late WebView callback must be harmless after disposal.
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unsupported viewer construction is contained in full screen', (
    tester,
  ) async {
    await mount(
      tester,
      model: modelJson(),
      builder: (
        context, {
        required src,
        required title,
        required arEnabled,
        required onError,
        required onLoad,
        required onProgress,
      }) => throw UnsupportedError('platform'),
    );
    await tester.tap(find.text('3D 檢視（約 1.5 MB）'));
    await tester.pumpAndSettle();
    expect(find.text('此裝置無法顯示 3D 模型'), findsOneWidget);
    expect(find.text(notice), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'license URLs are copyable plain text only for absolute HTTP(S)',
    (tester) async {
      for (final url in [
        'https://example.com/license',
        'http://example.com/license',
        'javascript:alert(1)',
        'data:text/html,<script>alert(1)</script>',
        'file:///secret',
        '//example.com/license',
        '/license',
        'https://user:password@example.com/license',
        'https://',
        'https://example.com/\nlicense',
        '',
      ]) {
        final safe =
            url == 'https://example.com/license' ||
            url == 'http://example.com/license';
        final model = PublicModel.fromJson({
          ...modelJson(),
          'licenseUrl': url,
        })!;
        expect(model.safeLicenseUri != null, safe, reason: url);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: ModelNotices(model: model)),
          ),
        );
        expect(
          find.byType(SelectableText),
          safe ? findsOneWidget : findsNothing,
        );
        expect(find.text('授權：CC BY 4.0'), findsOneWidget);
        expect(find.text(notice), findsOneWidget);
      }
    },
  );
}
