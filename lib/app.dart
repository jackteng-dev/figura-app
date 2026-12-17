import 'l10n/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/api.dart';
import 'core/models.dart';
import 'core/providers.dart';
import 'core/locale_settings.dart';
import 'core/reference_currency.dart';
import 'l10n/app_localizations.dart';
import 'features/account_security.dart';
import 'features/auth.dart';
import 'features/catalog.dart';
import 'features/common.dart';
import 'features/connected_accounts.dart';
import 'features/discovery.dart';
import 'features/engagement.dart';
import 'features/finance.dart';
import 'features/loyalty.dart';
import 'features/orders.dart';
import 'features/promotions.dart';
import 'features/reviews.dart';
import 'features/shipments.dart';
import 'features/shopping.dart';
import 'features/native_integrations.dart';
import 'features/support.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final api = ref.read(apiProvider);
  final router = GoRouter(
    initialLocation: '/products',
    refreshListenable: api,
    redirect: (context, state) {
      final path = state.uri.path;
      final public =
          path == '/login' ||
          path == '/account' ||
          path == '/account/support-ai' ||
          path == '/promotions' ||
          path == '/calendar' ||
          path == '/account/site-pages' ||
          path.startsWith('/account/site-pages/') ||
          path.startsWith('/products') ||
          path.startsWith('/batches');
      if (!public && !api.signedIn) return '/login';
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            ShopShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/products',
            builder: (_, _) => const CatalogScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) => ProductScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/batches',
            builder: (_, _) => const CatalogScreen(preorder: true),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) => BatchScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/login',
            builder: (_, s) =>
                LoginScreen(initialChallenge: s.extra as String?),
          ),
          GoRoute(
            path: '/calendar',
            builder: (_, _) => const ReleaseCalendarScreen(),
          ),
          GoRoute(
            path: '/promotions',
            builder: (_, _) => const PromotionsScreen(),
          ),
          GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
          GoRoute(
            path: '/addresses',
            builder: (_, _) => const AddressesScreen(),
          ),
          GoRoute(
            path: '/account',
            builder: (_, _) => const AccountScreen(),
            routes: [
              GoRoute(
                path: 'support-ai',
                builder: (_, _) => const PolicyAssistantScreen(),
              ),
              GoRoute(
                path: 'invoice-profile',
                builder: (_, _) => const InvoiceProfileScreen(),
              ),
              GoRoute(
                path: 'reviews',
                builder: (_, _) => const MyReviewsScreen(),
                routes: [
                  GoRoute(
                    path: 'products/:id',
                    builder: (_, s) =>
                        ReviewEditorScreen(productId: s.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'browsing',
                builder: (_, _) => const BrowsingScreen(),
              ),
              GoRoute(
                path: 'invoices',
                builder: (_, _) => const InvoicesScreen(),
              ),
              GoRoute(
                path: 'loyalty',
                builder: (_, _) => const MemberCenterScreen(),
              ),
              GoRoute(
                path: 'coupons',
                builder: (_, _) => const CouponCenterScreen(),
              ),
              GoRoute(
                path: 'site-pages',
                builder: (_, _) => const SitePagesScreen(),
                routes: [
                  GoRoute(
                    path: ':slug',
                    builder: (_, s) =>
                        SitePageScreen(slug: s.pathParameters['slug']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'support-tickets',
                builder: (_, _) => const SupportTicketsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const NewSupportTicketScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, s) =>
                        SupportTicketScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'shipments',
                builder: (_, _) => const ShipmentsScreen(),
                routes: [
                  GoRoute(
                    path: ':id/tracking',
                    builder: (_, s) =>
                        ShipmentTrackingScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'favorites',
                builder: (_, _) => const FavoritesScreen(),
              ),
              GoRoute(
                path: 'notification-preferences',
                builder: (_, _) => const NotificationPreferencesScreen(),
              ),
              GoRoute(
                path: 'notifications',
                builder: (_, _) => const NotificationsScreen(),
              ),
              GoRoute(
                path: 'push-devices',
                builder: (_, _) => const PushDevicesScreen(),
              ),
              GoRoute(
                path: 'security',
                builder: (_, _) => const AccountSecurityScreen(),
              ),
              GoRoute(
                path: 'privacy',
                builder: (_, _) => const AccountPrivacyScreen(),
              ),
              GoRoute(
                path: 'identities',
                builder: (_, _) => const LinkedAccountsScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/checkout/stock',
            builder: (_, _) => const CheckoutScreen(),
          ),
          GoRoute(
            path: '/checkout/preorder/:id',
            builder: (_, s) => CheckoutScreen(batchId: s.pathParameters['id']!),
          ),
          GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
          GoRoute(
            path: '/orders/:kind/:id',
            redirect: (_, s) =>
                {'stock', 'preorder'}.contains(s.pathParameters['kind'])
                ? null
                : '/orders',
            builder: (_, s) => OrderScreen(
              id: s.pathParameters['id']!,
              preorder: s.pathParameters['kind'] == 'preorder',
            ),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class ShopApp extends ConsumerStatefulWidget {
  const ShopApp({super.key});
  @override
  ConsumerState<ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends ConsumerState<ShopApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final startup = ref.watch(startupProvider);
    final settings = ref.watch(localeSettingsProvider);
    // Item I: an outdated build is blocked before (and instead of) start-up errors, e.g. a 426 on the cold-start refresh.
    final updateRequired = ref.watch(apiProvider).updateRequired;
    final locale = resolveAppLocale(
      settings.language,
      View.of(context).platformDispatcher.locale,
    );
    ref.read(apiProvider).contentLocale = locale.languageCode == 'zh'
        ? 'zh-Hant'
        : locale.languageCode;
    if (!startup.isLoading && !startup.hasError) {
      ref.watch(referenceRatesProvider);
    }
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: "NotoSansTC",
      fontFamilyFallback: const [
        'Noto Sans JP',
        'Hiragino Sans',
        'Yu Gothic',
        'Meiryo',
        'sans-serif',
      ],
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff284c42)),
      scaffoldBackgroundColor: const Color(0xfff5f4ef),
      cardTheme: const CardThemeData(color: Colors.white, elevation: 0),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xfff5f4ef),
        surfaceTintColor: Colors.transparent,
      ),
    );
    if (updateRequired) {
      return MaterialApp(
        locale: locale,
        supportedLocales: const [
          traditionalChinese,
          Locale('en'),
          Locale('ja'),
        ],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: theme,
        home: UpdateRequiredScreen(updateUrl: ref.read(apiProvider).updateUrl),
      );
    }
    if (startup.isLoading || startup.hasError) {
      return MaterialApp(
        locale: locale,
        supportedLocales: const [
          traditionalChinese,
          Locale('en'),
          Locale('ja'),
        ],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: theme,
        home: Scaffold(
          body: Center(
            child: startup.isLoading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const UiText('無法確認登入狀態'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => ref.invalidate(startupProvider),
                        child: const UiText('重新連線'),
                      ),
                      TextButton(
                        onPressed: () async {
                          try {
                            await ref.read(apiProvider).logout();
                          } catch (_) {
                            /* Local sign-out still completes. */
                          }
                          ref.invalidate(startupProvider);
                        },
                        child: const UiText('清除本機登入並繼續'),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    return MaterialApp.router(
      title: 'Figura',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [traditionalChinese, Locale('en'), Locale('ja')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: theme,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class ShopShell extends ConsumerWidget {
  final String path;
  final Widget child;
  const ShopShell({super.key, required this.path, required this.child});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final writes = ref.watch(writesProvider), api = ref.watch(apiProvider);
    // Item I: the API refused this build as outdated; nothing else can work until the App is updated.
    if (api.updateRequired) {
      return UpdateRequiredScreen(updateUrl: api.updateUrl);
    }
    final index = path.startsWith('/batches')
        ? 1
        : path.startsWith('/cart') || path.startsWith('/checkout')
        ? 2
        : path.startsWith('/orders')
        ? 3
        : path.startsWith('/account') ||
              path.startsWith('/addresses') ||
              path.startsWith('/login')
        ? 4
        : 0;
    return Scaffold(
      appBar: AppBar(
        title: const UiText(
          'Figura',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        leading: context.canPop()
            ? BackButton(onPressed: () => context.pop())
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: UiText(
                // 不顯示系統自動產生的帳號名稱／暱稱
                api.signedIn ? '會員中心' : '收藏品商店',
              ),
            ),
          ),
        ],
      ),
      body: NativeIntegrations(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  if (writes.pending != null) const PendingBanner(),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(
                        '${writes.revision}/${Localizations.localeOf(context)}',
                      ),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(
          ['/products', '/batches', '/cart', '/orders', '/account'][i],
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.toys_outlined),
            label: ui(context, '現貨'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.schedule),
            label: ui(context, '預購'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            label: ui(context, '購物車'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long),
            label: ui(context, '訂單'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: ui(context, '會員'),
          ),
        ],
      ),
    );
  }
}

class PendingBanner extends ConsumerWidget {
  const PendingBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final writes = ref.watch(writesProvider), p = writes.pending!;
    return Material(
      color: const Color(0xffffedd1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiText(writes.busy ? '正在確認操作…' : '上一筆操作尚未確認。新寫入已暫停，請先核對。'),
            if (!writes.busy)
              Wrap(
                spacing: 12,
                children: [
                  if (p.replayable)
                    TextButton(
                      onPressed: () async {
                        try {
                          final result = await writes.retry();
                          if (context.mounted) {
                            message(context, ui(context, '已確認原操作'));
                            if (p.path == 'support-tickets' ||
                                p.path.startsWith('support-tickets/')) {
                              final ticket = object(
                                object(result)['current'],
                              )['ticket'];
                              if (ticket is Map && ticket['id'] is String) {
                                context.go(
                                  '/account/support-tickets/${Uri.encodeComponent(ticket['id'] as String)}',
                                );
                              }
                              return;
                            }
                            if (p.path.startsWith('shipments/')) {
                              await showShipmentAdjustment(context, result);
                              return;
                            }
                            if (result is Map && result['order'] != null) {
                              final preorder =
                                  p.path.startsWith('preorders') ||
                                  p.path.startsWith('preorder-payments');
                              context.go(
                                '/orders/${preorder ? 'preorder' : 'stock'}/${result['order']['id']}',
                              );
                            } else if (result is Map &&
                                result['orders'] is List) {
                              // 統一結帳：一張直接到詳情，多張到訂單中心
                              final placed = result['orders'] as List;
                              context.go(
                                placed.length == 1
                                    ? '/orders/${placed.first['kind'] == 'PREORDER' ? 'preorder' : 'stock'}/${placed.first['id']}'
                                    : '/orders',
                              );
                            }
                          }
                        } catch (e) {
                          if (context.mounted) {
                            message(
                              context,
                              p.path.startsWith('shipments/') &&
                                      e is ShopError &&
                                      e.status == 409
                                  ? ui(context, '出貨單已變更')
                                  : p.path.startsWith('reviews/') &&
                                        e is ShopError &&
                                        e.status == 404
                                  ? ui(context, reviewsUnavailable)
                                  : (p.path.startsWith('promotions/') ||
                                            p.path.startsWith('reviews/')) &&
                                        e is ShopError &&
                                        e.status == 409
                                  ? e.detail ?? shopErrorText(context, e)
                                  : e,
                            );
                          }
                        }
                      },
                      child: const UiText('以原編號核對／重試'),
                    ),
                  if (!p.replayable)
                    TextButton(
                      onPressed: () async {
                        try {
                          final resource = p.path.startsWith('cart')
                              ? 'cart'
                              : p.path == 'notification-preferences'
                              ? 'notification-preferences'
                              : p.path == 'invoice-profile'
                              ? 'invoice-profile'
                              : p.path == 'personalization'
                              ? 'personalization'
                              : p.path == 'browsing'
                              ? 'browsing'
                              : p.path == 'birthday' || p.path == 'referral'
                              ? 'loyalty'
                              : p.path.startsWith('favorites/')
                              ? 'favorites/ids'
                              : p.path.startsWith('product-alerts/')
                              ? 'product-alerts'
                              : p.path == 'notifications/read'
                              ? 'notifications?page=1&pageSize=20&unread=false'
                              : p.path.startsWith('push-devices/')
                              ? 'push-devices'
                              : p.path.startsWith('identities/')
                              ? 'identities'
                              : p.path.startsWith('addresses')
                              ? 'addresses'
                              : p.path.startsWith('orders/')
                              ? p.path.split('/').take(2).join('/')
                              : 'me';
                          final data = await ref
                              .read(apiProvider)
                              .request('GET', resource);
                          if (!context.mounted) return;
                          final summary = resource == 'cart'
                              ? [
                                  ...objects(data['items']).map(
                                    (i) => ui(context, '現貨 {p0} × {p1}', [
                                      i['title'],
                                      i['quantity'],
                                    ]),
                                  ),
                                  ...objects(data['preorders']).map(
                                    (i) => ui(context, '預購 {p0}（{p1}）× {p2}', [
                                      i['title'],
                                      i['batchName'],
                                      i['quantity'],
                                    ]),
                                  ),
                                ].join('\n')
                              : resource == 'addresses'
                              ? objects(data)
                                    .map((a) => Address(a).label)
                                    .join('\n')
                              : resource == 'notification-preferences'
                              ? notificationPreferencesSummary(
                                  object(data),
                                  context,
                                )
                              : resource == 'push-devices'
                              ? pushDevicesSummary(data, context)
                              : resource == 'identities'
                              ? identitiesSummary(data, context)
                              : resource == 'invoice-profile'
                              ? '${ui(context, invoiceNotice)}\n${invoiceProfileSummary(object(data), context)}'
                              : resource == 'personalization'
                              ? ui(context, '個人化：{p0}', [
                                  data['enabled'] == true
                                      ? ui(context, '開')
                                      : ui(context, '關'),
                                ])
                              : resource == 'browsing'
                              ? objects(data).map((p) => p['title']).join('\n')
                              : resource == 'loyalty'
                              ? ui(
                                  context,
                                  '生日：{p0}\n我的推薦碼：{p1}\n可填寫推薦碼：{p2}\n{p3}',
                                  [
                                    dateLabel(data['birthday'], context),
                                    data['referralCode'] ?? ui(context, '尚未產生'),
                                    data['referralAvailable'] == true
                                        ? ui(context, '是')
                                        : ui(context, '否'),
                                    p.path == 'referral' && p.method == 'POST'
                                        ? ui(
                                            context,
                                            '原填寫推薦碼：{p0}\n若目前已無法填寫，請勿再送出；結果有疑問請聯絡客服。',
                                            [p.body['code']],
                                          )
                                        : '',
                                  ],
                                )
                              : resource == 'favorites/ids'
                              ? ui(context, '目前收藏商品：{p0}', [
                                  (data['productIds'] as List).join('、'),
                                ])
                              : resource == 'product-alerts'
                              ? objects(data)
                                    .map(
                                      (a) =>
                                          '${a['title']}：${(a['kinds'] as List).map((k) => uiLabel(context, alertLabels, k) ?? k).join('、')}',
                                    )
                                    .join('\n')
                              : resource.startsWith('notifications?')
                              ? ui(context, '未讀通知：{p0} 則', [data['unread']])
                              : resource == 'me'
                              // 舊版 App 留下的「修改暱稱」待核對操作：暱稱已停用，顯示目前會員資料供核對後解除
                              ? ui(
                                  context,
                                  '暱稱功能已停用，這筆修改不會再送出。\nEmail：{p0}\n手機：{p1}',
                                  [
                                    data['email'] ?? ui(context, '未設定'),
                                    data['phone'] ?? ui(context, '未設定'),
                                  ],
                                )
                              : statusLabel(data['status'], context);
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const UiText('目前伺服器資料'),
                              content: SingleChildScrollView(
                                child: Text(
                                  summary.isEmpty ? ui(ctx, '目前沒有資料') : summary,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const UiText('保留待核對'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const UiText('已核對，解除鎖定'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await writes.confirmAfterRead();
                          }
                        } catch (e) {
                          if (context.mounted) message(context, e);
                        }
                      },
                      child: const UiText('重讀目前資料並核對'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

void runShopApp(ShopApi api) => runApp(
  ProviderScope(
    overrides: [apiProvider.overrideWith((ref) => api)],
    child: const ShopApp(),
  ),
);

/// Shown instead of every page when the API answers 426 APP_UPDATE_REQUIRED for this build.
class UpdateRequiredScreen extends StatelessWidget {
  final String? updateUrl;
  const UpdateRequiredScreen({super.key, this.updateUrl});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.system_update, size: 48),
              const SizedBox(height: 16),
              const UiText(
                '請更新 App 後再使用',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const UiText(
                '這個版本已不再支援。請安裝最新版本，你的帳號與訂單不受影響。',
                textAlign: TextAlign.center,
              ),
              if (updateUrl != null) ...[
                const SizedBox(height: 16),
                SelectableText(updateUrl!, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
