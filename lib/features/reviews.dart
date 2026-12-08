import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';

const reviewsUnavailable = '評價功能尚未開放';
const reviewStates = {
  'PENDING': '審核中',
  'APPROVED': '已公開',
  'REJECTED': '未通過審核',
  'HIDDEN': '已隱藏',
  'DELETED': '已刪除',
};
const reportReasons = {
  'SPAM': '垃圾訊息',
  'ABUSE': '辱罵攻擊',
  'INAPPROPRIATE': '不適當內容',
  'OTHER': '其他',
};

bool canReviewProduct(Json product) => product['contentOrigin'] != 'AI_CONCEPT';

// Public names are already masked by the server. Mask defensively without
// expanding them, and never fall back to customerId, email or staff identity.
String reviewDisplayName(String? name) {
  if (name == null || name.trim().isEmpty) return '*';
  final points = name.runes.toList();
  return String.fromCharCode(points.first) +
      '*' * (points.length - 1).clamp(0, 3);
}

class RatingSummary {
  final double average;
  final int total;
  final Map<int, int> stars;
  RatingSummary(Json j)
    : average = (j['average'] as num? ?? 0).toDouble(),
      total = (j['total'] as num? ?? 0).toInt(),
      stars = {
        for (var i = 1; i <= 5; i++)
          i: (object(j['stars'] ?? {})['$i'] as num? ?? 0).toInt(),
      };
  String get label =>
      total == 0 ? '尚無評價' : '${average.toStringAsFixed(1)} / 5（$total 則評價）';
}

class CustomerReview {
  final String id, productId, title, body, status, displayName;
  final int rating, version, helpfulCount;
  final bool purchased;
  final String? demoLabel, replyBody;
  final List<Json> images;
  CustomerReview(Json j)
    : id = j['id'] as String,
      productId = j['productId'] as String? ?? '',
      title = j['title'] as String? ?? '',
      body = j['body'] as String? ?? '',
      status = j['status'] as String? ?? 'APPROVED',
      displayName = reviewDisplayName(j['displayName'] as String?),
      rating = (j['rating'] as num).toInt(),
      version = (j['version'] as num).toInt(),
      helpfulCount = (j['helpfulCount'] as num? ?? 0).toInt(),
      purchased = j['purchased'] == true,
      demoLabel = j['demoLabel'] as String?,
      replyBody = j['replyBody'] as String?,
      images = objects(j['images'] ?? []);
  String get stateLabel => reviewStates[status] ?? '狀態待確認';
}

// Preserve the exact UUID/body in the owner-scoped secure pending store.
// Only an explicit PendingBanner action may retry the idempotent command.
Future<void> reviewWrite(
  WidgetRef ref,
  String method,
  String path,
  Json body,
  VoidCallback reload,
  VoidCallback unavailable,
) async {
  try {
    await ref.read(writesProvider).run(method, path, {
      'requestId': const Uuid().v4(),
      ...body,
    }, replayable: true);
  } on ShopError catch (e) {
    if (e.status == 404) {
      unavailable();
      return;
    }
    if (e.status == 409) reload();
    throw ShopError(
      e.detail ?? e.message,
      status: e.status,
      uncertain: e.uncertain,
      translateMessage: e.detail == null && e.translateMessage,
    );
  }
  reload();
}

class ProductReviews extends ConsumerStatefulWidget {
  final Json product;
  final VoidCallback? onChanged;
  const ProductReviews({super.key, required this.product, this.onChanged});
  @override
  ConsumerState<ProductReviews> createState() => _ProductReviewsState();
}

class _ProductReviewsState extends ConsumerState<ProductReviews> {
  int page = 1;
  bool unavailable = false;
  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final summary = RatingSummary(object(product['ratingSummary'] ?? {}));
    if (!canReviewProduct(product)) {
      return infoCard(ui(context, '商品評價'), [
        const UiText('概念展示商品不開放評價'),
      ], translateTitle: true);
    }
    return infoCard(ui(context, '商品評價'), [
      UiText(
        summary.total == 0
            ? '尚無評價'
            : ui(context, '{p0} / 5（{p1} 則評價）', [
                summary.average.toStringAsFixed(1),
                summary.total,
              ]),
      ),
      if (summary.total > 0)
        for (var i = 5; i >= 1; i--)
          Text(ui(context, '{p0} 星：{p1} 則', [i, summary.stars[i]])),
      if (unavailable)
        const UiText(reviewsUnavailable)
      else ...[
        if (ref.watch(apiProvider).signedIn)
          OutlinedButton(
            onPressed: () => context
                .push(
                  '/account/reviews/products/${Uri.encodeComponent(product['id'] as String)}',
                )
                .then((_) {
                  if (mounted) widget.onChanged?.call();
                }),
            child: const UiText('撰寫／編輯我的評價'),
          )
        else
          TextButton(
            onPressed: () => context.push('/login'),
            child: const UiText('登入後評價、投票或檢舉'),
          ),
        RequestView(
          key: ValueKey(
            '${product['id']}/$page/${ref.watch(writesProvider).revision}',
          ),
          load: () async {
            try {
              return await ref
                  .read(apiProvider)
                  .publicGet(
                    'products/${Uri.encodeComponent(product['id'] as String)}/reviews?page=$page',
                  );
            } on ShopError catch (e) {
              if (e.status == 404) return <Json>[];
              rethrow;
            }
          },
          render: (data, reload) {
            final reviews = objects(data).map(CustomerReview.new).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The public empty projection has no enabled flag; it cannot
                // distinguish a closed gate from an empty approved list.
                if (reviews.isEmpty && page == 1)
                  const UiText(reviewsUnavailable),
                for (final review in reviews)
                  PublicReviewCard(
                    review: review,
                    reload: () {
                      reload();
                      widget.onChanged?.call();
                    },
                    unavailable: () {
                      if (mounted) setState(() => unavailable = true);
                    },
                  ),
                if (reviews.isEmpty && page > 1) const UiText('沒有更多評價'),
                Row(
                  children: [
                    TextButton(
                      onPressed: page > 1 ? () => setState(() => page--) : null,
                      child: const UiText('上一頁評價'),
                    ),
                    Text(ui(context, '第 {p0} 頁', [page])),
                    TextButton(
                      onPressed: reviews.length == 20
                          ? () => setState(() => page++)
                          : null,
                      child: const UiText('下一頁評價'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    ], translateTitle: true);
  }
}

class PublicReviewCard extends ConsumerWidget {
  final CustomerReview review;
  final VoidCallback reload, unavailable;
  const PublicReviewCard({
    super.key,
    required this.review,
    required this.reload,
    required this.unavailable,
  });

  Future<void> report(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<Json>(
      context: context,
      builder: (_) => const ReviewReportDialog(),
    );
    if (result == null || !context.mounted) return;
    await reviewWrite(
      ref,
      'POST',
      'reviews/${Uri.encodeComponent(review.id)}/reports',
      {'expectedVersion': review.version, ...result},
      reload,
      unavailable,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => infoCard(review.title, [
    Text(ui(context, '{p0} 星 · {p1}', [review.rating, review.displayName])),
    if (review.purchased) const UiText('已購買'),
    if (review.demoLabel != null) Text(review.demoLabel!),
    Text(review.body),
    Wrap(
      spacing: 8,
      children: [
        for (final image in review.images.take(3))
          if (image['position'] is int &&
              image['position'] >= 0 &&
              image['position'] <= 2)
            Image.network(
              '${ref.read(apiProvider).dio.options.baseUrl}catalog/reviews/${Uri.encodeComponent(review.id)}/images/${image['position']}',
              width: 90,
              height: 90,
              fit: BoxFit.contain,
              semanticLabel: ui(context, '評價圖片 {p0}', [image['position'] + 1]),
              errorBuilder: (_, _, _) => const UiText('圖片暫時無法讀取'),
            ),
      ],
    ),
    if (review.replyBody != null) ...[
      const UiText('商家回覆', style: TextStyle(fontWeight: FontWeight.bold)),
      Text(review.replyBody!),
    ],
    Text(ui(context, '有幫助：{p0}', [review.helpfulCount])),
    if (ref.watch(apiProvider).signedIn)
      Wrap(
        spacing: 8,
        children: [
          for (final helpful in [true, false])
            WriteButton(
              label: helpful ? ui(context, '有幫助') : ui(context, '撤回有幫助'),
              action: () => reviewWrite(
                ref,
                'PUT',
                'reviews/${Uri.encodeComponent(review.id)}/vote',
                {'expectedVersion': review.version, 'helpful': helpful},
                reload,
                unavailable,
              ),
            ),
          WriteButton(
            label: ui(context, '檢舉'),
            action: () => report(context, ref),
          ),
        ],
      ),
  ], translateTitle: false);
}

class ReviewReportDialog extends StatefulWidget {
  const ReviewReportDialog({super.key});
  @override
  State<ReviewReportDialog> createState() => _ReviewReportDialogState();
}

class _ReviewReportDialogState extends State<ReviewReportDialog> {
  String reason = 'SPAM';
  final note = TextEditingController();
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const UiText('檢舉評價'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: reason,
            decoration: InputDecoration(labelText: ui(context, '檢舉原因')),
            items: reportReasons.entries
                .map(
                  (e) => DropdownMenuItem(value: e.key, child: UiText(e.value)),
                )
                .toList(),
            onChanged: (value) => setState(() => reason = value!),
          ),
          TextField(
            controller: note,
            maxLength: 500,
            maxLines: 3,
            decoration: InputDecoration(labelText: ui(context, '補充說明（選填）')),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const UiText('取消'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, {
          'reason': reason,
          'note': note.text.trim(),
        }),
        child: const UiText('送出檢舉'),
      ),
    ],
  );
}

class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () => ref.read(apiProvider).request('GET', 'reviews'),
    render: (data, reload) {
      final reviews = objects(data).map(CustomerReview.new).toList();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const UiText('我的評價', style: TextStyle(fontSize: 28)),
          if (reviews.isEmpty) const UiText('目前沒有評價'),
          const UiText('需有已出貨且未全額退款的本人訂單才能評價；請從商品詳情撰寫評價。'),
          for (final r in reviews)
            infoCard(r.title.isEmpty ? ui(context, '商品評價') : r.title, [
              Text(
                uiLabel(context, reviewStates, r.status) ??
                    ui(context, '狀態待確認'),
              ),
              if (r.status != 'DELETED') ...[
                Text(ui(context, '{p0} 星', [r.rating])),
                Text(r.body),
                OutlinedButton(
                  onPressed: () => context
                      .push(
                        '/account/reviews/products/${Uri.encodeComponent(r.productId)}',
                      )
                      .then((_) => reload()),
                  child: const UiText('編輯／刪除評價'),
                ),
              ],
              TextButton(
                onPressed: () => context.push(
                  '/products/${Uri.encodeComponent(r.productId)}',
                ),
                child: const UiText('查看商品'),
              ),
            ]),
        ],
      );
    },
  );
}

class ReviewEditorScreen extends ConsumerWidget {
  final String productId;
  const ReviewEditorScreen({super.key, required this.productId});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey('$productId/${ref.watch(writesProvider).revision}'),
    load: () async {
      final api = ref.read(apiProvider);
      // Own reviews load independently: an unpublished product (public 404)
      // must not block deleting the customer's own review.
      final reviews = await api.request('GET', 'reviews');
      Json? product;
      try {
        product = object(
          await api.publicGet('products/${Uri.encodeComponent(productId)}'),
        );
      } on ShopError catch (e) {
        if (e.status != 404) rethrow;
      }
      return {'product': product, 'reviews': reviews};
    },
    render: (data, reload) {
      final product = data['product'] == null ? null : object(data['product']);
      final own = objects(data['reviews'])
          .map(CustomerReview.new)
          .where((r) => r.productId == productId);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            product?['title'] as String? ?? ui(context, '商品目前未公開'),
            style: const TextStyle(fontSize: 24),
          ),
          if (product == null)
            own.isEmpty || own.first.status == 'DELETED'
                ? Text(ui(context, '此商品目前未公開，無法撰寫評價'))
                : ReviewForm(
                    key: ValueKey('${own.first.id}/${own.first.version}'),
                    productId: productId,
                    review: own.first,
                    reload: reload,
                    deleteOnly: true,
                  )
          else if (!canReviewProduct(product))
            Text(ui(context, '概念展示商品不開放評價'))
          else if (own.isNotEmpty && own.first.status == 'DELETED')
            Text(ui(context, '評價已刪除，不能復原或重新建立'))
          else
            ReviewForm(
              key: ValueKey(
                '${own.firstOrNull?.id}/${own.firstOrNull?.version}',
              ),
              productId: productId,
              review: own.firstOrNull,
              reload: reload,
            ),
        ],
      );
    },
  );
}

class ReviewForm extends ConsumerStatefulWidget {
  final String productId;
  final CustomerReview? review;
  final VoidCallback reload;
  // Product no longer public: only deletion of the existing review is offered.
  final bool deleteOnly;
  const ReviewForm({
    super.key,
    required this.productId,
    this.review,
    required this.reload,
    this.deleteOnly = false,
  });
  @override
  ConsumerState<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<ReviewForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title, body;
  late int rating;
  bool unavailable = false;
  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: widget.review?.title ?? '');
    body = TextEditingController(text: widget.review?.body ?? '');
    rating = widget.review?.rating ?? 5;
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  void closed() {
    if (mounted) setState(() => unavailable = true);
  }

  @override
  Widget build(BuildContext context) {
    if (unavailable) return const UiText(reviewsUnavailable);
    final writes = ref.watch(writesProvider);
    final locked = writes.busy || writes.pending != null;
    final review = widget.review;
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ui(context, '需有已出貨且未全額退款的本人訂單才能評價。送出或編輯後須重新審核。')),
          if (review != null)
            Text(
              uiLabel(context, reviewStates, review.status) ??
                  ui(context, '狀態待確認'),
            ),
          if (widget.deleteOnly) ...[
            Text(ui(context, '{p0}（{p1} 星）', [review!.title, review.rating])),
            Text(ui(context, '商品已下架或未公開，只能刪除這則評價。')),
          ] else ...[
            Text(ui(context, '目前 App 提供文字評價，圖片上傳將於後續提供。')),
            if (review != null && review.images.isNotEmpty)
              Text(
                ui(context, '已附 {p0} 張圖片，編輯文字會保留圖片。', [review.images.length]),
              ),
            DropdownButtonFormField<int>(
              initialValue: rating,
              decoration: InputDecoration(labelText: ui(context, '評分')),
              items: [
                for (var i = 1; i <= 5; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(ui(context, '{p0} 星', [i])),
                  ),
              ],
              onChanged: locked ? null : (v) => setState(() => rating = v!),
            ),
            TextFormField(
              controller: title,
              enabled: !locked,
              maxLength: 60,
              decoration: InputDecoration(labelText: ui(context, '評價標題（選填）')),
              validator: (v) => (v?.trim().length ?? 0) > 60
                  ? ui(context, '標題最多 60 字')
                  : null,
            ),
            TextFormField(
              controller: body,
              enabled: !locked,
              maxLength: 2000,
              minLines: 4,
              maxLines: 8,
              decoration: InputDecoration(labelText: ui(context, '評價內容')),
              validator: (v) =>
                  (v?.trim().length ?? 0) < 10 || (v?.trim().length ?? 0) > 2000
                  ? ui(context, '評價內容須為 10–2000 字')
                  : null,
            ),
            WriteButton(
              label: ui(context, '送出評價'),
              action: () async {
                if (!form.currentState!.validate()) return;
                await reviewWrite(
                  ref,
                  'PUT',
                  'reviews/products/${Uri.encodeComponent(widget.productId)}',
                  {
                    'expectedVersion': review?.version ?? 0,
                    'rating': rating,
                    'title': title.text.trim(),
                    'body': body.text.trim(),
                  },
                  widget.reload,
                  closed,
                );
              },
            ),
          ],
          if (review != null)
            WriteButton(
              label: ui(context, '刪除評價'),
              action: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(ui(context, '刪除這則評價？')),
                    content: Text(ui(context, '刪除後不能復原或重新建立，文字及圖片將移除。')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(ui(context, '取消')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(ui(context, '確認刪除')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !mounted) return;
                await reviewWrite(
                  ref,
                  'DELETE',
                  'reviews/${Uri.encodeComponent(review.id)}',
                  {'expectedVersion': review.version},
                  widget.reload,
                  closed,
                );
              },
            ),
        ],
      ),
    );
  }
}
