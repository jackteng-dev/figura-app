import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'oidc_buttons.dart';

String pushBuildNotice(WidgetRef ref) => ref.watch(pushProvider).notice;

/// Even if a response accidentally contains a full credential, only show its suffix.
String maskedPushSuffix(Object? endpoint, [BuildContext? context]) {
  if (endpoint is! String || endpoint.isEmpty) return ui(context, '未提供');
  final suffix = endpoint.replaceFirst(RegExp(r'^\*+'), '');
  return '******${suffix.substring(suffix.length > 6 ? suffix.length - 6 : 0)}';
}

String pushDevicesSummary(
  dynamic data, [
  BuildContext? context,
]) => objects(data)
    .map(
      (d) =>
          '${d['label']} · ${maskedPushSuffix(d['endpoint'], context)} · ${d['enabled'] == true ? ui(context, '啟用') : ui(context, '已停用')}',
    )
    .join('\n');

String identityLabel(Object? provider) =>
    const {'google': 'Google', 'line': 'LINE', 'apple': 'Apple'}[provider] ??
    '$provider';

String identitiesSummary(dynamic data, [BuildContext? context]) => objects(data)
    .map(
      (i) => ui(context, '{p0} · 綁定於 {p1}', [
        identityLabel(i['provider']),
        dateLabel(i['linked_at'], context),
      ]),
    )
    .join('\n');

class PushDevicesScreen extends ConsumerWidget {
  const PushDevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () => ref.read(apiProvider).request('GET', 'push-devices'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        infoCard(ui(context, '推播裝置'), [
          UiText(pushBuildNotice(ref)),
          FilledButton(
            onPressed: ref.watch(pushProvider).busy
                ? null
                : () async {
                    await ref.read(pushProvider).enable();
                    reload();
                  },
            child: const UiText('在此裝置啟用推播'),
          ),
        ], translateTitle: true),
        if (objects(data).isEmpty) Text(ui(context, '目前沒有推播裝置')),
        for (final device in objects(data))
          infoCard('${device['label']}', [
            Text(
              '${device['kind']} · ${maskedPushSuffix(device['endpoint'], context)}',
            ),
            Text(
              device['enabled'] == true
                  ? ui(context, '啟用')
                  : ui(context, '已停用'),
            ),
            if (device['enabled'] == true)
              WriteButton(
                label: ui(context, '移除裝置'),
                action: () async {
                  await ref
                      .read(writesProvider)
                      .run(
                        'DELETE',
                        'push-devices/${Uri.encodeComponent(device['id'] as String)}',
                        {},
                      );
                  // Removing this phone must also stop token rotation from re-registering it.
                  await ref
                      .read(pushProvider)
                      .forgetLocal(device['id'] as String);
                  reload();
                },
              ),
          ]),
      ],
    ),
  );
}

class LinkedAccountsScreen extends ConsumerWidget {
  const LinkedAccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(
      '${ref.watch(writesProvider).revision}:${ref.watch(oidcProvider).revision}',
    ),
    load: () => ref.read(apiProvider).request('GET', 'identities'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        infoCard(ui(context, '已綁定帳號'), [
          const OidcButtons(link: true),
          Text(ui(context, '解除綁定前需重新驗證密碼，且至少保留一種登入方式。')),
          if (objects(data).isEmpty) Text(ui(context, '目前沒有綁定第三方帳號')),
          for (final identity in objects(data))
            ListTile(
              title: Text(identityLabel(identity['provider'])),
              subtitle: Text(
                ui(context, '綁定於 {p0}', [
                  dateLabel(identity['linked_at'], context),
                ]),
              ),
              trailing: WriteButton(
                label: ui(context, '解除綁定'),
                action: () async {
                  final changed = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) =>
                        _UnlinkDialog(provider: identity['provider']),
                  );
                  if (changed == true) reload();
                },
              ),
            ),
        ], translateTitle: true),
      ],
    ),
  );
}

class _UnlinkDialog extends ConsumerStatefulWidget {
  final String provider;
  const _UnlinkDialog({required this.provider});
  @override
  ConsumerState<_UnlinkDialog> createState() => _UnlinkDialogState();
}

class _UnlinkDialogState extends ConsumerState<_UnlinkDialog> {
  final password = TextEditingController();
  final form = GlobalKey<FormState>();
  bool busy = false;
  late final Object? owner;

  @override
  void initState() {
    super.initState();
    owner = ref.read(apiProvider).customer?['id'];
  }

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> unlink() async {
    if (!form.currentState!.validate()) return;
    final api = ref.read(apiProvider), writes = ref.read(writesProvider);
    if (writes.busy || writes.pending != null) {
      throw ShopError(ui(context, '請先核對上一筆操作'));
    }
    if (!api.signedIn || api.customer?['id'] != owner) {
      throw ShopError(ui(context, '請使用原帳號操作'));
    }
    setState(() => busy = true);
    try {
      // Password exists only in this form/request; never put it in Writes or storage.
      final request = api.request(
        'POST',
        'auth/reauth',
        body: {'password': password.text},
      );
      password.clear();
      await request;
      if (!mounted) return;
      if (!api.signedIn || api.customer?['id'] != owner) {
        throw ShopError(ui(context, '請使用原帳號操作'));
      }
      await writes.run(
        'DELETE',
        'identities/${Uri.encodeComponent(widget.provider)}',
        {},
      );
      if (mounted) Navigator.pop(context, true);
    } on ShopError catch (e) {
      // Reauth rejects a wrong password with 400 (not 401, so no refresh/resend) and too many tries with 429.
      if (e.status == 400 && writes.pending == null) {
        throw ShopError.ui('密碼不正確', status: 400);
      } else if (e.status == 429) {
        throw ShopError.ui('嘗試次數過多，請 10 分鐘後再試', status: 429);
      } else if (e.status == 409) {
        if (mounted) {
          message(context, ui(context, '至少保留一種登入方式'));
          Navigator.pop(context, true);
        }
      } else if (writes.pending != null) {
        // The page/banner offers read-only reconciliation of an uncertain unlink.
        if (mounted) {
          message(context, e);
          Navigator.pop(context, true);
        }
      } else {
        rethrow;
      }
    } finally {
      if (mounted) {
        password.clear();
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(ui(context, '解除 {p0} 綁定？', [identityLabel(widget.provider)])),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ui(context, '解除後無法再用此第三方帳號登入。請輸入目前密碼確認。')),
            const SizedBox(height: 16),
            field(password, ui(context, '目前密碼'), secret: true),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(ui(context, '取消')),
        ),
        WriteButton(label: ui(context, '確認解除綁定'), action: unlink),
      ],
    ),
  );
}
