import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';

const invoiceTypes = {
  'PERSONAL': '個人發票',
  'COMPANY': '公司發票',
  'DONATION': '捐贈發票',
};
const invoiceCarriers = {
  'NONE': '不使用載具',
  'MOBILE': '手機條碼',
  'CITIZEN': '自然人憑證',
  'MEMBER': '會員載具',
};
const invoiceNotice = '模擬發票，非政府核發電子發票';

String invoiceProfileSummary(Json p) => [
  invoiceTypes[p['type']] ?? '發票類型待確認',
  invoiceCarriers[p['carrierType']] ?? '載具待確認',
  if (p['carrierId'] != null) '載具號碼：${p['carrierId']}',
  if (p['taxId'] != null) '統一編號：${p['taxId']}',
  if (p['companyName'] != null) '公司抬頭：${p['companyName']}',
  if (p['donationCode'] != null) '捐贈碼：${p['donationCode']}',
  '版本：${p['version']}',
].join('\n');

class InvoiceAccountLinks extends StatelessWidget {
  const InvoiceAccountLinks({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () => context.push('/account/invoice-profile'),
        child: const UiText('發票設定'),
      ),
      OutlinedButton(
        onPressed: () => context.push('/account/invoices'),
        child: const UiText('我的發票'),
      ),
    ],
  );
}

class InvoiceProfileScreen extends ConsumerWidget {
  const InvoiceProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () => ref.read(apiProvider).request('GET', 'invoice-profile'),
    render: (data, reload) => InvoiceProfileForm(
      profile: object(data),
      customerId: ref.read(apiProvider).customer!['id'] as String,
      reload: reload,
    ),
  );
}

class InvoiceProfileForm extends ConsumerStatefulWidget {
  final Json profile;
  final String customerId;
  final VoidCallback reload;
  const InvoiceProfileForm({
    super.key,
    required this.profile,
    required this.customerId,
    required this.reload,
  });
  @override
  ConsumerState<InvoiceProfileForm> createState() => _InvoiceProfileFormState();
}

class _InvoiceProfileFormState extends ConsumerState<InvoiceProfileForm> {
  final form = GlobalKey<FormState>();
  late String type, carrier;
  late final TextEditingController carrierId, taxId, company, donation;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    type = p['type'] as String;
    carrier = p['carrierType'] as String;
    carrierId = TextEditingController(text: p['carrierId'] as String? ?? '');
    taxId = TextEditingController(text: p['taxId'] as String? ?? '');
    company = TextEditingController(text: p['companyName'] as String? ?? '');
    donation = TextEditingController(text: p['donationCode'] as String? ?? '');
  }

  @override
  void dispose() {
    for (final c in [carrierId, taxId, company, donation]) {
      c.dispose();
    }
    super.dispose();
  }

  // Same expanded checksum as InvoiceRules.taxIdValid, including digit 7.
  bool validTaxId(String value) {
    if (!RegExp(r'^[0-9]{8}$').hasMatch(value)) return false;
    const weights = [1, 2, 1, 2, 1, 2, 4, 1];
    var sum = 0;
    for (var i = 0; i < 8; i++) {
      final n = int.parse(value[i]) * weights[i];
      sum += n ~/ 10 + n % 10;
    }
    return sum % 5 == 0 || (value[6] == '7' && (sum + 1) % 5 == 0);
  }

  String? validateCarrier(String? value) {
    final v = value?.trim() ?? '';
    return switch (carrier) {
      'MOBILE' when !RegExp(r'^/[0-9A-Z+\-.]{7}$').hasMatch(v) =>
        '手機條碼須為 / 加 7 碼大寫英數字或 + - .',
      'CITIZEN' when !RegExp(r'^[A-Z]{2}[0-9]{14}$').hasMatch(v) =>
        '自然人憑證須為 2 個大寫英文字母加 14 位數字',
      'MEMBER'
          when v != widget.customerId ||
              !RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(v) =>
        '會員載具只能使用本人會員編號',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final writes = ref.watch(writesProvider);
    final locked = writes.busy || writes.pending != null;
    return Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const Text('發票設定', style: TextStyle(fontSize: 28)),
          const Text(invoiceNotice),
          const Text('若啟用自動開立，會依付款完成時的設定開立；預購訂金制於付清尾款時開立。已開立的發票保留原設定。'),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: ValueKey(type),
            initialValue: type,
            decoration: const InputDecoration(labelText: '發票類型'),
            items: invoiceTypes.entries
                .map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                )
                .toList(),
            onChanged: locked
                ? null
                : (v) => setState(() {
                    type = v!;
                    carrier = 'NONE';
                    carrierId.clear();
                    taxId.clear();
                    company.clear();
                    donation.clear();
                  }),
          ),
          const SizedBox(height: 16),
          if (type == 'PERSONAL') ...[
            DropdownButtonFormField<String>(
              key: ValueKey('$type/$carrier'),
              initialValue: carrier,
              decoration: const InputDecoration(labelText: '載具類型'),
              items: invoiceCarriers.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: locked
                  ? null
                  : (v) => setState(() {
                      carrier = v!;
                      carrierId.text = carrier == 'MEMBER'
                          ? widget.customerId
                          : '';
                    }),
            ),
            if (carrier != 'NONE') ...[
              const SizedBox(height: 16),
              TextFormField(
                key: ValueKey(carrier),
                controller: carrierId,
                enabled: !locked,
                readOnly: carrier == 'MEMBER',
                decoration: InputDecoration(
                  labelText: '載具號碼',
                  helperText: switch (carrier) {
                    'MOBILE' => '/ 加 7 碼大寫英數字或 + - .',
                    'CITIZEN' => '2 個大寫英文字母加 14 位數字',
                    _ => '會員載具只能使用本人會員編號',
                  },
                  helperMaxLines: 2,
                  errorMaxLines: 2,
                ),
                validator: validateCarrier,
              ),
            ],
          ],
          if (type == 'COMPANY') ...[
            const Text('公司發票須填有效統編與抬頭，不可混用載具或捐贈。'),
            TextFormField(
              key: const ValueKey('taxId'),
              controller: taxId,
              enabled: !locked,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '統一編號',
                helperText: '8 位數字，須通過統編檢查碼規則',
              ),
              validator: (v) =>
                  validTaxId(v?.trim() ?? '') ? null : '請填寫有效的 8 碼統一編號（含檢查碼）',
            ),
            TextFormField(
              key: const ValueKey('companyName'),
              controller: company,
              enabled: !locked,
              decoration: const InputDecoration(
                labelText: '公司抬頭',
                helperText: '必填，最多 120 字',
              ),
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) || v!.trim().length > 120
                  ? '公司抬頭必填且最多 120 字'
                  : null,
            ),
          ],
          if (type == 'DONATION') ...[
            const Text('捐贈發票不可混用載具。'),
            TextFormField(
              key: const ValueKey('donationCode'),
              controller: donation,
              enabled: !locked,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '捐贈碼',
                helperText: '3–7 位數字',
              ),
              validator: (v) =>
                  RegExp(r'^[0-9]{3,7}$').hasMatch(v?.trim() ?? '')
                  ? null
                  : '捐贈碼須為 3–7 位數字',
            ),
          ],
          const SizedBox(height: 16),
          WriteButton(
            label: '儲存發票設定',
            action: () async {
              if (!form.currentState!.validate()) return;
              try {
                // No requestId contract: unknown results may only be read and confirmed.
                await ref.read(writesProvider).run('PUT', 'invoice-profile', {
                  'expectedVersion': widget.profile['version'],
                  'type': type,
                  'carrierType': type == 'PERSONAL' ? carrier : 'NONE',
                  'carrierId': type == 'PERSONAL' && carrier != 'NONE'
                      ? carrierId.text.trim()
                      : null,
                  'taxId': type == 'COMPANY' ? taxId.text.trim() : null,
                  'companyName': type == 'COMPANY' ? company.text.trim() : null,
                  'donationCode': type == 'DONATION'
                      ? donation.text.trim()
                      : null,
                });
              } on ShopError catch (e) {
                if (e.status == 409) {
                  widget.reload();
                  throw ShopError('發票設定已變更，已重新讀取，請核對後再儲存', status: 409);
                }
                rethrow;
              }
              if (!context.mounted) return;
              message(context, '發票設定已儲存');
              widget.reload();
            },
          ),
        ],
      ),
    );
  }
}

class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).request('GET', 'invoices'),
    render: (data, reload) {
      final invoices = objects(data);
      return ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const Text('我的發票', style: TextStyle(fontSize: 28)),
          const Text(invoiceNotice),
          if (invoices.isEmpty) const Text('目前沒有發票'),
          for (final invoice in invoices)
            infoCard(invoice['number'] as String, [
              const Chip(label: Text('模擬')),
              Text(switch (invoice['status']) {
                'ISSUED' => '已開立',
                'VOIDED' => '已作廢',
                _ => '狀態待確認',
              }),
              Text(
                '${invoice['orderKind'] == 'PREORDER' ? '預購訂單' : '現貨訂單'}：${invoice['orderId']}',
              ),
              Text('開立時間：${dateLabel(invoice['issuedAt'])}'),
              if (invoice['voidedAt'] != null)
                Text('作廢時間：${dateLabel(invoice['voidedAt'])}'),
              moneyRow('發票金額（含稅）', invoice['amountTwd']),
              moneyRow('稅額', invoice['taxTwd']),
              moneyRow('累計折讓', invoice['allowanceTwd']),
              if (objects(invoice['allowances'] ?? []).isEmpty)
                const Text('沒有折讓紀錄'),
              for (final allowance in objects(invoice['allowances'] ?? []))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('模擬折讓 ${twd(allowance['amountTwd'])}'),
                  subtitle: Text('折讓時間：${dateLabel(allowance['createdAt'])}'),
                ),
            ]),
        ],
      );
    },
  );
}
