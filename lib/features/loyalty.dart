import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'finance.dart';

const loyaltyKinds = {
  'EARN': '消費回饋',
  'REDEEM': '結帳折抵',
  'RELEASE': '取消歸還',
  'RESTORE': '退款歸還',
  'CLAWBACK': '退款收回',
  'EXPIRE': '點數到期',
  'BIRTHDAY': '生日禮',
  'REFERRAL': '推薦獎勵',
  'ADJUST': '人工調整',
};

class MemberCenterScreen extends ConsumerStatefulWidget {
  const MemberCenterScreen({super.key});
  @override
  ConsumerState<MemberCenterScreen> createState() => _MemberCenterScreenState();
}

class _MemberCenterScreenState extends ConsumerState<MemberCenterScreen> {
  final birthday = TextEditingController();
  final referral = TextEditingController();

  @override
  void dispose() {
    birthday.dispose();
    referral.dispose();
    super.dispose();
  }

  Future<void> save(
    String method,
    String path,
    Json body,
    VoidCallback reload,
  ) async {
    try {
      // These set-once operations have no requestId contract. Unknown results
      // must be read and confirmed; they must never be automatically replayed.
      await ref.read(writesProvider).run(method, path, body);
    } on ShopError catch (e) {
      if (e.status == 409) reload();
      throw ShopError(
        e.detail ?? e.message,
        status: e.status,
        uncertain: e.uncertain,
        translateMessage: e.detail == null && e.translateMessage,
      );
    }
    if (!mounted) return;
    birthday.clear();
    referral.clear();
    reload();
  }

  @override
  Widget build(BuildContext context) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () => ref.read(apiProvider).request('GET', 'loyalty'),
    render: (data, reload) {
      final j = object(data);
      final tier = object(j['tier'] ?? {});
      final next = object(j['nextTier'] ?? {});
      final threshold = next['thresholdTwd'] as num? ?? 0;
      final spend = j['spendTwd'] as num? ?? 0;
      final locked = ref.watch(writesProvider).pending != null;
      final editable = j['birthdayEditable'] == true && j['birthday'] == null;
      final code = j['referralCode'] as String?;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(ui(context, '會員權益中心'), style: TextStyle(fontSize: 28)),
          const InvoiceAccountLinks(),
          if (j['enabled'] != true)
            Text(ui(context, '會員點數功能尚未啟用，目前無法使用點數與購物金折抵。')),
          infoCard(ui(context, '會員等級'), [
            Text(
              tier['name'] ?? ui(context, '未分級'),
              style: const TextStyle(fontSize: 24),
            ),
            if (j['tierValidUntil'] != null)
              Text(
                ui(context, '等級有效至 {p0}', [
                  dateLabel(j['tierValidUntil'], context),
                ]),
              ),
            Text(ui(context, '近 365 天淨消費：{p0}', [twd(spend)])),
            if (tier.isNotEmpty) ...[
              Text(
                ui(context, '消費回饋 {p0}% 點數', [
                  (tier['pointRateBp'] as num? ?? 0) / 100,
                ]),
              ),
              Text(ui(context, '生日禮 {p0} 點', [tier['birthdayPoints'] ?? 0])),
              if (tier['benefits'] != null) Text(tier['benefits']),
            ],
            if (next.isNotEmpty) ...[
              Text(
                ui(context, '距離 {p0} 尚差 {p1}', [
                  next['name'],
                  twd(j['nextTierGapTwd']),
                ]),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: threshold > 0 ? (spend / threshold).clamp(0.0, 1.0) : 1,
              ),
            ] else if (tier.isNotEmpty)
              Text(ui(context, '目前已達最高等級')),
          ], translateTitle: true),
          infoCard(ui(context, '點數與購物金'), [
            Text(ui(context, '點數餘額：{p0} 點', [j['pointsBalance']])),
            Text(ui(context, '1 點折 1 元')),
            if ((j['pointsExpiringSoon'] as num? ?? 0) > 0)
              Text(ui(context, '30 天內將到期：{p0} 點', [j['pointsExpiringSoon']])),
            if (j['nextExpiryAt'] != null)
              Text(
                ui(context, '最近到期日：{p0}', [
                  dateLabel(j['nextExpiryAt'], context),
                ]),
              ),
            moneyRow(ui(context, '購物金餘額'), j['creditBalance']),
            Text(ui(context, '購物金不會到期，不能儲值、提領或轉讓。')),
          ], translateTitle: true),
          infoCard(ui(context, '生日'), [
            Text(ui(context, '生日只能設定一次，如需更正請聯絡客服。')),
            if (j['birthday'] != null)
              Text(
                ui(context, '已設定生日：{p0}', [dateLabel(j['birthday'], context)]),
              ),
            TextField(
              controller: birthday,
              enabled: editable && !locked,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: ui(context, '生日（YYYY-MM-DD）'),
              ),
            ),
            WriteButton(
              label: editable ? ui(context, '設定生日') : ui(context, '生日已設定'),
              enabled: editable,
              action: () async {
                final value = birthday.text.trim();
                final parsed = DateTime.tryParse(value);
                if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
                    parsed == null ||
                    parsed.toIso8601String().substring(0, 10) != value) {
                  throw ShopError(ui(context, '請輸入有效生日（YYYY-MM-DD）'));
                }
                await save('PUT', 'birthday', {'birthday': value}, reload);
              },
            ),
          ], translateTitle: true),
          infoCard(ui(context, '推薦好友'), [
            if (code != null) ...[
              SelectableText(ui(context, '我的推薦碼：{p0}', [code])),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (context.mounted) message(context, ui(context, '已複製推薦碼'));
                },
                icon: const Icon(Icons.copy),
                label: Text(ui(context, '複製推薦碼')),
              ),
            ] else
              WriteButton(
                label: ui(context, '產生我的推薦碼'),
                enabled: j['enabled'] == true,
                action: () => save('GET', 'referral', {}, reload),
              ),
            Text(
              ui(context, '註冊 30 天內、首次付款前可填寫一次推薦碼，不能使用自己的碼。推薦獎勵於首次付款成功後發放。'),
            ),
            if (j['referralAvailable'] == true) ...[
              TextField(
                controller: referral,
                enabled: !locked && j['enabled'] == true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: ui(context, '好友推薦碼')),
              ),
              WriteButton(
                label: ui(context, '套用推薦碼'),
                enabled: j['enabled'] == true,
                action: () async {
                  final value = referral.text.trim().toUpperCase();
                  if (!RegExp(r'^F[A-Z0-9]{7}$').hasMatch(value)) {
                    throw ShopError(ui(context, '推薦碼格式不正確'));
                  }
                  await save('POST', 'referral', {'code': value}, reload);
                },
              ),
            ] else
              Text(ui(context, '目前無法填寫推薦碼')),
          ], translateTitle: true),
          const LoyaltyLedger(),
        ],
      );
    },
  );
}

class LoyaltyLedger extends ConsumerStatefulWidget {
  const LoyaltyLedger({super.key});
  @override
  ConsumerState<LoyaltyLedger> createState() => _LoyaltyLedgerState();
}

class _LoyaltyLedgerState extends ConsumerState<LoyaltyLedger> {
  String account = 'POINTS';
  int page = 1;
  @override
  Widget build(BuildContext context) => infoCard(ui(context, '帳戶明細'), [
    DefaultTabController(
      length: 2,
      child: TabBar(
        tabs: [
          Tab(text: ui(context, '點數明細')),
          Tab(text: ui(context, '購物金明細')),
        ],
        onTap: (i) => setState(() {
          account = i == 0 ? 'POINTS' : 'CREDIT';
          page = 1;
        }),
      ),
    ),
    RequestView(
      key: ValueKey('$account/$page/${ref.watch(writesProvider).revision}'),
      load: () => ref
          .read(apiProvider)
          .request(
            'GET',
            'loyalty/entries?account=$account&page=$page&pageSize=20',
          ),
      render: (data, reload) {
        final entries = objects(data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (entries.isEmpty) Text(ui(context, '目前沒有帳戶明細')),
            for (final e in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  uiLabel(context, loyaltyKinds, e['kind']) ??
                      ui(context, '帳戶異動'),
                ),
                subtitle: Text(
                  [
                    dateLabel(e['createdAt'], context),
                    ui(context, '異動後餘額：{p0}', [e['balanceAfter']]),
                    if (e['remaining'] != null)
                      ui(context, '剩餘點數：{p0}', [e['remaining']]),
                    if (e['expiresAt'] != null)
                      ui(context, '到期日：{p0}', [
                        dateLabel(e['expiresAt'], context),
                      ]),
                    if (e['note'] != null) '${e['note']}',
                  ].join('\n'),
                ),
                trailing: Text(
                  '${(e['delta'] as num) > 0 ? '+' : ''}${e['delta']}',
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: page > 1 ? () => setState(() => page--) : null,
                  child: Text(ui(context, '上一頁')),
                ),
                Text(ui(context, '第 {p0} 頁', [page])),
                TextButton(
                  onPressed: entries.length == 20
                      ? () => setState(() => page++)
                      : null,
                  child: Text(ui(context, '下一頁')),
                ),
              ],
            ),
          ],
        );
      },
    ),
  ], translateTitle: true);
}

class OrderTenders extends ConsumerWidget {
  final String kind, id;
  const OrderTenders({super.key, required this.kind, required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      infoCard(ui(context, '點數與購物金折抵明細'), [
        RequestView(
          key: ValueKey('$kind/$id'),
          load: () => ref
              .read(apiProvider)
              .request('GET', 'order-tenders/$kind/${Uri.encodeComponent(id)}'),
          render: (data, reload) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (objects(data).isEmpty) Text(ui(context, '沒有點數或購物金折抵')),
              for (final e in objects(data)) ...[
                moneyRow(
                  e['account'] == 'POINTS'
                      ? ui(context, '點數折抵')
                      : ui(context, '購物金折抵'),
                  -(e['amountTwd'] as num),
                ),
                if (e['reversed'] == true) Text(ui(context, '已歸還')),
              ],
            ],
          ),
        ),
      ], translateTitle: true);
}
