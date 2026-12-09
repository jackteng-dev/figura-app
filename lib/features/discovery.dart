import '../l10n/ui.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'translation_notice.dart';

const recommendationReasons = {
  'SAME_WORK': '同作品',
  'SAME_BRAND': '同品牌',
  'SAME_CATEGORY': '同分類',
  'BOUGHT_TOGETHER': '經常一起購買',
  'RECENTLY_VIEWED': '最近瀏覽',
};

class DiscoveryProduct {
  final String productId, title, reason;
  final Json content;
  DiscoveryProduct(Json j)
    : content = j,
      productId = j['productId'] as String,
      title = j['title'] as String,
      reason = j['reason'] as String? ?? '';
  String get reasonLabel => recommendationReasons[reason] ?? '推薦商品';
}

// This is optional telemetry, deliberately separate from detail GET and from
// pending business commands. Never queue, retry, or surface a failure.
Future<void> recordProductBrowsing(
  ShopApi api,
  Writes writes,
  String id,
) async {
  if (!api.signedIn || writes.busy || writes.pending != null) return;
  final owner = api.customer!['id'];
  try {
    final preference = object(await api.request('GET', 'personalization'));
    if (preference['enabled'] != true ||
        !api.signedIn ||
        api.customer!['id'] != owner ||
        writes.busy ||
        writes.pending != null) {
      return;
    }
    await api.request('POST', 'browsing/${Uri.encodeComponent(id)}');
  } catch (_) {
    // Browsing is best effort; the product remains usable.
  }
}

/// All-day `end` is exclusive. Date-only arithmetic on UTC calendar fields so a
/// local DST change can never skip or repeat a day.
String exclusiveEndToLastDay(String end) {
  final parts = end.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime.utc(
    parts[0],
    parts[1],
    parts[2] - 1,
  ).toIso8601String().substring(0, 10);
}

/// [record] is true only for the first load of a product-page visit; refreshes
/// and reloads after writes stay read-only.
Future<dynamic> loadProductDetail(
  ShopApi api,
  Writes writes,
  String id, {
  bool record = true,
}) async {
  final owner = api.signedIn ? api.customer!['id'] : null;
  final product = await api.publicGet('products/${Uri.encodeComponent(id)}');
  if (record && owner != null && api.signedIn && api.customer!['id'] == owner) {
    unawaited(recordProductBrowsing(api, writes, id));
  }
  return product;
}

Widget discoveryProductTile(BuildContext context, DiscoveryProduct product) =>
    ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(product.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiText(product.reasonLabel),
          TranslationNotice(data: product.content, fields: const ['title']),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          context.push('/products/${Uri.encodeComponent(product.productId)}'),
    );

class ProductRecommendations extends ConsumerWidget {
  final String productId;
  const ProductRecommendations({super.key, required this.productId});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      infoCard(ui(context, '推薦商品'), [
        RequestView(
          key: ValueKey(productId),
          load: () => ref
              .read(apiProvider)
              .publicGet(
                'products/${Uri.encodeComponent(productId)}/recommendations',
              ),
          render: (data, reload) {
            final products = objects(data).map(DiscoveryProduct.new).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (products.isEmpty) const UiText('目前沒有推薦商品'),
                for (final product in products)
                  discoveryProductTile(context, product),
              ],
            );
          },
        ),
      ], translateTitle: true);
}

class ReviewDiscoveryAccountLinks extends StatelessWidget {
  const ReviewDiscoveryAccountLinks({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () => context.push('/account/reviews'),
        child: const UiText('我的評價'),
      ),
      OutlinedButton(
        onPressed: () => context.push('/account/browsing'),
        child: const UiText('最近瀏覽與個人化'),
      ),
    ],
  );
}

class BrowsingScreen extends ConsumerWidget {
  const BrowsingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => RequestView(
    key: ValueKey(ref.watch(writesProvider).revision),
    load: () async {
      final api = ref.read(apiProvider);
      final preference = await api.request('GET', 'personalization');
      final products = await api.request('GET', 'browsing');
      return {'preference': preference, 'products': products};
    },
    render: (data, reload) {
      final enabled = data['preference']['enabled'] == true;
      final products = objects(data['products'])
          .map(DiscoveryProduct.new)
          .toList();
      final writes = ref.watch(writesProvider);
      final locked = writes.busy || writes.pending != null;
      return ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(ui(context, '最近瀏覽與個人化'), style: TextStyle(fontSize: 28)),
          Text(ui(context, '個人化用於最近瀏覽與推薦；關閉時會立即清除瀏覽紀錄，且不再記錄。')),
          SwitchListTile(
            title: Text(ui(context, '個人化')),
            value: enabled,
            onChanged: locked
                ? null
                : (value) async {
                    try {
                      await writes.run('PUT', 'personalization', {
                        'enabled': value,
                      });
                      reload();
                    } catch (e) {
                      if (context.mounted) message(context, e);
                    }
                  },
          ),
          if (!enabled) Text(ui(context, '個人化已關閉，不會記錄瀏覽紀錄')),
          if (enabled && products.isEmpty) Text(ui(context, '目前沒有瀏覽紀錄')),
          if (enabled)
            for (final product in products)
              discoveryProductTile(context, product),
          WriteButton(
            label: ui(context, '清除全部瀏覽紀錄'),
            enabled: products.isNotEmpty,
            action: () async {
              await writes.run('DELETE', 'browsing', {});
              reload();
            },
          ),
        ],
      );
    },
  );
}

const calendarTypes = {
  'RELEASE': '發售',
  'PREORDER_DEADLINE': '預購截止',
  'PREORDER_ARRIVAL': '預估到貨',
};

String calendarMonth(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

class ReleaseEvent {
  final String id, type, productId, title;
  final Json content;
  final String? start, end, month;
  final bool allDay, monthOnly, estimated;
  ReleaseEvent(Json j)
    : content = j,
      id = j['id'] as String,
      type = j['type'] as String,
      productId = j['productId'] as String,
      title = j['title'] as String,
      start = j['start'] as String?,
      end = j['end'] as String?,
      month = j['month'] as String?,
      allDay = j['allDay'] == true,
      monthOnly = j['monthOnly'] == true,
      estimated = j['estimated'] == true;
  String get groupMonth => monthOnly ? month! : start!.substring(0, 7);
  String get dateText {
    if (monthOnly) return '$month（日期未定）';
    if (!allDay) return dateLabel(start);
    final first = start!.substring(0, 10);
    // Calendar end is exclusive, including estimated arrival intervals.
    final last = end == null ? first : exclusiveEndToLastDay(end!);
    return first == last ? first : '$first ～ $last';
  }

  String get typeLabel => calendarTypes[type] ?? '商品時程';
}

Map<String, List<ReleaseEvent>> groupReleaseEvents(
  List<ReleaseEvent> events, {
  String? fromMonth,
}) {
  final groups = <String, List<ReleaseEvent>>{};
  for (final event in events) {
    // An arrival interval may begin before the requested month. Keep the full
    // date range visible, grouped under the first month currently being viewed.
    final month = fromMonth != null && event.groupMonth.compareTo(fromMonth) < 0
        ? fromMonth
        : event.groupMonth;
    groups.putIfAbsent(month, () => []).add(event);
  }
  return {for (final key in groups.keys.toList()..sort()) key: groups[key]!};
}

class ReleaseCalendarScreen extends ConsumerStatefulWidget {
  const ReleaseCalendarScreen({super.key});
  @override
  ConsumerState<ReleaseCalendarScreen> createState() =>
      _ReleaseCalendarScreenState();
}

class _ReleaseCalendarScreenState extends ConsumerState<ReleaseCalendarScreen> {
  late DateTime from;
  @override
  void initState() {
    super.initState();
    final taipei = DateTime.now().toUtc().add(const Duration(hours: 8));
    from = DateTime(taipei.year, taipei.month);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(ui(context, '發售日曆'), style: TextStyle(fontSize: 28)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: from.year > 2000 || from.month > 1
                      ? () => setState(
                          () => from = DateTime(from.year, from.month - 1),
                        )
                      : null,
                  child: Text(ui(context, '上個月')),
                ),
                Text(calendarMonth(from)),
                TextButton(
                  onPressed: from.year < 2100 || from.month < 12
                      ? () => setState(
                          () => from = DateTime(from.year, from.month + 1),
                        )
                      : null,
                  child: Text(ui(context, '下個月')),
                ),
              ],
            ),
          ],
        ),
      ),
      Expanded(
        child: RequestView(
          key: ValueKey(calendarMonth(from)),
          load: () => ref
              .read(apiProvider)
              .publicGet('calendar?from=${calendarMonth(from)}&months=1'),
          render: (data, reload) {
            final groups = groupReleaseEvents(
              objects(data).map(ReleaseEvent.new).toList(),
              fromMonth: calendarMonth(from),
            );
            return ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (groups.isEmpty) Text(ui(context, '本月沒有發售或預購時程')),
                for (final group in groups.entries)
                  infoCard(group.key, [
                    for (final event in group.value)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TranslationNotice(
                              data: event.content,
                              fields: const ['title'],
                            ),
                            Text(event.title),
                          ],
                        ),
                        subtitle: Text(
                          '${uiLabel(context, calendarTypes, event.type) ?? ui(context, '商品時程')} · ${event.monthOnly
                              ? ui(context, '{p0}（日期未定）', [event.month])
                              : !event.allDay
                              ? dateLabel(event.start, context)
                              : event.dateText}${event.estimated ? ui(context, '（預估）') : ''}',
                        ),
                        onTap: () => context.push(
                          event.type == 'RELEASE'
                              ? '/products/${Uri.encodeComponent(event.productId)}'
                              : '/batches/${Uri.encodeComponent(event.id)}',
                        ),
                      ),
                  ]),
              ],
            );
          },
        ),
      ),
    ],
  );
}
