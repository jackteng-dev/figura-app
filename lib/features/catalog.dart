import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'catalog_gallery.dart';
import 'catalog_model.dart';
import 'catalog_search.dart';
import 'catalog_specs.dart';
import 'discovery.dart';
import 'engagement.dart';
import 'promotions.dart';
import 'reviews.dart';
import 'display_settings.dart';
import 'translation_notice.dart';

class CatalogScreen extends ConsumerWidget {
  final bool preorder;
  const CatalogScreen({super.key, this.preorder = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      ListTile(
        leading: const Icon(Icons.local_offer_outlined),
        title: const UiText('優惠活動'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/promotions'),
      ),
      ListTile(
        leading: const Icon(Icons.calendar_month),
        title: const UiText('發售日曆'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/calendar'),
      ),
      Expanded(
        child: preorder
            ? PagedView(
                load: (page) async => object(
                  await ref
                      .read(apiProvider)
                      .publicGet(
                        '${preorder ? 'preorders' : 'products'}?page=$page&pageSize=12',
                      ),
                ),
                empty: preorder
                    ? ui(context, '目前沒有開放的預購批次')
                    : ui(context, '目前沒有上架商品'),
                item: (j) => Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push(
                      '/${preorder ? 'batches' : 'products'}/${j['id']}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          if (!preorder) ProductImage(product: j, size: 96),
                          if (!preorder) const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${preorder ? j['productTitle'] : j['title']}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text('${preorder ? j['name'] : j['brand']}'),
                                TranslationNotice(
                                  data: j,
                                  fields: const ['productTitle', 'name'],
                                ),
                                const SizedBox(height: 8),
                                UiText(
                                  preorder ? twd(j['priceTwd']) : '查看款式與價格',
                                ),
                                if (preorder) ...[
                                  ReferenceAmount(j['priceTwd'] as num?),
                                  const ReferenceNotice(),
                                ],
                                if (preorder)
                                  Text(
                                    ui(context, '截單 {p0}', [
                                      dateLabel(j['deadlineAt'], context),
                                    ]),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : const ProductSearch(),
      ),
    ],
  );
}

class ProductImage extends ConsumerWidget {
  final Json product;
  final double size;
  const ProductImage({super.key, required this.product, this.size = 220});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.read(apiProvider).imageUrl(product);
    final placeholder = Container(
      width: size,
      height: size,
      color: const Color(0xffe5e7e3),
      child: const Icon(Icons.toys_outlined, size: 42),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? placeholder
          : Image.network(
              url,
              width: size,
              height: size,
              // P12: decode at display size (source images can be 4096px), which keeps long lists light.
              cacheWidth: size.isFinite && size > 0
                  ? (size * MediaQuery.devicePixelRatioOf(context)).round()
                  : null,
              fit: BoxFit.contain,
              semanticLabel: '${product['title']}',
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class ProductScreen extends ConsumerStatefulWidget {
  final String id;
  const ProductScreen({super.key, required this.id});
  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  // Browsing is recorded once per visit (first signed-in load), not on reloads.
  String? recordedFor;
  String get id => widget.id;
  @override
  Widget build(BuildContext context) => RequestView(
    key: ValueKey(id),
    load: () {
      final api = ref.read(apiProvider);
      final record = recordedFor != id && api.signedIn;
      if (record) recordedFor = id;
      return loadProductDetail(
        api,
        ref.read(writesProvider),
        id,
        record: record,
      );
    },
    render: (data, reload) {
      final j = object(data);
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ProductGallery(key: ValueKey(j['id']), product: j),
          if (PublicModel.fromJson(j['model']) case final model?)
            ProductModelSection(productId: id, title: j['title'], model: model),
          const SizedBox(height: 24),
          TranslationNotice(
            data: j,
            fields: const [
              'title',
              'brand',
              'category',
              'work',
              'description',
              'specNote',
            ],
          ),
          Text(
            j['title'],
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('${j['brand']} · ${j['category']}'),
          if (j['work'] != null) Text('${j['work']}'),
          ProductAvailability(product: j),
          ProductEngagement(id: id),
          const SizedBox(height: 16),
          Text(j['description'] ?? ''),
          const ReferenceNotice(),
          const SizedBox(height: 24),
          ...objects(j['skus']).map(
            (sku) => infoCard(sku['label'], [
              moneyRow(ui(context, '價格'), sku['priceTwd'], reference: true),
              UiText(sku['available'] == true ? '可購買' : '暫時售完'),
              const SizedBox(height: 12),
              ref.watch(apiProvider).signedIn
                  ? WriteButton(
                      label: ui(context, '加入購物車'),
                      enabled: sku['available'] == true,
                      action: () async {
                        final api = ref.read(apiProvider),
                            writes = ref.read(writesProvider);
                        final cart = object(await api.request('GET', 'cart'));
                        final existing = objects(cart['items'])
                            .where((v) => v['skuId'] == sku['id']);
                        final qty = existing.isEmpty
                            ? 1
                            : (existing.first['quantity'] as int) + 1;
                        if (qty > 99) {
                          if (context.mounted) {
                            message(context, ui(context, '最多 99 件'));
                          }
                          return;
                        }
                        await writes.run('PUT', 'cart/items/${sku['id']}', {
                          'quantity': qty,
                          'expectedVersion': cart['version'],
                        });
                        if (context.mounted) {
                          message(context, ui(context, '已加入購物車'));
                        }
                      },
                    )
                  : FilledButton(
                      onPressed: () => context.go('/login'),
                      child: const UiText('登入後購買'),
                    ),
            ], translateTitle: false),
          ),
          ProductSpecs(product: j),
          ProductReviews(
            key: ValueKey('reviews/$id'),
            product: j,
            onChanged: reload,
          ),
          ProductRecommendations(productId: id),
        ],
      );
    },
  );
}

class BatchScreen extends ConsumerWidget {
  final String id;
  const BatchScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).publicGet('preorders/$id'),
    render: (data, reload) {
      final j = object(data);
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          infoCard(j['name'], [
            TranslationNotice(
              data: j,
              fields: const ['name', 'productTitle', 'description'],
            ),
            Text(j['productTitle'], style: const TextStyle(fontSize: 24)),
            Text(j['skuLabel']),
            const SizedBox(height: 16),
            Text(j['description'] ?? ''),
            moneyRow(
              ui(context, '單價'),
              j['priceTwd'],
              emphasis: true,
              reference: true,
            ),
            const ReferenceNotice(),
            Text(ui(context, '剩餘預購名額 {p0}', [j['availableQuota']])),
            UiText(
              j['paymentMode'] == 'DEPOSIT'
                  ? ui(context, '付款方式：訂金 {p0}／件，到貨通知後 {p1} 天內付尾款', [
                      twd(j['depositTwd']),
                      j['balanceDays'],
                    ])
                  : '付款方式：下單付清全額',
            ),
            Text(ui(context, '截單 {p0}', [dateLabel(j['deadlineAt'], context)])),
            Text(
              ui(context, '預估到貨 {p0} ～ {p1}', [
                dateLabel(j['arrivalFrom'], context),
                dateLabel(j['arrivalTo'], context),
              ]),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (ref.watch(apiProvider).signedIn)
                  WriteButton(
                    label: ui(context, '加入購物車'),
                    enabled: j['orderingEnabled'] == true,
                    action: () async {
                      final api = ref.read(apiProvider),
                          writes = ref.read(writesProvider);
                      final cart = object(await api.request('GET', 'cart'));
                      final existing = objects(cart['preorders'])
                          .where((v) => v['batchId'] == id);
                      final qty = existing.isEmpty
                          ? 1
                          : (existing.first['quantity'] as int) + 1;
                      if (qty > 100) {
                        if (context.mounted) {
                          message(context, ui(context, '同一批次最多 100 件'));
                        }
                        return;
                      }
                      await writes.run('PUT', 'cart/preorders/$id', {
                        'quantity': qty,
                        'expectedVersion': cart['version'],
                      });
                      if (context.mounted) {
                        message(context, ui(context, '已加入購物車'));
                      }
                    },
                  ),
                FilledButton(
                  onPressed: j['orderingEnabled'] == true
                      ? () => context.push(
                          ref.read(apiProvider).signedIn
                              ? '/checkout/preorder/$id'
                              : '/login',
                        )
                      : null,
                  child: const UiText('直接預購下單'),
                ),
              ],
            ),
          ], translateTitle: false),
          const UiText(cartCouponNotice),
          const UiText('預購名額獨立於現貨庫存。到貨日期為預估時間。'),
        ],
      );
    },
  );
}
