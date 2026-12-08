import '../l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'catalog_specs.dart';
import 'common.dart';

const alertLabels = {
  'RESTOCK': '補貨',
  'PREORDER_OPEN': '開放預購',
  'PREORDER_CLOSING': '預購即將截止',
  'RELEASE': '發售',
};

Future<void> _loginPrompt(BuildContext context, String text) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: UiText(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const UiText('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/login');
            },
            child: const UiText('前往登入'),
          ),
        ],
      ),
    );

class ProductEngagement extends ConsumerWidget {
  final String id;
  const ProductEngagement({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiProvider);
    if (!api.signedIn) {
      return Wrap(
        spacing: 8,
        children: [
          IconButton(
            tooltip: ui(context, '加入收藏'),
            onPressed: () => _loginPrompt(context, ui(context, '登入後才能收藏')),
            icon: const Icon(Icons.favorite_border),
          ),
          TextButton.icon(
            onPressed: () => _loginPrompt(context, ui(context, '登入後才能設定商品提醒')),
            icon: const Icon(Icons.notifications_none),
            label: const UiText('到貨／開賣提醒'),
          ),
        ],
      );
    }
    return RequestView(
      key: ValueKey('engagement-$id-${api.customer!['id']}'),
      load: () async => Future.wait([
        api.request('GET', 'favorites/ids'),
        api.request('GET', 'product-alerts'),
      ]),
      render: (data, reload) {
        final favorite = (data[0]['productIds'] as List).contains(id);
        final alerts = objects(data[1]).where((p) => p['productId'] == id);
        final kinds = alerts.isEmpty
            ? <String>[]
            : List<String>.from(alerts.first['kinds']);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ActionIcon(
                  label: favorite ? ui(context, '移除收藏') : ui(context, '加入收藏'),
                  icon: favorite ? Icons.favorite : Icons.favorite_border,
                  action: () async {
                    await ref
                        .read(writesProvider)
                        .run(favorite ? 'DELETE' : 'PUT', 'favorites/$id', {});
                    reload();
                  },
                ),
                TextButton.icon(
                  onPressed: () async {
                    final saved = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => _AlertSheet(id: id, kinds: kinds),
                    );
                    if (saved == true) reload();
                  },
                  icon: Icon(
                    kinds.isEmpty
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                  ),
                  label: const UiText('到貨／開賣提醒'),
                ),
              ],
            ),
            Text(
              kinds.isEmpty
                  ? ui(context, '尚未訂閱商品提醒')
                  : ui(context, '已訂閱：{p0}', [
                      kinds
                          .map(
                            (k) => alertLabels.containsKey(k)
                                ? uiLabel(context, alertLabels, k)!
                                : k,
                          )
                          .join('、'),
                    ]),
            ),
          ],
        );
      },
    );
  }
}

class _ActionIcon extends ConsumerStatefulWidget {
  final String label;
  final IconData icon;
  final Future<void> Function() action;
  const _ActionIcon({
    required this.label,
    required this.icon,
    required this.action,
  });
  @override
  ConsumerState<_ActionIcon> createState() => _ActionIconState();
}

class _ActionIconState extends ConsumerState<_ActionIcon> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final writes = ref.watch(writesProvider);
    return IconButton(
      tooltip: ui(context, widget.label),
      icon: Icon(widget.icon),
      onPressed: busy || writes.busy || writes.pending != null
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
    );
  }
}

class _AlertSheet extends ConsumerStatefulWidget {
  final String id;
  final List<String> kinds;
  const _AlertSheet({required this.id, required this.kinds});
  @override
  ConsumerState<_AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends ConsumerState<_AlertSheet> {
  late final selected = widget.kinds.toSet();
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const UiText('到貨／開賣提醒', style: TextStyle(fontSize: 20)),
          for (final entry in alertLabels.entries)
            CheckboxListTile(
              title: UiText(entry.value),
              value: selected.contains(entry.key),
              onChanged: (value) => setState(() {
                if (value == true) {
                  selected.add(entry.key);
                } else {
                  selected.remove(entry.key);
                }
              }),
            ),
          WriteButton(
            label: ui(context, '儲存提醒'),
            action: () async {
              await ref.read(writesProvider).run(
                'PUT',
                'product-alerts/${widget.id}',
                {'kinds': selected.toList()..sort()},
              );
              if (context.mounted) Navigator.pop(context, true);
            },
          ),
        ],
      ),
    ),
  );
}

/// Append pages on demand; a failed page is retried only by explicit user action.
class EngagementList extends StatefulWidget {
  final Future<Json> Function(int) load;
  final Widget Function(Json, VoidCallback) item;
  final String title, empty;
  final List<Widget> actions;
  final List<Widget> Function(List<Json>, VoidCallback)? actionsBuilder;
  const EngagementList({
    super.key,
    required this.load,
    required this.item,
    required this.title,
    required this.empty,
    this.actions = const [],
    this.actionsBuilder,
  });
  @override
  State<EngagementList> createState() => _EngagementListState();
}

class _EngagementListState extends State<EngagementList> {
  final scroll = ScrollController();
  final items = <Json>[];
  int nextPage = 1, total = 0, generation = 0;
  bool loading = false;
  Object? error;
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 240 &&
          error == null &&
          items.length < total) {
        load();
      }
    });
    load();
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (loading) return;
    final current = generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final page = await widget.load(nextPage);
      if (!mounted || current != generation) return;
      setState(() {
        items.addAll(objects(page['items']));
        total = page['total'] as int;
        nextPage++;
      });
    } catch (e) {
      if (mounted && current == generation) setState(() => error = e);
    } finally {
      if (mounted && current == generation) setState(() => loading = false);
    }
  }

  Future<void> reload() async {
    if (!mounted) return;
    generation++;
    setState(() {
      items.clear();
      nextPage = 1;
      total = 0;
      loading = false;
      error = null;
    });
    await load();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: reload,
    child: ListView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        UiText(
          widget.title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        ...widget.actions,
        ...?widget.actionsBuilder?.call(items, reload),
        for (final item in items) widget.item(item, reload),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (error != null) ...[
          Text(
            error is ShopError
                ? shopErrorText(context, error as ShopError)
                : ui(context, '無法讀取資料'),
          ),
          TextButton(onPressed: load, child: const UiText('重新讀取')),
        ],
        if (!loading && error == null && items.isEmpty) UiText(widget.empty),
        if (!loading && error == null && items.length < total)
          TextButton(onPressed: load, child: const UiText('載入更多')),
      ],
    ),
  );
}

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => EngagementList(
    title: ui(context, '我的收藏'),
    empty: ui(context, '目前沒有收藏商品'),
    load: (page) async => object(
      await ref
          .read(apiProvider)
          .request('GET', 'favorites?page=$page&pageSize=20'),
    ),
    item: (favorite, reload) {
      final product = object(favorite['product']);
      return Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(product['title']),
              subtitle: Text(
                product['minPriceTwd'] == null
                    ? ui(context, '價格待確認')
                    : twd(product['minPriceTwd']),
              ),
              trailing: _ActionIcon(
                label: ui(context, '移除收藏'),
                icon: Icons.favorite,
                action: () async {
                  await ref
                      .read(writesProvider)
                      .run('DELETE', 'favorites/${product['id']}', {});
                  reload();
                },
              ),
              onTap: () async {
                await context.push('/products/${product['id']}');
                reload();
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ProductAvailability(product: product),
            ),
          ],
        ),
      );
    },
  );
}

const notificationCategories = {
  'ORDER': '訂單通知',
  'PREORDER': '預購通知',
  'PRODUCT_ALERT': '商品提醒',
  'PROMOTION': '優惠活動',
  'LOYALTY': '會員權益',
};
const notificationChannels = {'INBOX': '站內通知', 'EMAIL': 'Email', 'PUSH': '推播'};

bool lockedInbox(String category, String channel) =>
    channel == 'INBOX' && (category == 'ORDER' || category == 'PREORDER');

/// Fill missing entries using the server's legacy defaults. Marketing is opt-in.
List<Json> notificationPreferences(Json data) => [
  for (final category in notificationCategories.keys)
    for (final channel in notificationChannels.keys)
      {
        'category': category,
        'channel': channel,
        'enabled':
            lockedInbox(category, channel) ||
            (objects(data['channels'] ?? [])
                        .where(
                          (p) =>
                              p['category'] == category &&
                              p['channel'] == channel,
                        )
                        .firstOrNull?['enabled']
                    as bool? ??
                (category == 'PROMOTION'
                    ? false
                    : channel != 'EMAIL' ||
                          data['emailEnabled'] == true &&
                              data[category == 'PRODUCT_ALERT'
                                      ? 'productAlerts'
                                      : 'orderUpdates'] !=
                                  false)),
      },
];

String notificationPreferencesSummary(Json data, [BuildContext? context]) => [
  for (final p in notificationPreferences(data))
    ui(context, '{p0}／{p1}：{p2}', [
      uiLabel(context, notificationCategories, p['category']) ?? p['category'],
      uiLabel(context, notificationChannels, p['channel']) ?? p['channel'],
      p['enabled'] == true ? ui(context, '開') : ui(context, '關'),
    ]),
  ui(context, '版本：{p0}', [data['version']]),
].join('\n');

/// Preserve the exact server timestamp (including fractional seconds) in the write.
String? newestNotificationTime(List<Json> items) {
  String? newest;
  DateTime? latest;
  for (final item in items) {
    final value = item['createdAt'];
    final time = value is String ? DateTime.tryParse(value) : null;
    if (time != null && (latest == null || time.isAfter(latest))) {
      newest = value as String;
      latest = time;
    }
  }
  return newest;
}

class NotificationPreferencesScreen extends ConsumerWidget {
  const NotificationPreferencesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () =>
        ref.read(apiProvider).request('GET', 'notification-preferences'),
    render: (data, reload) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        infoCard(ui(context, '通知設定'), [
          Text(ui(context, '可依類別設定通知管道；訂單及預購的站內通知固定開啟。優惠活動預設關閉。')),
          if (data['emailVerified'] != true)
            Text(ui(context, '需先驗證 Email 才能收到 Email 通知')),
          if (data['emailDeliveryActive'] != true)
            Text(ui(context, '目前為測試環境，Email 不會實際寄出')),
          Text(ui(context, '此 App 版本尚未啟用推播；目前推播服務僅為模擬。')),
          for (final preference in notificationPreferences(object(data)))
            SwitchListTile(
              key: ValueKey(
                '${preference['category']}/${preference['channel']}',
              ),
              title: Text(
                '${uiLabel(context, notificationCategories, preference['category'])}／${uiLabel(context, notificationChannels, preference['channel'])}',
              ),
              subtitle:
                  lockedInbox(preference['category'], preference['channel'])
                  ? Text(ui(context, '固定開啟'))
                  : null,
              value: preference['enabled'] == true,
              onChanged:
                  ref.watch(writesProvider).busy ||
                      ref.watch(writesProvider).pending != null ||
                      lockedInbox(preference['category'], preference['channel'])
                  ? null
                  : (value) async {
                      try {
                        await ref.read(writesProvider).run(
                          'PUT',
                          'notification-preferences',
                          {
                            'channels': [
                              for (final p in notificationPreferences(
                                object(data),
                              ))
                                {
                                  ...p,
                                  if (p['category'] == preference['category'] &&
                                      p['channel'] == preference['channel'])
                                    'enabled': value,
                                },
                            ],
                            'expectedVersion': data['version'],
                          },
                        );
                        reload();
                      } on ShopError catch (e) {
                        if (!context.mounted) return;
                        message(
                          context,
                          e.status == 409 ? ui(context, '設定已在其他裝置變更') : e,
                        );
                        // Never resend a versioned write after conflict or an unknown result.
                        reload();
                      } catch (e) {
                        if (context.mounted) message(context, e);
                      }
                    },
            ),
        ], translateTitle: true),
      ],
    ),
  );
}

class NotificationsEntry extends ConsumerWidget {
  const NotificationsEntry({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    load: () =>
        ref.read(apiProvider).request('GET', 'notifications/unread-count'),
    render: (data, reload) => OutlinedButton.icon(
      onPressed: () async {
        await context.push('/account/notifications');
        reload();
      },
      icon: Badge(
        isLabelVisible: (data['unread'] as num) > 0,
        label: Text('${data['unread']}'),
        child: const Icon(Icons.notifications_outlined),
      ),
      label: Text(ui(context, '通知（{p0} 則未讀）', [data['unread']])),
    ),
  );
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  Widget build(BuildContext context) => EngagementList(
    key: ValueKey(ref.watch(writesProvider).revision),
    title: ui(context, '通知'),
    empty: ui(context, '目前沒有通知'),
    load: (page) async => object(
      await ref
          .read(apiProvider)
          .request('GET', 'notifications?page=$page&pageSize=20&unread=false'),
    ),
    actionsBuilder: (items, reload) => [
      WriteButton(
        label: ui(context, '全部標為已讀'),
        enabled: newestNotificationTime(items) != null,
        action: () async {
          final before = newestNotificationTime(items);
          if (before == null) return;
          try {
            await ref.read(writesProvider).run(
              'POST',
              'notifications/read-all',
              {'requestId': const Uuid().v4(), 'before': before},
              replayable: true,
            );
            reload();
          } on ShopError catch (e) {
            if (e.status == 409) reload();
            rethrow;
          }
        },
      ),
    ],
    item: (notice, reload) => Card(
      child: ListTile(
        title: Text(
          notice['title'],
          style: TextStyle(
            fontWeight: notice['readAt'] == null
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          '${notice['message']}\n${dateLabel(notice['createdAt'], context)}',
        ),
        isThreeLine: true,
        onTap:
            ref.watch(writesProvider).busy ||
                ref.watch(writesProvider).pending != null
            ? null
            : () async {
                try {
                  if (notice['readAt'] == null) {
                    await ref.read(writesProvider).run(
                      'POST',
                      'notifications/read',
                      {
                        'ids': [notice['id']],
                      },
                    );
                  }
                  if (!context.mounted) return;
                  reload();
                  final product = notice['productId'],
                      order = notice['orderId'],
                      preorder = notice['preorderOrderId'];
                  if (product != null) {
                    await context.push(
                      '/products/${Uri.encodeComponent(product as String)}',
                    );
                  } else if (order != null) {
                    await context.push(
                      '/orders/stock/${Uri.encodeComponent(order as String)}',
                    );
                  } else if (preorder != null) {
                    await context.push(
                      '/orders/preorder/${Uri.encodeComponent(preorder as String)}',
                    );
                  }
                } catch (e) {
                  if (context.mounted) message(context, e);
                }
              },
      ),
    ),
  );
}
