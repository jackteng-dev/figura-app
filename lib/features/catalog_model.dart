import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../core/models.dart';
import '../core/providers.dart';
import 'model_error_listener_stub.dart'
    if (dart.library.js_interop) 'model_error_listener_web.dart';

typedef ProductModelViewerBuilder = Widget Function(
  BuildContext context, {
  required String src,
  required String title,
  required bool arEnabled,
  required VoidCallback onError,
});

// Tests inject a fake so they never create a WebView/platform view.
final productModelViewerProvider = Provider<ProductModelViewerBuilder>(
  (_) =>
      (
        context, {
        required src,
        required title,
        required arEnabled,
        required onError,
      }) => _ProductModelViewer(
        src: src,
        title: title,
        arEnabled: arEnabled,
        onError: onError,
      ),
);

class _ProductModelViewer extends StatefulWidget {
  final String src, title;
  final bool arEnabled;
  final VoidCallback onError;
  const _ProductModelViewer({
    required this.src,
    required this.title,
    required this.arEnabled,
    required this.onError,
  });

  @override
  State<_ProductModelViewer> createState() => _ProductModelViewerState();
}

class _ProductModelViewerState extends State<_ProductModelViewer> {
  static int nextId = 0;
  late final String viewerId = 'product-model-${nextId++}';
  VoidCallback? removeErrorListener;

  @override
  void initState() {
    super.initState();
    removeErrorListener = listenForModelError(viewerId, widget.onError);
  }

  @override
  void dispose() {
    removeErrorListener?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb &&
        defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      widget.onError();
      return const SizedBox.shrink();
    }
    return ModelViewer(
      id: viewerId,
      src: widget.src,
      alt: widget.title,
      cameraControls: true,
      autoRotate: false,
      disableZoom: true,
      touchAction: TouchAction.panY,
      ar: widget.arEnabled,
      arModes: const ['scene-viewer', 'webxr', 'quick-look'],
      debugLogging: false,
      // Static markup only: API metadata is never inserted as HTML or JS.
      innerModelViewerHtml: widget.arEnabled
          ? '<button slot="ar-button" type="button" class="product-ar-button">以 AR 檢視（實際尺寸）</button>'
          : null,
      relatedCss: '.product-ar-button { position: absolute; bottom: 16px; left: 16px; padding: 12px; border-radius: 8px; background: white; color: black; }',
      // Native WebViews expose this channel. Web uses the scoped DOM listener
      // above because scripts inserted with innerHTML are not executed.
      javascriptChannels: {
        JavascriptChannel(
          'ProductModelError',
          onMessageReceived: (_) => widget.onError(),
        ),
      },
      relatedJs:
          '''
document.getElementById('$viewerId').addEventListener('error', function () {
  if (window.ProductModelError) ProductModelError.postMessage('error');
});
''',
    );
  }
}

class ProductModelSection extends ConsumerWidget {
  final String productId;
  final String title;
  final PublicModel model;
  const ProductModelSection({
    super.key,
    required this.productId,
    required this.title,
    required this.model,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton.icon(
        icon: const Icon(Icons.view_in_ar),
        label: Text('3D 檢視（${model.sizeLabel}）'),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => ProductModelScreen(
              model: model,
              title: title,
              src: ref.read(apiProvider).modelUrl(productId, model),
              viewerBuilder: ref.read(productModelViewerProvider),
            ),
          ),
        ),
      ),
      ModelNotices(model: model),
    ],
  );
}

class ModelNotices extends StatelessWidget {
  final PublicModel model;
  const ModelNotices({super.key, required this.model});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final notice in model.notices) Text(notice),
      if (model.sourceType.isNotEmpty)
        Text(
          '來源：${const {'OFFICIAL': '廠商提供', 'LICENSED': '取得授權', 'SELF_MADE': '店家自製', 'AI_GENERATED': 'AI 生成'}[model.sourceType] ?? model.sourceType}',
        ),
      if (model.attribution.isNotEmpty) Text('來源標示：${model.attribution}'),
      if (model.licenseName.isNotEmpty) Text('授權：${model.licenseName}'),
      // url_launcher is only transitive. Keep license URLs copyable plain text.
      if (model.safeLicenseUri != null)
        SelectableText(model.safeLicenseUri.toString()),
    ],
  );
}

class ProductModelScreen extends StatefulWidget {
  final PublicModel model;
  final String src;
  final String title;
  final ProductModelViewerBuilder viewerBuilder;
  const ProductModelScreen({
    super.key,
    required this.model,
    required this.src,
    required this.title,
    required this.viewerBuilder,
  });

  @override
  State<ProductModelScreen> createState() => _ProductModelScreenState();
}

class _ProductModelScreenState extends State<ProductModelScreen> {
  Widget? viewer;
  bool failed = false;

  void onError() {
    // A builder may report an unsupported platform synchronously while building.
    // Defer the state change, and ignore callbacks after leaving the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !failed) setState(() => failed = true);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (viewer != null || failed) return;
    try {
      viewer = widget.viewerBuilder(
        context,
        src: widget.src,
        title: widget.title,
        arEnabled: widget.model.arEnabled,
        onError: onError,
      );
    } catch (_) {
      failed = true;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('3D 檢視')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .45,
            child: failed ? const Center(child: Text('此裝置無法顯示 3D 模型')) : viewer,
          ),
          Text(widget.model.sizeLabel),
          if (widget.model.arEnabled) ...[
            const Text('以 AR 檢視（實際尺寸）'),
            const Text('AR 依裝置支援而定，尺寸僅供參考'),
          ],
          ModelNotices(model: widget.model),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('返回商品'),
          ),
        ],
      ),
    ),
  );
}
