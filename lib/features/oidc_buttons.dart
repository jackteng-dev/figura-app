import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../l10n/ui.dart';
import 'common.dart';

class OidcButtons extends ConsumerStatefulWidget {
  final bool link;
  final bool enabled;
  const OidcButtons({super.key, this.link = false, this.enabled = true});
  @override
  ConsumerState<OidcButtons> createState() => _OidcButtonsState();
}

class _OidcButtonsState extends ConsumerState<OidcButtons> {
  late final Future<List<String>> providers;
  @override
  void initState() {
    super.initState();
    providers = ref.read(oidcProvider).providers();
  }

  Future<void> start(String provider) async {
    String? password;
    if (widget.link) {
      password = await showDialog<String>(
        context: context,
        builder: (_) => const _LinkPasswordDialog(),
      );
      if (password == null || !mounted) return;
      final writes = ref.read(writesProvider);
      if (writes.pending != null || writes.busy) {
        message(context, ui(context, '請先核對上一筆操作'));
        return;
      }
    }
    await ref
        .read(oidcProvider)
        .start(provider, link: widget.link, password: password);
    password = null;
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(oidcProvider);
    return FutureBuilder<List<String>>(
      future: providers,
      builder: (context, snapshot) {
        final names = snapshot.data ?? [];
        if (names.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final provider in names)
              OutlinedButton(
                onPressed: flow.busy || !widget.enabled
                    ? null
                    : () => start(provider),
                child: Text(
                  ui(context, widget.link ? '綁定 {p0}' : '使用 {p0} 登入', [
                    provider == 'google' ? 'Google' : 'LINE',
                  ]),
                ),
              ),
            if (flow.notice != null) UiText(flow.notice!),
            if (flow.busy)
              TextButton(onPressed: flow.cancel, child: const UiText('取消授權')),
          ],
        );
      },
    );
  }
}

class _LinkPasswordDialog extends StatefulWidget {
  const _LinkPasswordDialog();
  @override
  State<_LinkPasswordDialog> createState() => _LinkPasswordDialogState();
}

class _LinkPasswordDialogState extends State<_LinkPasswordDialog> {
  final password = TextEditingController();
  @override
  void dispose() {
    password.clear();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const UiText('綁定前請驗證目前密碼'),
    content: TextField(
      controller: password,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(labelText: ui(context, '目前密碼')),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const UiText('取消'),
      ),
      FilledButton(
        onPressed: () {
          if (password.text.isNotEmpty) Navigator.pop(context, password.text);
        },
        child: const UiText('繼續授權'),
      ),
    ],
  );
}
