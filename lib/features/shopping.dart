import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'promotions.dart';
import 'display_settings.dart';
import 'translation_notice.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).request('GET', 'cart'),
    render: (data, reload) {
      final cart = object(data),
          items = objects(cart['items']),
          preorders = objects(cart['preorders']);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const UiText(
            '我的購物車',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty && preorders.isEmpty) const UiText('購物車還沒有商品'),
          const ReferenceNotice(),
          if (items.isNotEmpty && preorders.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: UiText(
                '現貨',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ...items.map(
            (line) => infoCard(line['title'], [
              Text(line['label']),
              moneyRow(
                ui(context, '單價'),
                line['unitPriceTwd'],
                reference: true,
              ),
              Text(ui(context, '數量 {p0}', [line['quantity']])),
              if (line['issue'] != null)
                UiText(
                  const {
                        'UNAVAILABLE': '商品已下架',
                        'SOLD_OUT': '暫時售完',
                        'INSUFFICIENT_STOCK': '可售數量不足',
                      }[line['issue']] ??
                      '請重新核對商品',
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final delta in [-1, 1])
                    WriteButton(
                      label: delta == -1
                          ? ui(context, '減少一件')
                          : ui(context, '增加一件'),
                      enabled:
                          (line['quantity'] as int) + delta >= 1 &&
                          (line['quantity'] as int) + delta <= 99,
                      action: () async {
                        await ref.read(writesProvider).run(
                          'PUT',
                          'cart/items/${line['skuId']}',
                          {
                            'quantity': (line['quantity'] as int) + delta,
                            'expectedVersion': cart['version'],
                          },
                        );
                        reload();
                      },
                    ),
                  WriteButton(
                    label: ui(context, '移除'),
                    action: () async {
                      await ref
                          .read(writesProvider)
                          .run(
                            'DELETE',
                            'cart/items/${line['skuId']}?expectedVersion=${cart['version']}',
                            {},
                          );
                      reload();
                    },
                  ),
                ],
              ),
              moneyRow(
                ui(context, '小計'),
                line['lineTotalTwd'],
                reference: true,
              ),
            ], translateTitle: false),
          ),
          if (preorders.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: UiText(
                '預購（結帳時每個批次各成一張訂單）',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ...preorders.map(
            (line) => infoCard(ui(context, '預購 · {p0}', [line['title']]), [
              Text(
                ui(context, '批次：{p0} · {p1}', [
                  line['batchName'],
                  line['label'],
                ]),
              ),
              Text(
                ui(context, '預估到貨 {p0} ～ {p1}', [
                  dateLabel(line['arrivalFrom'], context),
                  dateLabel(line['arrivalTo'], context),
                ]),
              ),
              moneyRow(
                ui(context, '單價'),
                line['unitPriceTwd'],
                reference: true,
              ),
              Text(
                ui(context, '數量 {p0} · 剩餘名額 {p1}', [
                  line['quantity'],
                  line['availableQuota'],
                ]),
              ),
              if (line['issue'] != null)
                UiText(
                  const {
                        'UNAVAILABLE': '預購商品已下架',
                        'CLOSED': '批次已截單或尚未開放',
                        'EXPIRED': '已過預購截止時間',
                        'INSUFFICIENT_QUOTA': '剩餘名額不足，請減少數量',
                      }[line['issue']] ??
                      '請重新核對商品',
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final delta in [-1, 1])
                    WriteButton(
                      label: delta == -1
                          ? ui(context, '減少一件')
                          : ui(context, '增加一件'),
                      enabled:
                          (line['quantity'] as int) + delta >= 1 &&
                          (line['quantity'] as int) + delta <= 100,
                      action: () async {
                        await ref.read(writesProvider).run(
                          'PUT',
                          'cart/preorders/${line['batchId']}',
                          {
                            'quantity': (line['quantity'] as int) + delta,
                            'expectedVersion': cart['version'],
                          },
                        );
                        reload();
                      },
                    ),
                  WriteButton(
                    label: ui(context, '移除'),
                    action: () async {
                      await ref
                          .read(writesProvider)
                          .run(
                            'DELETE',
                            'cart/preorders/${line['batchId']}?expectedVersion=${cart['version']}',
                            {},
                          );
                      reload();
                    },
                  ),
                ],
              ),
              moneyRow(
                ui(context, '小計'),
                line['lineTotalTwd'],
                reference: true,
              ),
            ]),
          ),
          if (preorders.isNotEmpty) ...[
            moneyRow(ui(context, '現貨小計'), cart['subtotalTwd'], reference: true),
            moneyRow(
              ui(context, '預購小計'),
              cart['preorderSubtotalTwd'],
              reference: true,
            ),
          ],
          moneyRow(
            ui(context, '商品合計'),
            cart['totalTwd'] ?? cart['subtotalTwd'],
            emphasis: true,
            reference: true,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                cart['checkoutReady'] == true &&
                    (items.isNotEmpty || preorders.isNotEmpty)
                ? () => context.push('/checkout/stock')
                : null,
            child: const UiText('確認結帳'),
          ),
          const SizedBox(height: 16),
          const UiText('購物車不保留庫存或預購名額。結帳時系統會自動拆成現貨訂單與各預購批次的訂單，並再次確認價格與數量。'),
        ],
      );
    },
  );
}

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});
  Future<bool?> edit(BuildContext context, WidgetRef ref, Json? initial) =>
      showDialog<bool>(
        context: context,
        builder: (_) => AddressEditor(initial: initial),
      );
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).request('GET', 'addresses'),
    render: (data, reload) {
      final addresses = objects(data);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const UiText(
            '收件地址',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: ref.watch(writesProvider).pending != null
                ? null
                : () async {
                    if (await edit(context, ref, null) == true) reload();
                  },
            child: const UiText('新增地址'),
          ),
          if (addresses.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: UiText('請新增一筆收件地址'),
            ),
          ...addresses.map(
            (j) => infoCard(j['recipientName'], [
              Text('${j['phone']}'),
              Text(
                '${j['postalCode']} ${j['city']}${j['district']}${j['street']}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: ref.watch(writesProvider).pending != null
                        ? null
                        : () async {
                            if (await edit(context, ref, j) == true) reload();
                          },
                    child: const UiText('編輯'),
                  ),
                  WriteButton(
                    label: ui(context, '刪除'),
                    action: () async {
                      await ref
                          .read(writesProvider)
                          .run(
                            'DELETE',
                            'addresses/${j['id']}?expectedVersion=${j['version']}',
                            {},
                          );
                      reload();
                    },
                  ),
                ],
              ),
            ]),
          ),
        ],
      );
    },
  );
}

class AddressEditor extends ConsumerStatefulWidget {
  final Json? initial;
  const AddressEditor({super.key, this.initial});
  @override
  ConsumerState<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends ConsumerState<AddressEditor> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  static const labels = {
    'recipientName': '收件人',
    'phone': '電話',
    'postalCode': '郵遞區號',
    'city': '縣市',
    'district': '行政區',
    'street': '詳細地址',
  };
  @override
  void initState() {
    super.initState();
    fields = {
      for (final k in labels.keys)
        k: TextEditingController(text: widget.initial?[k] ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: UiText(widget.initial == null ? '新增收件地址' : '編輯收件地址'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: labels.entries
                .map(
                  (e) => field(
                    fields[e.key]!,
                    e.value,
                    keyboard: e.key == 'phone' || e.key == 'postalCode'
                        ? TextInputType.phone
                        : null,
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return ui(context, '請填寫{p0}', [e.value]);
                      if (e.key == 'phone' &&
                          !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(s)) {
                        return ui(context, '電話需為 8–15 位數字');
                      }
                      if (e.key == 'postalCode' &&
                          !RegExp(r'^[0-9]{3}([0-9]{2}|[0-9]{3})?$')
                              .hasMatch(s)) {
                        return ui(context, '郵遞區號需為 3、5 或 6 位數');
                      }
                      final max = e.key == 'street'
                          ? 200
                          : e.key == 'recipientName'
                          ? 80
                          : 40;
                      return s.length > max ? ui(context, '內容過長') : null;
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: ref.watch(writesProvider).busy
            ? null
            : () => Navigator.pop(context),
        child: const UiText('返回'),
      ),
      WriteButton(
        label: ui(context, '儲存地址'),
        action: () async {
          if (!form.currentState!.validate()) return;
          final id = widget.initial?['id'] ?? const Uuid().v4();
          await ref.read(writesProvider).run('PUT', 'addresses/$id', {
            'expectedVersion': widget.initial?['version'] ?? 0,
            for (final e in fields.entries) e.key: e.value.text.trim(),
          });
          if (context.mounted) Navigator.pop(context, true);
        },
      ),
    ],
  );
}

class CheckoutScreen extends ConsumerStatefulWidget {
  final String? batchId;
  const CheckoutScreen({super.key, this.batchId});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final codeInput = TextEditingController();
  final pointsInput = TextEditingController(text: '0');
  final creditInput = TextEditingController(text: '0');
  int pointsToUse = 0, creditToUse = 0;
  String? tenderError;
  List<String> couponCodes = [];
  List<Json> coupons = [];
  String? codeError;

  String get quotePath => Uri(
    path: 'checkout/quote',
    queryParameters: {
      'shippingMethod': method,
      'deliveryStrategy': strategy,
      'pointsToUse': '$pointsToUse',
      'creditToUse': '$creditToUse',
      if (couponCodes.isNotEmpty) 'couponCodes': couponCodes,
      if (coupons.isNotEmpty)
        'couponIds': coupons.map((j) => j['id'] as String).toList(),
    },
  ).toString();

  void addCode() {
    final code = codeInput.text.trim().toUpperCase();
    setState(() {
      codeError = couponCodes.length >= 3
          ? ui(context, '最多加入 3 個優惠碼')
          : !RegExp(r'^[A-Z0-9][A-Z0-9_-]{2,31}$').hasMatch(code)
          ? ui(context, '優惠碼需為 3–32 位英數字、底線或連字號')
          : couponCodes.contains(code)
          ? ui(context, '已加入此優惠碼')
          : null;
      if (codeError == null) {
        couponCodes = [...couponCodes, code];
        codeInput.clear();
      }
    });
  }

  @override
  void dispose() {
    codeInput.dispose();
    pointsInput.dispose();
    creditInput.dispose();
    super.dispose();
  }

  String? selected;
  int quantity = 1;
  // 配送（Phase 5，只用於購物車結帳）：方式、合併／分開寄、超商測試門市
  String method = 'HOME', strategy = 'SPLIT';
  String? store;
  @override
  void initState() {
    super.initState();
    // 有未確認的統一結帳：畫面顯示原操作的配送選擇（重試送出的就是這份內容）
    final p = ref.read(writesProvider).pending;
    if (widget.batchId == null && p != null && p.path == 'checkout') {
      method = p.body['shippingMethod'] ?? 'HOME';
      strategy = p.body['deliveryStrategy'] ?? 'SPLIT';
      store = p.body['pickupStoreId'];
      pointsToUse = (p.body['pointsToUse'] as num? ?? 0).toInt();
      creditToUse = (p.body['creditToUse'] as num? ?? 0).toInt();
      pointsInput.text = '$pointsToUse';
      creditInput.text = '$creditToUse';
      couponCodes = List<String>.from(p.body['couponCodes'] ?? []);
      coupons = [
        for (final id in p.body['couponIds'] ?? []) {'id': id, 'name': id},
      ];
    }
  }

  @override
  Widget build(BuildContext context) => RequestView(
    // 換配送方式或寄送方式就重新向伺服器報價
    key: ValueKey(quotePath),
    load: () async {
      final api = ref.read(apiProvider);
      final values = await Future.wait([
        api.request('GET', 'addresses'),
        widget.batchId == null
            ? api.request('GET', quotePath)
            : api.publicGet('preorders/${widget.batchId}'),
        if (widget.batchId == null)
          api.request('GET', 'checkout/pickup-stores'),
      ]);
      return {
        'addresses': values[0],
        'purchase': values[1],
        'stores': values.length > 2 ? values[2] : [],
      };
    },
    render: (data, reload) {
      final addresses = objects(data['addresses']).map(Address.new).toList(),
          purchase = object(data['purchase']);
      final preorder = widget.batchId != null;
      final selectedAddress =
          addresses.where((a) => a.id == selected).firstOrNull ??
          addresses.firstOrNull;
      final groups = preorder ? <Json>[] : objects(purchase['groups']);
      final subtotal = preorder
          ? (purchase['priceTwd'] as num) * quantity
          : purchase['totalTwd'] as num;
      final valid = preorder
          ? purchase['orderingEnabled'] == true &&
                quantity <= (purchase['availableQuota'] as int)
          : purchase['ready'] == true &&
                groups.isNotEmpty &&
                (method != 'CVS' || store != null);
      final stores = objects(data['stores']);
      // 有任何未確認寫入時凍結配送選擇；未確認的結帳顯示原操作金額
      final pendingCheckout = ref.watch(writesProvider).pending;
      final locked = pendingCheckout != null;
      final restoring =
          !preorder &&
          pendingCheckout != null &&
          pendingCheckout.path == 'checkout';
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          UiText(
            preorder ? '預購結帳' : '結帳',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          infoCard(ui(context, '發票'), [
            const UiText('若啟用模擬發票自動開立，將使用付款完成時的發票設定；預購訂金制於付清尾款時開立。'),
            OutlinedButton(
              onPressed: () => context.push('/account/invoice-profile'),
              child: const UiText('發票設定'),
            ),
          ], translateTitle: true),
          infoCard(ui(context, '確認商品'), [
            if (preorder) ...[
              TranslationNotice(
                data: purchase,
                fields: const ['name', 'productTitle'],
              ),
              const UiText(cartCouponNotice),
              Text('${purchase['productTitle']} · ${purchase['skuLabel']}'),
              Text('${purchase['name']}'),
              DropdownButtonFormField<int>(
                initialValue: quantity,
                decoration: InputDecoration(labelText: ui(context, '數量')),
                items: List.generate(
                  100,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text(ui(context, '{p0} 件', [i + 1])),
                  ),
                ),
                onChanged: ref.watch(writesProvider).pending != null
                    ? null
                    : (v) => setState(() => quantity = v!),
              ),
              Text(
                ui(context, '預估到貨 {p0} ～ {p1}', [
                  dateLabel(purchase['arrivalFrom'], context),
                  dateLabel(purchase['arrivalTo'], context),
                ]),
              ),
              if (purchase['paymentMode'] == 'DEPOSIT')
                Text(
                  ui(context, '訂金制：現在付訂金 {p0}，尾款到貨通知後 {p1} 天內支付', [
                    twd((purchase['depositTwd'] as num) * quantity),
                    purchase['balanceDays'],
                  ]),
                ),
            ] else ...[
              if (groups.length > 1)
                Text(
                  ui(
                    context,
                    '這次結帳會拆成 {p0} 張訂單：現貨一張、每個預購批次各一張，各自付款，依所選寄送方式出貨。',
                    [groups.length],
                  ),
                ),
              for (final g in groups) ...[
                const SizedBox(height: 8),
                Text(
                  g['kind'] == 'PREORDER'
                      ? ui(context, '預購 · {p0}', [g['title']])
                      : ui(context, '現貨訂單'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  g['arrivalFrom'] != null
                      ? ui(context, '預估到貨 {p0} ～ {p1}', [
                          dateLabel(g['arrivalFrom'], context),
                          dateLabel(g['arrivalTo'], context),
                        ])
                      : (purchase['deliveryStrategy'] ?? strategy) ==
                                'COMBINED' &&
                            groups.length > 1
                      ? ui(context, '付款後等預購到齊一起寄出')
                      : ui(context, '付款後出貨'),
                ),
                ...objects(g['lines']).map(
                  (j) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${j['title']} · ${j['label']} × ${j['quantity']} — ${twd(j['lineTotalTwd'])}${j['issue'] != null ? ui(context, '（無法下單）') : ''}',
                    ),
                  ),
                ),
                if (!restoring && (g['discountTwd'] as num? ?? 0) > 0)
                  moneyRow(
                    ui(context, '優惠折抵'),
                    -(g['discountTwd'] as num),
                    reference: true,
                  ),
                if (!restoring && (g['pointsTwd'] as num? ?? 0) > 0)
                  moneyRow(
                    ui(context, '點數折抵'),
                    -(g['pointsTwd'] as num),
                    reference: true,
                  ),
                if (!restoring && (g['creditTwd'] as num? ?? 0) > 0)
                  moneyRow(
                    ui(context, '購物金折抵'),
                    -(g['creditTwd'] as num),
                    reference: true,
                  ),
                moneyRow(ui(context, '這張訂單'), g['totalTwd'], reference: true),
                if ((g['payLaterTwd'] as num? ?? 0) > 0)
                  Text(
                    ui(context, '訂金制：現在付 {p0}，尾款 {p1} 到貨通知後支付', [
                      twd(g['payNowTwd']),
                      twd(g['payLaterTwd']),
                    ]),
                  ),
              ],
            ],
          ], translateTitle: true),
          if (!preorder)
            infoCard(ui(context, '優惠券與優惠碼'), [
              const UiText('優惠碼與會員券各最多 3 個，折抵以伺服器報價為準。'),
              TextField(
                controller: codeInput,
                enabled: !locked && couponCodes.length < 3,
                decoration: InputDecoration(
                  labelText: ui(context, '優惠碼'),
                  errorText: codeError == null ? null : ui(context, codeError!),
                ),
                onSubmitted: locked ? null : (_) => addCode(),
              ),
              OutlinedButton(
                onPressed: locked || couponCodes.length >= 3 ? null : addCode,
                child: const UiText('加入優惠碼'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final code in couponCodes)
                    InputChip(
                      label: Text(code),
                      onDeleted: locked
                          ? null
                          : () => setState(
                              () => couponCodes = couponCodes
                                  .where((c) => c != code)
                                  .toList(),
                            ),
                    ),
                ],
              ),
              OutlinedButton(
                onPressed: locked
                    ? null
                    : () async {
                        final values = await pickCoupons(context, coupons);
                        if (!mounted ||
                            values == null ||
                            ref.read(writesProvider).pending != null) {
                          return;
                        }
                        setState(() => coupons = values);
                      },
                child: const UiText('選擇優惠券'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final coupon in coupons)
                    InputChip(
                      label: Text(coupon['name']),
                      onDeleted: locked
                          ? null
                          : () => setState(
                              () => coupons = coupons
                                  .where((c) => c['id'] != coupon['id'])
                                  .toList(),
                            ),
                    ),
                ],
              ),
              if (!restoring) ...[
                for (final p in objects(
                  object(purchase['promotions'] ?? {})['applied'] ?? [],
                )) ...[
                  Text(
                    ui(context, '已套用：{p0}{p1}', [
                      p['name'],
                      p['code'] != null ? '（${p['code']}）' : '',
                    ]),
                  ),
                  moneyRow(
                    ui(context, '商品折抵'),
                    p['goodsDiscountTwd'],
                    reference: true,
                  ),
                  moneyRow(
                    ui(context, '運費折抵'),
                    p['shippingDiscountTwd'],
                    reference: true,
                  ),
                ],
                for (final p in objects(
                  object(purchase['promotions'] ?? {})['rejected'] ?? [],
                ))
                  Text(
                    ui(context, '未套用：{p0}：{p1}', [
                      p['name'] ?? p['code'] ?? ui(context, '優惠券'),
                      p['reason'],
                    ]),
                  ),
              ],
            ], translateTitle: true),
          if (!preorder)
            infoCard(ui(context, '點數與購物金'), [
              const UiText(
                '1 點折 1 元；先折點數再折購物金。實際可用量以報價為準，訂金制僅折尾款，每張訂單至少應付 1 元。',
              ),
              for (final isPoints in [true, false]) ...[
                UiText(
                  isPoints
                      ? ui(context, '點數餘額：{p0} 點', [
                          purchase['pointsBalance'] ?? 0,
                        ])
                      : ui(context, '購物金餘額：{p0}', [
                          twd(purchase['creditBalance']),
                        ]),
                ),
                TextField(
                  controller: isPoints ? pointsInput : creditInput,
                  enabled: !locked,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: ui(context, isPoints ? '使用點數' : '使用購物金'),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                TextButton(
                  onPressed: locked
                      ? null
                      : () {
                          final balance =
                              (purchase[isPoints
                                              ? 'pointsBalance'
                                              : 'creditBalance']
                                          as num? ??
                                      0)
                                  .toInt()
                                  .clamp(0, 99999999);
                          setState(() {
                            (isPoints ? pointsInput : creditInput).text =
                                '$balance';
                            if (isPoints) {
                              pointsToUse = balance;
                            } else {
                              creditToUse = balance;
                            }
                            tenderError = null;
                          });
                        },
                  child: Text(
                    ui(context, '全部使用{p0}', [
                      ui(context, isPoints ? '點數' : '購物金'),
                    ]),
                  ),
                ),
              ],
              if (tenderError != null) UiText(tenderError!),
              OutlinedButton(
                onPressed: locked
                    ? null
                    : () {
                        final points = int.tryParse(pointsInput.text.trim());
                        final credit = int.tryParse(creditInput.text.trim());
                        setState(() {
                          if (points == null ||
                              credit == null ||
                              points < 0 ||
                              credit < 0 ||
                              points > 99999999 ||
                              credit > 99999999) {
                            tenderError = ui(context, '請輸入 0–99999999 的整數');
                            return;
                          }
                          tenderError = null;
                          pointsToUse = points;
                          creditToUse = credit;
                          pointsInput.text = '$points';
                          creditInput.text = '$credit';
                        });
                      },
                child: const UiText('更新折抵報價'),
              ),
              if (pointsInput.text != '$pointsToUse' ||
                  creditInput.text != '$creditToUse')
                const UiText('折抵輸入已變更，請先更新折抵報價。'),
            ], translateTitle: true),
          infoCard(ui(context, '收件地址'), [
            if (selectedAddress != null)
              DropdownButtonFormField<String>(
                initialValue: selectedAddress.id,
                isExpanded: true,
                items: addresses
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(a.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: ref.watch(writesProvider).pending != null
                    ? null
                    : (v) => setState(() => selected = v),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                await context.push('/addresses');
                reload();
              },
              child: const UiText('管理收件地址'),
            ),
          ], translateTitle: true),
          if (!preorder)
            infoCard(ui(context, '配送方式'), [
              for (final m in objects(purchase['methods']))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    method == m['code']
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text('${m['name']}'),
                  subtitle: Text(
                    m['enabled'] == true
                        ? m['freeThresholdTwd'] != null
                              ? ui(context, '運費 {p0}，滿 {p1} 免運', [
                                  twd(m['feeTwd']),
                                  twd(m['freeThresholdTwd']),
                                ])
                              : ui(context, '運費 {p0}', [twd(m['feeTwd'])])
                        : ui(context, '暫停使用'),
                  ),
                  enabled: m['enabled'] == true,
                  onTap: locked
                      ? null
                      : () => setState(() {
                          method = m['code'];
                          if (method != 'CVS') store = null;
                        }),
                ),
              if (method == 'CVS')
                DropdownButtonFormField<String>(
                  initialValue: store,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: ui(context, '取貨門市（測試門市）'),
                  ),
                  items: stores
                      .map(
                        (s) => DropdownMenuItem(
                          value: s['storeId'] as String,
                          child: Text(
                            '${s['brandName']} ${s['storeName']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: locked ? null : (v) => setState(() => store = v),
                ),
              if (groups.length > 1) ...[
                const SizedBox(height: 8),
                const UiText(
                  '寄送方式',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final s in [
                  [
                    'SPLIT',
                    ui(context, '分開寄'),
                    ui(context, '現貨先寄，預購到貨再各自寄出（各自計運費）'),
                  ],
                  [
                    'COMBINED',
                    ui(context, '一起寄'),
                    ui(context, '全部到齊後一次寄出（只算一次運費）'),
                  ],
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      strategy == s[0]
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    title: UiText(s[1]),
                    subtitle: UiText(s[2]),
                    onTap: locked
                        ? null
                        : () => setState(() => strategy = s[0]),
                  ),
              ],
              Text(
                ui(context, '共 {p0} 個包裹。出貨與配送為測試物流，不會實際寄送。', [
                  objects(purchase['shipments']).length,
                ]),
              ),
            ], translateTitle: true),
          infoCard(ui(context, '金額確認'), [
            const ReferenceNotice(),
            if (groups.length > 1)
              Text(ui(context, '訂單數 {p0} 張', [groups.length])),
            // 未確認的結帳：購物車可能已被原操作清空，只顯示原操作金額，不混用即時明細
            if (!restoring) ...[
              moneyRow(
                ui(context, '商品小計'),
                preorder ? subtotal : purchase['subtotalTwd'],
                reference: true,
              ),
              moneyRow(
                ui(context, '運費'),
                preorder ? 0 : purchase['shippingTwd'],
                reference: true,
              ),
              if (!preorder)
                moneyRow(
                  ui(context, '優惠折抵'),
                  -(purchase['discountTwd'] as num? ?? 0),
                  reference: true,
                ),
              if (!preorder) ...[
                moneyRow(
                  ui(context, '點數折抵'),
                  -(purchase['pointsTwd'] as num? ?? 0),
                  reference: true,
                ),
                moneyRow(
                  ui(context, '購物金折抵'),
                  -(purchase['creditTwd'] as num? ?? 0),
                  reference: true,
                ),
              ],
              if (!preorder && purchase['payNowTwd'] != null)
                moneyRow(
                  ui(context, '現在應付'),
                  purchase['payNowTwd'],
                  reference: true,
                ),
              if (!preorder && (purchase['payLaterTwd'] as num? ?? 0) > 0)
                moneyRow(
                  ui(context, '之後應付尾款'),
                  purchase['payLaterTwd'],
                  reference: true,
                ),
            ],
            if (restoring) const UiText('上一筆結帳結果未確認：請用原編號核對／重試，金額與配送以原操作為準。'),
            if (restoring) ...[
              moneyRow(
                ui(context, '原操作點數折抵'),
                -(pendingCheckout.body['pointsToUse'] as num? ?? 0),
                reference: true,
              ),
              moneyRow(
                ui(context, '原操作購物金折抵'),
                -(pendingCheckout.body['creditToUse'] as num? ?? 0),
                reference: true,
              ),
            ],
            if (restoring)
              moneyRow(
                ui(context, '原操作應付金額'),
                pendingCheckout.body['expectedTotalTwd'],
                emphasis: true,
                reference: true,
              )
            else
              moneyRow(
                ui(context, '合計'),
                subtotal,
                emphasis: true,
                reference: true,
              ),
          ], translateTitle: true),
          const UiText(
            '付款為模擬流程（訂金制預購先付訂金，到貨通知後付尾款）。訂單建立後保留 30 分鐘，預購不晚於截單時間；多張訂單會一起建立，任一張無法建立就全部不建立。',
          ),
          const SizedBox(height: 16),
          WriteButton(
            label: ui(context, '建立訂單'),
            enabled:
                valid &&
                selectedAddress != null &&
                (preorder ||
                    (pointsInput.text == '$pointsToUse' &&
                        creditInput.text == '$creditToUse')),
            action: () async {
              final body = <String, dynamic>{
                'requestId': const Uuid().v4(),
                'addressId': selectedAddress!.id,
                'addressVersion': selectedAddress.version,
                if (preorder) ...{
                  'expectedSubtotalTwd': subtotal,
                  'batchId': widget.batchId,
                  'quantity': quantity,
                } else ...{
                  'cartVersion': purchase['cartVersion'],
                  'expectedTotalTwd': subtotal,
                  'shippingMethod': method,
                  'deliveryStrategy': purchase['deliveryStrategy'] ?? strategy,
                  // Always submit the server's capped values, never the raw inputs.
                  'pointsToUse': purchase['pointsTwd'] ?? 0,
                  'creditToUse': purchase['creditTwd'] ?? 0,
                  if (method == 'CVS') 'pickupStoreId': store,
                  if (couponCodes.isNotEmpty)
                    'couponCodes': List<String>.of(couponCodes),
                  if (coupons.isNotEmpty)
                    'couponIds': coupons.map((j) => j['id']).toList(),
                },
              };
              final Json result;
              try {
                result = object(
                  await ref
                      .read(writesProvider)
                      .run(
                        'POST',
                        preorder ? 'preorders' : 'checkout',
                        body,
                        replayable: true,
                      ),
                );
              } on ShopError catch (e) {
                if (!preorder && e.status == 409) {
                  // 已知未成立，重讀含原優惠選擇的報價；不自動重新下單。
                  reload();
                  throw ShopError(
                    e.detail ?? e.message,
                    status: e.status,
                    translateMessage: e.detail == null && e.translateMessage,
                  );
                }
                rethrow;
              }
              if (!context.mounted) return;
              if (preorder) {
                context.go('/orders/preorder/${object(result['order'])['id']}');
                return;
              }
              final placed = objects(result['orders']);
              // 一張訂單直接到詳情付款；拆成多張時到統一訂單中心的待付款
              if (placed.length == 1) {
                context.go(
                  '/orders/${placed.first['kind'] == 'PREORDER' ? 'preorder' : 'stock'}/${placed.first['id']}',
                );
              } else {
                message(
                  context,
                  ui(context, '已建立 {p0} 張訂單，請逐一付款', [placed.length]),
                );
                context.go('/orders');
              }
            },
          ),
        ],
      );
    },
  );
}
