import '../l10n/ui.dart';

import 'dart:async';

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
  required VoidCallback onLoad,
  required VoidCallback onProgress,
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
        required onLoad,
        required onProgress,
      }) => _ProductModelViewer(
        src: src,
        title: title,
        arEnabled: arEnabled,
        onError: onError,
        onLoad: onLoad,
        onProgress: onProgress,
      ),
);

class _ProductModelViewer extends StatefulWidget {
  final String src, title;
  final bool arEnabled;
  final VoidCallback onError;
  final VoidCallback onLoad, onProgress;
  const _ProductModelViewer({
    required this.src,
    required this.title,
    required this.arEnabled,
    required this.onError,
    required this.onLoad,
    required this.onProgress,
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
    removeErrorListener = listenForModelEvents(
      viewerId,
      onError: widget.onError,
      onLoad: widget.onLoad,
      onProgress: widget.onProgress,
    );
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
          ? '<button slot="ar-button" type="button" class="product-ar-button">${ui(context, '以 AR 檢視（實際尺寸）')}</button>'
          : null,
      relatedCss: '.product-ar-button { position: absolute; bottom: 16px; left: 16px; padding: 12px; border-radius: 8px; background: white; color: black; }',
      // Native WebViews expose this channel. Web uses the scoped DOM listener
      // above because scripts inserted with innerHTML are not executed.
      javascriptChannels: {
        JavascriptChannel(
          'ProductModelError',
          onMessageReceived: (_) => widget.onError(),
        ),
        JavascriptChannel(
          'ProductModelStatus',
          onMessageReceived: (message) {
            if (message.message == 'load') widget.onLoad();
            if (message.message == 'progress') widget.onProgress();
          },
        ),
      },
      relatedJs:
          '''
document.getElementById('$viewerId').addEventListener('error', function () {
  if (window.ProductModelError) ProductModelError.postMessage('error');
});
document.getElementById('$viewerId').addEventListener('load', function () {
  if (window.ProductModelStatus) ProductModelStatus.postMessage('load');
});
document.getElementById('$viewerId').addEventListener('progress', function () {
  if (window.ProductModelStatus) ProductModelStatus.postMessage('progress');
});
''',
    );
  }
}

String modelSizeLabel(BuildContext context, PublicModel model) =>
    model.sizeBytes == null
    ? ui(context, '大小待確認')
    : ui(context, '約 {p0} MB', [
        (model.sizeBytes! / (1024 * 1024)).toStringAsFixed(1),
      ]);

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
        label: UiText(
          ui(context, '3D 檢視（{p0}）', [modelSizeLabel(context, model)]),
        ),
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
        UiText(
          ui(context, '來源：{p0}', [
            ui(
              context,
              const {
                    'OFFICIAL': '廠商提供',
                    'LICENSED': '取得授權',
                    'SELF_MADE': '店家自製',
                    'AI_GENERATED': 'AI 生成',
                  }[model.sourceType] ??
                  model.sourceType,
            ),
          ]),
        ),
      if (model.attribution.isNotEmpty)
        UiText(ui(context, '來源標示：{p0}', [model.attribution])),
      if (model.licenseName.isNotEmpty)
        UiText(ui(context, '授權：{p0}', [model.licenseName])),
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
  final Future<void> Function() initializeViewer;
  const ProductModelScreen({
    super.key,
    required this.model,
    required this.src,
    required this.title,
    required this.viewerBuilder,
    this.initializeViewer = prepareModelViewer,
  });

  @override
  State<ProductModelScreen> createState() => _ProductModelScreenState();
}

class _ProductModelScreenState extends State<ProductModelScreen> {
  Widget? viewer;
  bool failed = false;
  bool failurePending = false;
  bool loaded = false;
  int attempt = 0;
  Timer? loadTimer;

  bool isCurrent(int current) =>
      mounted && attempt == current && !failed && !failurePending;

  void onError(int current) {
    if (!isCurrent(current)) return;
    failurePending = true;
    loadTimer?.cancel();
    // A builder may report an unsupported platform synchronously while building.
    // Defer the state change, and ignore callbacks after leaving the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && attempt == current) {
        setState(() {
          failed = true;
          viewer = null;
        });
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void onProgress(int current) {
    if (!isCurrent(current) || loaded) return;
    loadTimer?.cancel();
    // Also catches WebView/script startup failures which emit no DOM error.
    // Progress refreshes the inactivity deadline; only a model load ends it.
    loadTimer = Timer(const Duration(seconds: 20), () => onError(current));
  }

  void onLoad(int current) {
    if (!isCurrent(current)) return;
    loaded = true;
    loadTimer?.cancel();
  }

  Future<void> createViewer(int current) async {
    try {
      await widget.initializeViewer().timeout(const Duration(seconds: 10));
      if (!mounted || !isCurrent(current)) return;
      onProgress(current);
      final created = widget.viewerBuilder(
        context,
        src: widget.src,
        title: widget.title,
        arEnabled: widget.model.arEnabled,
        onError: () => onError(current),
        onLoad: () => onLoad(current),
        onProgress: () => onProgress(current),
      );
      if (isCurrent(current)) setState(() => viewer = created);
    } catch (_) {
      onError(current);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (attempt != 0) return;
    unawaited(createViewer(++attempt));
  }

  void retry() {
    setState(() {
      failed = false;
      failurePending = false;
      loaded = false;
    });
    unawaited(createViewer(++attempt));
  }

  @override
  void dispose() {
    loadTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const UiText('3D 檢視')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .45,
            child: failed
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const UiText('此裝置無法顯示 3D 模型'),
                        TextButton(onPressed: retry, child: const UiText('重試')),
                      ],
                    ),
                  )
                : viewer ?? const Center(child: CircularProgressIndicator()),
          ),
          Text(modelSizeLabel(context, widget.model)),
          if (widget.model.arEnabled) ...[
            const UiText('以 AR 檢視（實際尺寸）'),
            const UiText('AR 依裝置支援而定，尺寸僅供參考'),
          ],
          ModelNotices(model: widget.model),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const UiText('返回商品'),
          ),
        ],
      ),
    ),
  );
}
