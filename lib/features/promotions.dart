import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';

const cartCouponNotice = '優惠僅適用於購物車結帳；直接購買／直接預購不適用優惠，請先加入購物車。';
const couponStatuses = {
  'AVAILABLE': '可使用',
  'RESERVED': '訂單保留中',
  'USED': '已使用',
  'REVOKED': '已撤銷',
  'EXPIRED': '已過期',
};

List<Widget> promotionTerms(Json j, BuildContext context) => [
  if (j['description'] != null) Text(j['description']),
  Text(
    ui(context, '適用範圍：{p0}', [
      ui(
        context,
        const {'ALL': '現貨與預購', 'STOCK': '現貨', 'PREORDER': '預購'}[j['scope']] ??
            '依活動規則',
      ),
    ]),
  ),
  if (j['audience'] == 'NEW_MEMBER') const UiText('限尚無已付款訂單的新會員'),
  if (j['amountTwd'] != null)
    Text(ui(context, '折抵 {p0}', [twd(j['amountTwd'])])),
  if (j['percent'] != null) Text(ui(context, '折抵 {p0}%', [j['percent']])),
  if (j['kind'] == 'FREE_SHIPPING') const UiText('免運優惠'),
  if ((j['minSubtotalTwd'] as num? ?? 0) > 0)
    Text(ui(context, '最低消費 {p0}', [twd(j['minSubtotalTwd'])])),
  if (j['maxDiscountTwd'] != null)
    Text(ui(context, '最高折抵 {p0}', [twd(j['maxDiscountTwd'])])),
  if (j['expiresAt'] != null)
    Text(ui(context, '有效至 {p0}', [dateLabel(j['expiresAt'], context)])),
  if (j['endsAt'] != null)
    Text(ui(context, '活動至 {p0}', [dateLabel(j['endsAt'], context)])),
  const UiText('適用商品、資格與實際折抵以結帳報價為準。'),
];

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).publicGet('promotions'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(ui(context, '優惠活動'), style: TextStyle(fontSize: 28)),
        if (objects(data).isEmpty) Text(ui(context, '目前沒有優惠活動')),
        for (final j in objects(data))
          infoCard(j['name'], [
            ...promotionTerms(j, context),
            Text(
              j['triggerMode'] == 'AUTO'
                  ? ui(context, '購物車結帳自動試算')
                  : ui(context, '請至會員優惠券中心領取'),
            ),
            if (j['soldOut'] == true) Text(ui(context, '名額已滿')),
          ]),
      ],
    ),
  );
}

class CouponCenterScreen extends ConsumerStatefulWidget {
  const CouponCenterScreen({super.key});
  @override
  ConsumerState<CouponCenterScreen> createState() => _CouponCenterScreenState();
}

class _CouponCenterScreenState extends ConsumerState<CouponCenterScreen> {
  int couponRevision = 0;
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.all(16),
          child: Text(ui(context, '優惠券中心'), style: TextStyle(fontSize: 28)),
        ),
        TabBar(
          isScrollable: true,
          tabs: [
            Tab(text: ui(context, '可使用')),
            Tab(text: ui(context, '已使用')),
            Tab(text: ui(context, '已過期')),
            Tab(text: ui(context, '領券中心')),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              for (final status in ['AVAILABLE', 'USED', 'EXPIRED'])
                RequestView(
                  key: ValueKey(
                    '$status/$couponRevision/${ref.watch(writesProvider).revision}',
                  ),
                  load: () => ref.read(apiProvider).request('GET', 'coupons'),
                  render: (data, reload) {
                    // 保留中／撤銷的券仍列出狀態，不誤當可用或隱藏。
                    final coupons = objects(data)
                        .where(
                          (j) =>
                              j['status'] == status ||
                              (status == 'AVAILABLE' &&
                                  j['status'] == 'RESERVED') ||
                              (status == 'EXPIRED' && j['status'] == 'REVOKED'),
                        )
                        .toList();
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (coupons.isEmpty) Text(ui(context, '目前沒有優惠券')),
                        for (final j in coupons)
                          infoCard(j['name'], [
                            Text(
                              uiLabel(context, couponStatuses, j['status']) ??
                                  ui(context, '目前無法使用'),
                            ),
                            ...promotionTerms(j, context),
                            if (j['usable'] == true)
                              Text(ui(context, '請於購物車結帳時選用')),
                            if (j['status'] == 'AVAILABLE' &&
                                j['usable'] != true)
                              Text(ui(context, '目前無法使用，請於結帳時核對資格')),
                          ]),
                      ],
                    );
                  },
                ),
              RequestView(
                key: ValueKey(
                  'promotions/${ref.watch(writesProvider).revision}',
                ),
                load: () => ref.read(apiProvider).request('GET', 'promotions'),
                render: (data, reload) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (objects(data).isEmpty) Text(ui(context, '目前沒有可領取的活動')),
                    for (final j in objects(data))
                      infoCard(j['name'], [
                        ...promotionTerms(j, context),
                        if (j['triggerMode'] == 'AUTO')
                          Text(ui(context, '購物車結帳自動試算')),
                        if (j['triggerMode'] == 'CLAIM')
                          WriteButton(
                            label: j['claimed'] == true
                                ? ui(context, '已領取')
                                : j['soldOut'] == true
                                ? ui(context, '名額已滿')
                                : ui(context, '領取優惠券'),
                            enabled:
                                j['claimed'] != true && j['soldOut'] != true,
                            action: () async {
                              try {
                                await ref.read(writesProvider).run(
                                  'POST',
                                  'promotions/${Uri.encodeComponent(j['id'])}/claim',
                                  {'requestId': const Uuid().v4()},
                                  replayable: true,
                                );
                              } on ShopError catch (e) {
                                if (e.status == 409) {
                                  reload();
                                  throw ShopError(
                                    e.detail ?? e.message,
                                    status: e.status,
                                    translateMessage:
                                        e.detail == null && e.translateMessage,
                                  );
                                }
                                rethrow;
                              }
                              if (!mounted) return;
                              setState(() => couponRevision++);
                              if (context.mounted) {
                                message(
                                  context,
                                  ui(context, '已領取優惠券，請至可使用分頁查看'),
                                );
                              }
                              reload();
                            },
                          ),
                      ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 每次開啟從伺服器重讀可用券；只回傳選擇，不在客戶端估算折扣。
Future<List<Json>?> pickCoupons(BuildContext context, List<Json> selected) =>
    showDialog<List<Json>>(
      context: context,
      builder: (_) => _CouponPicker(selected: selected),
    );

class _CouponPicker extends ConsumerStatefulWidget {
  final List<Json> selected;
  const _CouponPicker({required this.selected});
  @override
  ConsumerState<_CouponPicker> createState() => _CouponPickerState();
}

class _CouponPickerState extends ConsumerState<_CouponPicker> {
  late final selected = {for (final j in widget.selected) j['id'] as String: j};
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const UiText('選擇優惠券（最多 3 張）'),
    content: SizedBox(
      width: 480,
      height: 360,
      child: RequestView(
        load: () async {
          final data = await ref.read(apiProvider).request('GET', 'coupons');
          final usableIds = objects(data)
              .where((j) => j['usable'] == true)
              .map((j) => j['id'])
              .toSet();
          selected.removeWhere((id, _) => !usableIds.contains(id));
          return data;
        },
        render: (data, reload) {
          final coupons = objects(data)
              .where((j) => j['usable'] == true)
              .toList();
          return ListView(
            children: [
              if (coupons.isEmpty) const UiText('目前沒有可用優惠券'),
              for (final j in coupons)
                CheckboxListTile(
                  title: Text(j['name']),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: promotionTerms(j, context),
                  ),
                  value: selected.containsKey(j['id']),
                  onChanged: (v) {
                    if (v == true && selected.length >= 3) {
                      message(context, ui(context, '最多選擇 3 張優惠券'));
                      return;
                    }
                    setState(() {
                      if (v == true) {
                        selected[j['id']] = j;
                      } else {
                        selected.remove(j['id']);
                      }
                    });
                  },
                ),
            ],
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const UiText('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, selected.values.toList()),
        child: const UiText('套用優惠券'),
      ),
    ],
  );
}

class OrderDiscounts extends ConsumerWidget {
  final String kind, id;
  final Json order;
  const OrderDiscounts({
    super.key,
    required this.kind,
    required this.id,
    required this.order,
  });

  String itemLabel(Json allocation, BuildContext context) {
    if (kind == 'PREORDER') {
      return '${order['productTitle']} · ${order['skuLabel']}';
    }
    final item = objects(order['items'] ?? [])
        .where((j) => j['skuId'] == allocation['skuId'])
        .firstOrNull;
    return item == null
        ? ui(context, '此訂單商品')
        : '${item['title']} · ${item['label']}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => infoCard(
    ui(context, '優惠分攤明細'),
    [
      RequestView(
        key: ValueKey('$kind/$id'),
        load: () => ref
            .read(apiProvider)
            .request('GET', 'order-discounts/$kind/${Uri.encodeComponent(id)}'),
        render: (data, reload) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (objects(data).isEmpty) Text(ui(context, '沒有優惠分攤明細')),
            for (final j in objects(data)) ...[
              Text('${j['name']}${j['code'] != null ? '（${j['code']}）' : ''}'),
              moneyRow(
                j['lineType'] == 'SHIPPING'
                    ? ui(context, '運費折抵')
                    : ui(context, '商品折抵'),
                j['amountTwd'],
              ),
              if (j['skuId'] != null)
                Text(ui(context, '商品：{p0}', [itemLabel(j, context)])),
              if (j['reversed'] == true) Text(ui(context, '已回沖')),
            ],
          ],
        ),
      ),
    ],
    translateTitle: true,
  );
}
