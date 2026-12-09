import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'engagement.dart';

const supportCategories = {
  'ORDER': '訂單',
  'PREORDER': '預購',
  'SHIPPING': '配送',
  'RETURN_DEFECT': '退換貨／瑕疵',
  'PAYMENT': '付款',
  'ACCOUNT': '帳號',
  'PRODUCT': '商品',
  'OTHER': '其他',
};
const supportStatuses = {
  'WAITING_STAFF': '等待客服回覆',
  'WAITING_CUSTOMER': '客服已回覆',
  'RESOLVED': '已解決',
  'CLOSED': '已結案',
};

class SupportTicketsScreen extends ConsumerStatefulWidget {
  const SupportTicketsScreen({super.key});
  @override
  ConsumerState<SupportTicketsScreen> createState() => _SupportTicketsState();
}

class _SupportTicketsState extends ConsumerState<SupportTicketsScreen> {
  int revision = 0;
  @override
  Widget build(BuildContext context) => EngagementList(
    key: ValueKey('$revision-${ref.watch(writesProvider).revision}'),
    title: ui(context, '客服中心'),
    empty: ui(context, '目前沒有客服單'),
    load: (page) async => object(
      await ref
          .read(apiProvider)
          .request('GET', 'support-tickets?page=$page&pageSize=20'),
    ),
    actions: [
      OutlinedButton(
        onPressed: () => context.push('/account/support-ai'),
        child: Text(ui(context, '政策助理（實驗）')),
      ),
      OutlinedButton(
        onPressed: () async {
          await context.push('/account/support-tickets/new');
          if (mounted) setState(() => revision++);
        },
        child: Text(ui(context, '建立客服單')),
      ),
    ],
    item: (ticket, reload) => Card(
      child: ListTile(
        title: Text(ticket['subject']),
        subtitle: Text(
          '${uiLabel(context, supportStatuses, ticket['status']) ?? ticket['status']} · ${uiLabel(context, supportCategories, ticket['category']) ?? ticket['category']}\n${dateLabel(ticket['updatedAt'], context)}',
        ),
        onTap: () async {
          await context.push(
            '/account/support-tickets/${Uri.encodeComponent(ticket['id'] as String)}',
          );
          reload();
        },
      ),
    ),
  );
}

class PolicyAssistantScreen extends ConsumerStatefulWidget {
  const PolicyAssistantScreen({super.key});
  @override
  ConsumerState<PolicyAssistantScreen> createState() => _PolicyAssistantState();
}

class _PolicyAssistantState extends ConsumerState<PolicyAssistantScreen> {
  final _form = GlobalKey<FormState>();
  final _question = TextEditingController();
  bool _busy = false;
  Json? _result;
  String? _error;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_busy || !_form.currentState!.validate()) return;
    final question = _question.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _result = null;
      _error = null;
    });
    try {
      final result = object(await ref.read(apiProvider).askPolicy(question));
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ShopError
              ? shopErrorText(context, e)
              : ui(context, '無法取得回答，請稍後重試'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(ui(context, '政策助理（實驗）'), style: TextStyle(fontSize: 24)),
          Text(ui(context, '僅依已發布的政策回答，不查詢訂單。此頁不保存問答紀錄。')),
          const SizedBox(height: 16),
          TextFormField(
            controller: _question,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: ui(context, '政策問題'),
              border: OutlineInputBorder(),
            ),
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            validator: (value) {
              final length = (value ?? '').trim().runes.length;
              return length < 2 || length > 500
                  ? ui(context, '請輸入 2–500 字的問題')
                  : null;
            },
            onChanged: (_) => setState(() {
              _result = null;
              _error = null;
            }),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _ask,
            child: Text(ui(context, '詢問政策助理')),
          ),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (_error != null) Text(_error!),
          if (result != null) ...[
            if (result['answered'] == true) ...[
              infoCard(ui(context, '回答'), [
                SelectableText(result['answer'] as String? ?? ''),
              ], translateTitle: true),
              for (final citation in objects(result['citations']))
                Card(
                  child: ListTile(
                    title: Text(
                      citation['title'] as String? ?? ui(context, '政策'),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ui(context, '版本：{p0}', [citation['revision']])),
                        Text(citation['excerpt'] as String? ?? ''),
                      ],
                    ),
                    onTap:
                        citation['slug'] is String &&
                            (citation['slug'] as String).isNotEmpty
                        ? () => context.push(
                            '/account/site-pages/${Uri.encodeComponent(citation['slug'] as String)}',
                          )
                        : null,
                  ),
                ),
            ] else ...[
              Text(ui(context, '找不到相關政策內容')),
              Text(ui(context, '請前往客服中心取得協助；訪客需先登入才能建立客服單。')),
              OutlinedButton(
                onPressed: () => context.push('/account/support-tickets'),
                child: Text(ui(context, '前往客服中心')),
              ),
            ],
            Text(
              result['disclaimer'] as String? ??
                  ui(context, 'AI 依政策頁整理，內容以政策頁原文為準'),
            ),
          ],
        ],
      ),
    );
  }
}

class NewSupportTicketScreen extends ConsumerStatefulWidget {
  const NewSupportTicketScreen({super.key});
  @override
  ConsumerState<NewSupportTicketScreen> createState() =>
      _NewSupportTicketState();
}

class _NewSupportTicketState extends ConsumerState<NewSupportTicketScreen> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController(), body = TextEditingController();
  String category = 'ORDER';
  Json? order;
  @override
  void dispose() {
    subject.dispose();
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(ui(context, '建立客服單'), style: TextStyle(fontSize: 24)),
        DropdownButtonFormField<String>(
          initialValue: category,
          decoration: InputDecoration(labelText: ui(context, '類別')),
          items: [
            for (final e in supportCategories.entries)
              DropdownMenuItem(value: e.key, child: Text(ui(context, e.value))),
          ],
          onChanged: (value) => setState(() => category = value ?? 'ORDER'),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: subject,
          decoration: InputDecoration(labelText: ui(context, '主旨')),
          maxLength: 120,
          validator: (v) =>
              v == null || v.trim().isEmpty ? ui(context, '請填寫主旨') : null,
        ),
        supportBodyField(body, ui(context, '內容'), context),
        Text(
          order == null
              ? ui(context, '未關聯訂單（選填）')
              : order!['kind'] == 'PREORDER'
              ? ui(context, '關聯預購訂單：{p0}', [order!['id']])
              : ui(context, '關聯現貨訂單：{p0}', [order!['id']]),
        ),
        OutlinedButton(
          onPressed: () async {
            final selected = await showModalBottomSheet<Json>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const FractionallySizedBox(
                heightFactor: .8,
                child: _OrderPicker(),
              ),
            );
            if (selected != null && mounted) setState(() => order = selected);
          },
          child: Text(ui(context, '選擇關聯訂單')),
        ),
        if (order != null)
          TextButton(
            onPressed: () => setState(() => order = null),
            child: Text(ui(context, '移除關聯')),
          ),
        WriteButton(
          label: ui(context, '送出客服單'),
          action: () async {
            if (!form.currentState!.validate()) return;
            final result = object(
              await ref.read(writesProvider).run('POST', 'support-tickets', {
                'requestId': const Uuid().v4(),
                'category': category,
                'subject': subject.text.trim(),
                'body': body.text.trim(),
                if (order != null)
                  (order!['kind'] == 'PREORDER'
                          ? 'preorderOrderId'
                          : 'orderId'):
                      order!['id'],
              }, replayable: true),
            );
            if (context.mounted) {
              final ticket = object(object(result['current'])['ticket']);
              context.replace(
                '/account/support-tickets/${Uri.encodeComponent(ticket['id'] as String)}',
              );
            }
          },
        ),
      ],
    ),
  );
}

class _OrderPicker extends ConsumerWidget {
  const _OrderPicker();
  @override
  Widget build(BuildContext context, WidgetRef ref) => SafeArea(
    child: Column(
      children: [
        Text(ui(context, '選擇本人訂單'), style: TextStyle(fontSize: 20)),
        Text(ui(context, '找不到訂單時可返回，不關聯訂單也能送出。')),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(ui(context, '返回')),
        ),
        Expanded(
          child: PagedView(
            load: (page) async => object(
              await ref
                  .read(apiProvider)
                  .request(
                    'GET',
                    'order-center?kind=ALL&stage=ALL&sort=NEWEST&page=$page&pageSize=20',
                  ),
            ),
            empty: ui(context, '目前沒有可選訂單，可不關聯訂單'),
            item: (order) => ListTile(
              title: Text(
                '${order['kind'] == 'PREORDER' ? ui(context, '預購') : ui(context, '現貨')} ${order['title'] ?? ui(context, '訂單')}',
              ),
              subtitle: Text(order['id']),
              onTap: () => Navigator.pop(context, order),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget supportBodyField(
  TextEditingController controller,
  String label, [
  BuildContext? context,
]) => TextFormField(
  controller: controller,
  decoration: InputDecoration(labelText: ui(context, label)),
  minLines: 3,
  maxLines: 8,
  maxLength: 4000,
  validator: (v) =>
      v == null || v.trim().isEmpty ? ui(context, '請填寫{p0}', [label]) : null,
);

class SupportTicketScreen extends ConsumerStatefulWidget {
  final String id;
  const SupportTicketScreen({super.key, required this.id});
  @override
  ConsumerState<SupportTicketScreen> createState() => _SupportTicketState();
}

class _SupportTicketState extends ConsumerState<SupportTicketScreen> {
  final form = GlobalKey<FormState>();
  final body = TextEditingController();
  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RequestView(
    key: ValueKey('${widget.id}-${ref.watch(writesProvider).revision}'),
    load: () => ref
        .read(apiProvider)
        .request('GET', 'support-tickets/${Uri.encodeComponent(widget.id)}'),
    render: (data, reload) {
      final ticket = object(data['ticket']);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          infoCard(ticket['subject'], [
            Text(
              uiLabel(context, supportStatuses, ticket['status']) ??
                  ticket['status'],
            ),
            Text(
              uiLabel(context, supportCategories, ticket['category']) ??
                  ticket['category'],
            ),
            if (ticket['orderId'] != null)
              Text(ui(context, '關聯現貨訂單：{p0}', [ticket['orderId']])),
            if (ticket['preorderOrderId'] != null)
              Text(ui(context, '關聯預購訂單：{p0}', [ticket['preorderOrderId']])),
          ]),
          for (final msg in objects(data['messages']))
            infoCard(
              msg['authorType'] == 'STAFF'
                  ? ui(context, '客服 · {p0}', [msg['staffUsername'] ?? ''])
                  : ui(context, '顧客'),
              [
                Text(dateLabel(msg['createdAt'], context)),
                SelectableText(msg['body']),
              ],
            ),
          if (ticket['status'] == 'CLOSED') ...[
            Text(ui(context, '客服單已結案，請建立新的客服單。')),
            OutlinedButton(
              onPressed: () => context.push('/account/support-tickets/new'),
              child: Text(ui(context, '建立新單')),
            ),
          ] else
            Form(
              key: form,
              child: Column(
                children: [
                  supportBodyField(body, ui(context, '回覆內容'), context),
                  WriteButton(
                    label: ui(context, '送出回覆'),
                    action: () async {
                      if (!form.currentState!.validate()) return;
                      try {
                        await ref.read(writesProvider).run(
                          'POST',
                          'support-tickets/${Uri.encodeComponent(widget.id)}/messages',
                          {
                            'requestId': const Uuid().v4(),
                            'body': body.text.trim(),
                          },
                          replayable: true,
                        );
                        body.clear();
                        reload();
                      } on ShopError catch (e) {
                        if (e.status == 409) reload();
                        rethrow;
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

const trackingLabels = {
  'PICKED_UP': '已收件',
  'IN_TRANSIT': '運送中',
  'ARRIVED_STORE': '已到門市',
  'OUT_FOR_DELIVERY': '配送中',
  'EXCEPTION': '配送異常',
  'RETURNED': '已退回',
};

class ShipmentTrackingScreen extends ConsumerWidget {
  final String id;
  const ShipmentTrackingScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref
        .read(apiProvider)
        .request('GET', 'shipments/${Uri.encodeComponent(id)}/tracking'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        infoCard(ui(context, '物流追蹤'), [
          if (data['testCarrier'] == true)
            Text(
              ui(context, '測試物流，非真實物流資訊'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          Text(ui(context, '出貨單：{p0}', [data['shipmentId']])),
          Text(
            ui(context, '配送方式：{p0}', [
              {
                    'HOME': ui(context, '宅配'),
                    'CVS': ui(context, '超商取貨'),
                  }[data['method']] ??
                  data['method'],
            ]),
          ),
          Text(
            ui(context, '物流商：{p0}', [data['carrier'] ?? ui(context, '尚未提供')]),
          ),
          Text(
            ui(context, '貨件號：{p0}', [
              data['trackingNumber'] ?? ui(context, '尚未提供'),
            ]),
          ),
        ], translateTitle: true),
        if (objects(data['events']).isEmpty) Text(ui(context, '目前沒有物流事件')),
        for (final event in objects(data['events']))
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Column(
                  children: [
                    Icon(Icons.circle, size: 14),
                    Expanded(child: VerticalDivider()),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          uiLabel(context, trackingLabels, event['code']) ??
                              event['code'],
                        ),
                        Text(dateLabel(event['occurredAt'], context)),
                        if (event['description'] != null)
                          Text(event['description']),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class SitePagesScreen extends ConsumerWidget {
  const SitePagesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).publicPageGet('site-pages'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(ui(context, '政策與說明'), style: TextStyle(fontSize: 24)),
        for (final page in objects(data))
          Card(
            child: ListTile(
              title: Text(page['title']),
              subtitle: page['published'] != true
                  ? Text(ui(context, '條款審核中'))
                  : null,
              onTap: () => context.push(
                '/account/site-pages/${Uri.encodeComponent(page['slug'] as String)}',
              ),
            ),
          ),
        if (objects(data).isEmpty) Text(ui(context, '目前沒有政策與說明')),
      ],
    ),
  );
}

class SitePageScreen extends ConsumerWidget {
  final String slug;
  const SitePageScreen({super.key, required this.slug});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref
        .read(apiProvider)
        .publicPageGet('site-pages/${Uri.encodeComponent(slug)}'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (['en', 'ja'].contains(Localizations.localeOf(context).languageCode))
          const UiText('本頁僅提供繁體中文版本，以中文為準'),
        infoCard(data['title'], [
          if (data['published'] != true)
            Text(ui(context, '條款審核中'))
          else
            SelectableText(data['body'] as String? ?? ''),
        ], translateTitle: false),
      ],
    ),
  );
}
