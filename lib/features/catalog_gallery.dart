import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models.dart';
import '../core/providers.dart';
import 'catalog.dart' show ProductImage;
import 'catalog_specs.dart';

const _purposeLabels = {
  'MAIN': '完整主圖',
  'ANGLE': '另一視角',
  'FACE': '臉部特寫',
  'DETAIL': '配件／底座特寫',
  'SCENE': '情境展示',
  'REAR': '已定稿背面',
};
const _aiNotice = 'AI 生成示意圖，非實物攝影；此圖組不代表可操作的 3D 模型。';
final _aiAlt = RegExp(r'AI\s*生成');
String _purpose(Json image) => _purposeLabels[image['type']] ?? '商品圖片';

class ProductGallery extends ConsumerStatefulWidget {
  final Json product;
  const ProductGallery({super.key, required this.product});

  @override
  ConsumerState<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends ConsumerState<ProductGallery> {
  late Future<List<Json>> _images;

  @override
  void initState() {
    super.initState();
    _images = _load();
  }

  Future<List<Json>> _load() async {
    final images = objects(
      await ref
          .read(apiProvider)
          .publicGet('products/${widget.product['id']}/image'),
    );
    images.sort(
      (a, b) => (a['position'] as num).compareTo(b['position'] as num),
    );
    return images;
  }

  @override
  void didUpdateWidget(covariant ProductGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product['id'] != widget.product['id']) _images = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    key: ValueKey(widget.product['id']),
    future: _images,
    builder: (context, snapshot) {
      final images = snapshot.data ?? <Json>[];
      final main = widget.product['image'];
      final ai =
          isConcept(widget.product) ||
          [
            ...images,
            if (main != null) object(main),
          ].any((image) => _aiAlt.hasMatch('${image['alt'] ?? ''}'));
      return Column(
        children: [
          if (images.isEmpty) ...[
            Center(child: ProductImage(product: widget.product)),
            if (snapshot.hasError) const UiText('更多商品圖片暫時無法載入，目前仍可查看主圖。'),
          ] else
            _GalleryViewer(
              key: ValueKey(widget.product['id']),
              productId: widget.product['id'] as String,
              images: images,
              initialIndex: images.indexWhere(
                (image) => image['primary'] == true,
              ),
            ),
          if (ai)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: UiText(_aiNotice),
            ),
        ],
      );
    },
  );
}

class _GalleryViewer extends StatefulWidget {
  final String productId;
  final List<Json> images;
  final int initialIndex;
  final bool fullscreen;
  final ValueChanged<int>? onIndexChanged;
  const _GalleryViewer({
    super.key,
    required this.productId,
    required this.images,
    required this.initialIndex,
    this.fullscreen = false,
    this.onIndexChanged,
  });

  @override
  State<_GalleryViewer> createState() => _GalleryViewerState();
}

class _GalleryViewerState extends State<_GalleryViewer> {
  late int _index;
  late final PageController _pages;
  int _pointers = 0;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex < 0 ? 0 : widget.initialIndex;
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _enlarge() async {
    // Track the page inside the dialog so closing by button, back key or
    // back gesture all return to the image the customer was viewing.
    var latest = _index;
    await showDialog<void>(
      context: context,
      builder: (_) => _GalleryViewer(
        productId: widget.productId,
        images: widget.images,
        initialIndex: _index,
        fullscreen: true,
        onIndexChanged: (index) => latest = index,
      ),
    );
    if (mounted && latest != _index) _pages.jumpToPage(latest);
  }

  void _select(int index) => _pages.animateToPage(
    index,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeInOut,
  );

  @override
  Widget build(BuildContext context) {
    final pages = PageView.builder(
      controller: _pages,
      physics: widget.fullscreen && (_pointers > 1 || _zoomed)
          ? const NeverScrollableScrollPhysics()
          : null,
      itemCount: widget.images.length,
      onPageChanged: (index) {
        setState(() => _index = index);
        widget.onIndexChanged?.call(index);
      },
      itemBuilder: (context, index) {
        final image = _GalleryImage(
          productId: widget.productId,
          image: widget.images[index],
        );
        return widget.fullscreen
            ? _ZoomImage(
                onZoomChanged: (zoomed) => setState(() => _zoomed = zoomed),
                child: image,
              )
            : Semantics(
                button: true,
                label: ui(context, '放大檢視{p0}', [
                  ui(context, _purpose(widget.images[index])),
                ]),
                child: InkWell(onTap: _enlarge, child: image),
              );
      },
    );
    final caption = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        '${ui(context, _purpose(widget.images[_index]))}'
        '${widget.images.length > 1 ? '　${ui(context, '第 {p0}／{p1} 張', [_index + 1, widget.images.length])}' : ''}',
      ),
    );
    if (widget.fullscreen) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const UiText('商品圖片'),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                label: const UiText('關閉'),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Listener(
                    onPointerDown: (_) => setState(() => _pointers++),
                    onPointerUp: (_) => setState(() => _pointers--),
                    onPointerCancel: (_) => setState(() => _pointers--),
                    child: pages,
                  ),
                ),
                caption,
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        SizedBox(height: 220, child: pages),
        caption,
        if (widget.images.length > 1)
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Semantics(
                label: ui(context, '{p0}，第 {p1} 張', [
                  _purpose(widget.images[index]),
                  index + 1,
                ]),
                button: true,
                selected: index == _index,
                excludeSemantics: true,
                onTap: () => _select(index),
                child: InkWell(
                  onTap: () => _select(index),
                  child: Container(
                    width: 68,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: index == _index
                            ? Theme.of(context).colorScheme.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: _GalleryImage(
                      productId: widget.productId,
                      image: widget.images[index],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GalleryImage extends ConsumerWidget {
  final String productId;
  final Json image;
  const _GalleryImage({required this.productId, required this.image});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Image.network(
      ref.read(apiProvider).galleryImageUrl(productId, image['id'] as String),
      fit: BoxFit.contain,
      semanticLabel: '${image['alt'] ?? ''}'.trim().isEmpty
          ? _purpose(image)
          : '${image['alt']}',
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xffe5e7e3),
        alignment: Alignment.center,
        child: const Icon(Icons.toys_outlined, size: 42),
      ),
    ),
  );
}

class _ZoomImage extends StatefulWidget {
  final Widget child;
  final ValueChanged<bool> onZoomChanged;
  const _ZoomImage({required this.child, required this.onZoomChanged});

  @override
  State<_ZoomImage> createState() => _ZoomImageState();
}

class _ZoomImageState extends State<_ZoomImage> {
  final _transform = TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_sync);
  }

  void _sync() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  @override
  void dispose() {
    _transform.removeListener(_sync);
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    transformationController: _transform,
    minScale: 1,
    maxScale: 4,
    // Let the surrounding PageView handle horizontal drags until zoomed in.
    panEnabled: _zoomed,
    child: SizedBox.expand(child: widget.child),
  );
}
