import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'display_settings.dart';

String shopErrorText(BuildContext context, ShopError error) =>
    error.translateMessage ? ui(context, error.message) : error.message;

void message(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        error is ShopError
            ? shopErrorText(context, error)
            : error is String
            ? error
            : ui(context, '操作失敗，請稍後重試'),
      ),
    ),
  );
}

Widget field(
  TextEditingController controller,
  String label, {
  bool secret = false,
  TextInputType? keyboard,
  String? Function(String?)? validator,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 16),
  child: Builder(
    builder: (context) => TextFormField(
      controller: controller,
      obscureText: secret,
      autocorrect: !secret,
      enableSuggestions: !secret,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: ui(context, label),
        border: const OutlineInputBorder(),
      ),
      validator: (v) {
        final error = validator != null
            ? validator(v)
            : v == null || v.trim().isEmpty
            ? ui(context, '請填寫{p0}', [ui(context, label)])
            : null;
        return error == null ? null : ui(context, error);
      },
    ),
  ),
);
Widget moneyRow(
  String label,
  num? value, {
  bool emphasis = false,
  bool reference = false,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 6),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      UiText(label),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            UiText(
              twd(value),
              style: TextStyle(
                fontSize: emphasis ? 20 : 16,
                fontWeight: emphasis ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (reference) ReferenceAmount(value),
          ],
        ),
      ),
    ],
  ),
);
// Titles are content by default. Opt in only for application-owned UI labels.
Widget infoCard(
  String title,
  List<Widget> children, {
  bool translateTitle = false,
}) => Card(
  child: Padding(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (translateTitle)
          UiText(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          )
        else
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  ),
);

class RequestView extends StatefulWidget {
  final Future<dynamic> Function() load;
  final Widget Function(dynamic, VoidCallback) render;
  const RequestView({super.key, required this.load, required this.render});
  @override
  State<RequestView> createState() => _RequestViewState();
}

class _RequestViewState extends State<RequestView> {
  late Future<dynamic> future;
  @override
  void initState() {
    super.initState();
    future = widget.load();
  }

  void reload() {
    if (!mounted) return;
    setState(() {
      future = widget.load();
      // A fast failure can arrive before FutureBuilder rebuilds and subscribes.
      // Keep it handled here; FutureBuilder still displays the original error.
      future.ignore();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                snapshot.error is ShopError
                    ? shopErrorText(context, snapshot.error as ShopError)
                    : ui(context, '無法讀取資料'),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: reload, child: const UiText('重新讀取')),
            ],
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: () async {
          reload();
          await future;
        },
        child: widget.render(snapshot.data, reload),
      );
    },
  );
}

class PagedView extends StatefulWidget {
  final Future<Json> Function(int page) load;
  final Widget Function(Json item) item;
  final String empty;
  const PagedView({
    super.key,
    required this.load,
    required this.item,
    required this.empty,
  });
  @override
  State<PagedView> createState() => _PagedViewState();
}

class _PagedViewState extends State<PagedView> {
  int page = 1;
  @override
  Widget build(BuildContext context) => RequestView(
    key: ValueKey(page),
    load: () => widget.load(page),
    render: (data, reload) {
      final j = object(data), items = objects(j['items']);
      return ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: UiText(widget.empty),
            ),
          ...items.map(widget.item),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: page > 1 ? () => setState(() => page--) : null,
                child: const UiText('上一頁'),
              ),
              Text(ui(context, '第 {p0} 頁 · 共 {p1} 筆', [page, j['total']])),
              TextButton(
                onPressed: page * (j['pageSize'] as int) < (j['total'] as int)
                    ? () => setState(() => page++)
                    : null,
                child: const UiText('下一頁'),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class WriteButton extends ConsumerStatefulWidget {
  final String label;
  final Future<void> Function() action;
  final bool enabled;
  const WriteButton({
    super.key,
    required this.label,
    required this.action,
    this.enabled = true,
  });
  @override
  ConsumerState<WriteButton> createState() => _WriteButtonState();
}

class _WriteButtonState extends ConsumerState<WriteButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final writes = ref.watch(writesProvider);
    return FilledButton(
      onPressed:
          busy || writes.busy || writes.pending != null || !widget.enabled
          ? null
          : () async {
              setState(() => busy = true);
              try {
                await widget.action();
              } catch (e) {
                if (context.mounted) message(context, e);
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
      child: UiText(busy ? '處理中…' : widget.label),
    );
  }
}
