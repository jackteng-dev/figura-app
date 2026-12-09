import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'loyalty.dart';
import 'promotions.dart';

/// 統一訂單中心（後端 /order-center）：現貨與預購同一個列表，伺服器端篩選、排序與全域分頁。
/// 詳情、付款、取消等操作沿用原本的現貨／預購詳情畫面。
const orderStages = {
  'ALL': '全部狀態',
  'PENDING_PAYMENT': '待付款',
  'WAITING_ARRIVAL': '等待到貨',
  'TO_SHIP': '待出貨',
  'SHIPPED': '已出貨',
  'COMPLETED': '已完成',
  'RETURNING': '退貨處理中',
  'CANCELLED': '已取消',
  'REFUNDED': '已退款',
  'REVIEW': '付款待核對',
};
const orderSorts = {
  'NEWEST': '最新優先',
  'OLDEST': '最舊優先',
  'AMOUNT_DESC': '金額高到低',
  'AMOUNT_ASC': '金額低到高',
};

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String kind = 'ALL', stage = 'ALL', sort = 'NEWEST';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'ALL', label: Text(ui(context, '全部'))),
            ButtonSegment(value: 'STOCK', label: Text(ui(context, '現貨'))),
            ButtonSegment(value: 'PREORDER', label: Text(ui(context, '預購'))),
          ],
          selected: {kind},
          onSelectionChanged: (v) => setState(() => kind = v.first),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: stage,
                items: [
                  for (final e in orderStages.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(ui(context, e.value)),
                    ),
                ],
                onChanged: (v) => setState(() => stage = v ?? 'ALL'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: sort,
                items: [
                  for (final e in orderSorts.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(ui(context, e.value)),
                    ),
                ],
                onChanged: (v) => setState(() => sort = v ?? 'NEWEST'),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: PagedView(
          key: ValueKey('$kind/$stage/$sort'),
          load: (page) async => object(
            await ref
                .read(apiProvider)
                .request(
                  'GET',
                  'order-center?kind=$kind&stage=$stage&sort=$sort&page=$page&pageSize=10',
                ),
          ),
          empty: ui(context, '這個篩選條件沒有訂單'),
          item: (j) {
            final preorder = j['kind'] == 'PREORDER';
            final lines = (j['lineCount'] as num?)?.toInt() ?? 1;
            final pending = j['stage'] == 'PENDING_PAYMENT';
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(
                  '${preorder ? ui(context, '預購訂單') : ui(context, '現貨訂單')} · ${uiLabel(context, orderStages, j['stage']) ?? j['stage']}',
                ),
                subtitle: Text(
                  [
                    lines > 1
                        ? ui(context, '{p0} 等 {p1} 款 · 共 {p2} 件', [
                            j['title'] ?? ui(context, '訂單'),
                            lines,
                            j['quantity'],
                          ])
                        : ui(context, '{p0} · 共 {p1} 件', [
                            j['title'] ?? ui(context, '訂單'),
                            j['quantity'],
                          ]),
                    '${twd(j['totalTwd'])} · ${dateLabel(j['createdAt'], context)}',
                    if (j['balanceStatus'] == 'DUE' && j['status'] == 'PAID')
                      j['balanceDueAt'] != null
                          ? ui(context, '訂金已付，待付尾款（{p0} 前）', [
                              dateLabel(j['balanceDueAt'], context),
                            ])
                          : ui(context, '訂金已付，待付尾款')
                    else if (pending && j['expiresAt'] != null)
                      ui(context, '請在 {p0} 前完成付款', [
                        dateLabel(j['expiresAt'], context),
                      ]),
                    if (preorder && j['arrivalFrom'] != null)
                      ui(context, '預計到貨 {p0} ～ {p1}', [
                        dateLabel(j['arrivalFrom'], context),
                        dateLabel(j['arrivalTo'], context),
                      ]),
                    if (j['paymentReviewRequired'] == true)
                      ui(context, '付款通知待人工核對'),
                  ].join('\n'),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(
                  '/orders/${preorder ? 'preorder' : 'stock'}/${j['id']}',
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}

class OrderScreen extends ConsumerWidget {
  final String id;
  final bool preorder;
  const OrderScreen({super.key, required this.id, required this.preorder});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resource = preorder ? 'preorders' : 'orders';
    return RequestView(
      load: () async {
        final api = ref.read(apiProvider);
        final values = await Future.wait([
          api.request('GET', '$resource/$id'),
          api.request('GET', '$resource/$id/mock-payments'),
        ]);
        return {'order': values[0], 'payments': values[1]};
      },
      render: (data, reload) {
        final order = ShopOrder(object(data['order']), preorder: preorder),
            j = order.json;
        final options = object(data['payments']),
            shipping = object(j['shipping']);
        final fulfillment = object(j['fulfillment']),
            paymentItems = objects(options['items']);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            infoCard(preorder ? order.title : ui(context, '現貨訂單'), [
              SelectableText(order.id),
              const SizedBox(height: 12),
              Text(
                statusLabel(order.status, context),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              moneyRow(ui(context, '商品小計'), j['subtotalTwd']),
              moneyRow(ui(context, '運費'), j['shippingTwd']),
              if ((j['discountTwd'] as num? ?? 0) > 0)
                moneyRow(ui(context, '優惠折抵'), -(j['discountTwd'] as num)),
              moneyRow(ui(context, '訂單合計'), order.total, emphasis: true),
              Text(
                ui(context, '建立 {p0}', [dateLabel(j['createdAt'], context)]),
              ),
              if (order.pending)
                Text(
                  ui(context, '付款期限 {p0}', [
                    dateLabel(j['expiresAt'], context),
                  ]),
                ),
              if (j['paidAt'] != null)
                Text(
                  j['paymentMode'] == 'DEPOSIT'
                      ? ui(context, '訂金付款 {p0}', [
                          dateLabel(j['paidAt'], context),
                        ])
                      : ui(context, '付款 {p0}', [
                          dateLabel(j['paidAt'], context),
                        ]),
                ),
            ]),
            if ((j['discountTwd'] as num? ?? 0) > 0)
              OrderDiscounts(
                kind: preorder ? 'PREORDER' : 'STOCK',
                id: id,
                order: j,
              ),
            if ((j['discountTwd'] as num? ?? 0) > 0)
              OrderTenders(kind: preorder ? 'PREORDER' : 'STOCK', id: id),
            // Phase 4：訂金制預購（訂金確保名額，到貨通知後付尾款）
            if (preorder && j['paymentMode'] == 'DEPOSIT')
              infoCard(ui(context, '訂金與尾款'), [
                moneyRow(ui(context, '訂金'), j['depositTwd']),
                moneyRow(ui(context, '尾款'), j['balanceTwd']),
                Text(
                  j['status'] == 'REFUNDED'
                      ? ui(context, '已退款')
                      : j['status'] == 'CANCELLED' || j['status'] == 'EXPIRED'
                      ? ui(context, '未付款，訂單已結束')
                      : {
                              'NOT_DUE': ui(context, '訂金付款後，到貨時通知支付尾款'),
                              'DUE': ui(context, '待付尾款'),
                              'PAID': ui(context, '尾款已付清'),
                            }[j['balanceStatus']] ??
                            '',
                ),
                if (j['balanceStatus'] == 'DUE' &&
                    j['status'] == 'PAID' &&
                    j['balanceDueAt'] != null)
                  Text(
                    ui(context, '尾款期限 {p0}', [
                      dateLabel(j['balanceDueAt'], context),
                    ]),
                  ),
                if (j['balancePaidAt'] != null)
                  Text(
                    ui(context, '尾款付款 {p0}', [
                      dateLabel(j['balancePaidAt'], context),
                    ]),
                  ),
              ], translateTitle: true),
            infoCard(
              ui(context, '商品快照'),
              preorder
                  ? [
                      Text(
                        '${j['productTitle']} · ${j['skuLabel']} × ${j['quantity']}',
                      ),
                      Text(
                        ui(context, '預估到貨 {p0} ～ {p1}', [
                          dateLabel(j['arrivalFrom'], context),
                          dateLabel(j['arrivalTo'], context),
                        ]),
                      ),
                      // 到貨時程異動（只有對外說明與前後日期）
                      for (final s in objects(j['schedule']))
                        Text(
                          ui(
                            context,
                            s['action'] == 'DELAY'
                                ? '延期：{p0} ～ {p1} → {p2} ～ {p3}。{p4}'
                                : '調整：{p0} ～ {p1} → {p2} ～ {p3}。{p4}',
                            [
                              dateLabel(s['arrivalFromBefore'], context),
                              dateLabel(s['arrivalToBefore'], context),
                              dateLabel(s['arrivalFromAfter'], context),
                              dateLabel(s['arrivalToAfter'], context),
                              s['publicReason'],
                            ],
                          ),
                        ),
                    ]
                  : objects(j['items'])
                        .map<Widget>(
                          (item) => Text(
                            '${item['title']} · ${item['label']} × ${item['quantity']}',
                          ),
                        )
                        .toList(),
              translateTitle: true,
            ),
            // Phase 5：出貨單（測試物流）
            if (j['shipment'] != null)
              shipmentCard(object(j['shipment']), id, context),
            infoCard(ui(context, '收件資訊'), [
              Text('${shipping['recipientName']} · ${shipping['phone']}'),
              Text(
                '${shipping['postalCode']} ${shipping['city']}${shipping['district']}${shipping['street']}',
              ),
            ], translateTitle: true),
            infoCard(ui(context, '履約進度'), [
              if (preorder) Text(statusLabel(j['arrivalStatus'], context)),
              Text(
                statusLabel(
                  preorder ? j['fulfillmentStatus'] : fulfillment['status'],
                  context,
                ),
              ),
              if (preorder)
                Text(
                  ui(context, '已分配 {p0} 件', [fulfillment['allocatedQuantity']]),
                ),
              if ((fulfillment['trackingId'] ??
                      fulfillment['trackingNumber']) !=
                  null)
                Text(
                  ui(context, '模擬貨件 {p0}', [
                    fulfillment['trackingId'] ?? fulfillment['trackingNumber'],
                  ]),
                ),
              if (fulfillment['shippedAt'] != null)
                Text(
                  ui(context, '出貨 {p0}', [
                    dateLabel(fulfillment['shippedAt'], context),
                  ]),
                ),
              if (fulfillment['deliveredAt'] != null)
                Text(
                  ui(context, '送達 {p0}', [
                    dateLabel(fulfillment['deliveredAt'], context),
                  ]),
                ),
              if (j['paymentReviewRequired'] == true)
                Text(ui(context, '付款通知待人工核對')),
            ], translateTitle: true),
            if (j['refund'] != null)
              infoCard(ui(context, '退款進度'), [
                Text(
                  ui(context, '模擬全額退款 {p0}', [twd(j['refund']['amountTwd'])]),
                ),
                Text(dateLabel(j['refund']['refundedAt'], context)),
              ], translateTitle: true),
            if (j['returnProgress'] != null)
              infoCard(ui(context, '退貨進度'), [
                Text(statusLabel(j['returnProgress']['status'], context)),
              ], translateTitle: true),
            if (order.pending)
              WriteButton(
                label: ui(context, '取消訂單'),
                action: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ui(context, '取消這筆訂單？')),
                      content: Text(ui(context, '取消後會釋放保留的庫存或預購名額。')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(ui(context, '返回')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(ui(context, '確認取消')),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  await ref.read(writesProvider).run(
                    'POST',
                    '$resource/$id/cancel',
                    {
                      'expectedVersion': order.version,
                      if (preorder) 'requestId': const Uuid().v4(),
                    },
                    replayable: preorder,
                  );
                  reload();
                },
              ),
            const SizedBox(height: 16),
            infoCard(ui(context, '模擬付款'), [
              Text(ui(context, '僅測試交易流程，不會收取款項。')),
              if (options['enabled'] != true) Text(ui(context, '目前未開啟模擬付款')),
              if (options['canStart'] == true)
                WriteButton(
                  label: preorder && j['payNowTwd'] != null
                      ? j['balanceStatus'] == 'DUE' && j['status'] == 'PAID'
                            ? ui(context, '建立尾款模擬付款（{p0}）', [
                                twd(j['payNowTwd']),
                              ])
                            : j['paymentMode'] == 'DEPOSIT'
                            ? ui(context, '建立訂金模擬付款（{p0}）', [
                                twd(j['payNowTwd']),
                              ])
                            : ui(context, '建立模擬付款（{p0}）', [twd(j['payNowTwd'])])
                      : ui(context, '建立模擬付款'),
                  action: () async {
                    await ref.read(writesProvider).run(
                      'POST',
                      '$resource/$id/mock-payments',
                      {
                        'requestId': const Uuid().v4(),
                        'expectedOrderVersion': order.version,
                      },
                      replayable: true,
                    );
                    reload();
                  },
                ),
              ...paymentItems.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p['provider'] == 'ECPAY' ? ui(context, '綠界測試信用卡 · ') : ''}${{'DEPOSIT': ui(context, '訂金 · '), 'BALANCE': ui(context, '尾款 · ')}[p['stage']] ?? ''}${statusLabel(p['status'], context)} · ${twd(p['amountTwd'])}',
                      ),
                      // 綠界（網站建立）的付款不能在 App 模擬，結果以伺服器收到的綠界通知為準
                      if (p['provider'] == 'ECPAY' &&
                          p['status'] == 'INITIATED')
                        Text(ui(context, '此筆為網站發起的綠界測試付款，請在網站完成或等待結果。')),
                      // 舊版或預購付款沒有 provider 欄位，一律視為模擬付款
                      if ((p['provider'] ?? 'MOCK') == 'MOCK' &&
                          p['status'] == 'INITIATED' &&
                          options['enabled'] == true)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final outcome in ['SUCCESS', 'FAILURE'])
                              WriteButton(
                                label: outcome == 'SUCCESS'
                                    ? ui(context, '模擬成功')
                                    : ui(context, '模擬失敗'),
                                action: () async {
                                  await ref.read(writesProvider).run(
                                    'POST',
                                    '${preorder ? 'preorder-payments' : 'mock-payments'}/${p['id']}/simulate',
                                    {
                                      'eventId': const Uuid().v4(),
                                      'outcome': outcome,
                                    },
                                    replayable: true,
                                  );
                                  reload();
                                },
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ], translateTitle: true),
          ],
        );
      },
    );
  }
}

const _shipmentStatus = {
  'WAITING': '準備中',
  'READY': '可出貨',
  'SHIPPED': '已出貨（測試物流）',
  'DELIVERED': '已送達（測試物流）',
  'CANCELLED': '已取消',
};
const _waiting = {
  'FEE': '運費待店長確認',
  'PAYMENT': '等待付款',
  'BALANCE': '等待支付尾款',
  'ARRIVAL': '等待預購到貨',
  'REVIEW': '付款待核對',
};

/// 訂單所屬出貨單：配送方式、目的地、合併寄送的其他訂單、測試貨件號。
Widget shipmentCard(Json s, String orderId, [BuildContext? context]) {
  final d = object(s['destination']);
  final others = objects(s['orders']).where((o) => o['id'] != orderId).toList();
  return infoCard(ui(context, '配送'), [
    Text(
      '${s['methodName']} · ${uiLabel(context, _shipmentStatus, s['status']) ?? s['status']}${s['waitingFor'] != null ? '（${uiLabel(context, _waiting, s['waitingFor']) ?? s['waitingFor']}）' : ''}',
    ),
    if (d['type'] == 'CVS')
      Text(
        ui(context, '取貨門市：{p0} {p1}（測試門市）', [d['storeBrand'], d['storeName']]),
      )
    else
      Text(
        ui(context, '寄送：{p0} {p1}{p2}{p3}', [
          d['postalCode'],
          d['city'],
          d['district'],
          d['street'],
        ]),
      ),
    Text(ui(context, '收件人：{p0} · {p1}', [d['recipientName'], d['phone']])),
    moneyRow(ui(context, '包裹運費'), s['feeTwd']),
    if (others.isNotEmpty)
      Text(ui(context, '與另外 {p0} 張訂單一起寄送，全部可出貨後才寄出', [others.length])),
    if (s['trackingNumber'] != null)
      Text(ui(context, '測試貨件號 {p0}（沒有實際寄送）', [s['trackingNumber']])),
  ], translateTitle: true);
}
