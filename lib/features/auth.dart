import '../l10n/ui.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/identity.dart';
import '../core/providers.dart';
import 'common.dart';
import 'discovery.dart';
import 'finance.dart';
import 'engagement.dart';
import 'display_settings.dart';
import 'oidc_buttons.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? initialChallenge;
  const LoginScreen({super.key, this.initialChallenge});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final form = GlobalKey<FormState>();
  // 登入：identifier 為手機或 Email。註冊：phone＋email＋password（不再有帳號名稱與暱稱）。
  final identifier = TextEditingController(),
      phone = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      mfaCode = TextEditingController();
  bool registering = false, busy = false;

  /// P11：帳號已啟用雙因素驗證時，密碼正確後回傳的一次性 challenge。
  String? challenge;
  @override
  void initState() {
    super.initState();
    challenge = widget.initialChallenge;
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialChallenge != oldWidget.initialChallenge) {
      challenge = widget.initialChallenge;
    }
  }

  @override
  void dispose() {
    mfaCode.dispose();
    identifier.dispose();
    phone.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final api = ref.read(apiProvider);
      String loginId;
      if (registering) {
        final mail = normalizeEmail(email.text)!;
        await api.register(
          email: mail,
          phone: normalizePhone(phone.text)!,
          password: password.text,
        );
        if (mounted) {
          setState(() => registering = false);
          identifier.text = mail;
        }
        loginId = mail;
      } else {
        loginId = normalizeLoginId(identifier.text)!;
      }
      String? next;
      try {
        next = await api.login(loginId, password.text);
      } on ShopError catch (e) {
        // 不透露帳號是否存在
        if (e.status == 401) throw ShopError.ui('手機／Email 或密碼不正確', status: 401);
        // 登入失敗次數過多：顯示伺服器說明（何時可以再試）
        if (e.status == 429) {
          throw ShopError(
            e.detail ?? '嘗試次數過多，請稍後再試',
            status: 429,
            translateMessage: e.detail == null,
          );
        }
        rethrow;
      }
      password.clear();
      if (next != null) {
        if (mounted) setState(() => challenge = next);
        return;
      }
      await ref.read(writesProvider).restore();
      if (mounted) context.go('/products');
    } catch (e) {
      if (mounted) message(context, e);
    } finally {
      password.clear();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verify() async {
    final code = normalizeMfaCode(mfaCode.text);
    if (code == null) {
      message(context, ShopError(ui(context, '請輸入驗證碼或備用碼')));
      return;
    }
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).loginMfa(challenge!, code);
      mfaCode.clear();
      await ref.read(writesProvider).restore();
      if (mounted) context.go('/products');
    } on ShopError catch (e) {
      // 過期或已用過的 challenge：回到密碼步驟重新開始
      if (e.status == 401 && mounted) {
        setState(() => challenge = null);
        message(
          context,
          ShopError(ui(context, '驗證碼不正確或已過期，請重新登入'), status: 401),
        );
      } else if (mounted) {
        message(
          context,
          e.status == 429
              ? ShopError(e.detail ?? ui(context, '嘗試次數過多，請稍後再試'))
              : e,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => challenge != null
      ? ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const UiText(
              '雙因素驗證',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const UiText('此帳號已啟用雙因素驗證，請輸入驗證 App 的 6 位數驗證碼，或一組備用碼。'),
            const SizedBox(height: 24),
            field(
              mfaCode,
              ui(context, '驗證碼'),
              keyboard: TextInputType.visiblePassword,
            ),
            FilledButton(
              onPressed: busy ? null : verify,
              child: UiText(busy ? '驗證中…' : '驗證並登入'),
            ),
            TextButton(
              onPressed: busy ? null : () => setState(() => challenge = null),
              child: const UiText('返回'),
            ),
          ],
        )
      : ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const UiText(
              '收藏，從這裡開始。',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            UiText(registering ? '建立 Figura 會員' : '登入後管理收藏與訂單'),
            const SizedBox(height: 32),
            Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!registering)
                    field(
                      identifier,
                      ui(context, '手機或 Email'),
                      keyboard: TextInputType.emailAddress,
                      validator: (v) => normalizeLoginId(v) == null
                          ? ui(context, '請輸入 09 開頭的手機號碼或有效的 Email')
                          : null,
                    ),
                  if (registering) ...[
                    field(
                      phone,
                      ui(context, '手機號碼'),
                      keyboard: TextInputType.phone,
                      validator: (v) => normalizePhone(v) == null
                          ? ui(context, '請輸入 09 開頭的 10 碼手機')
                          : null,
                    ),
                    field(
                      email,
                      'Email',
                      keyboard: TextInputType.emailAddress,
                      validator: (v) => normalizeEmail(v) == null
                          ? ui(context, 'Email 格式不正確')
                          : null,
                    ),
                  ],
                  field(
                    password,
                    ui(context, '密碼'),
                    secret: true,
                    validator: (v) => v == null || v.isEmpty
                        ? ui(context, '請填寫密碼')
                        : utf8.encode(v).length > 72
                        ? ui(context, '密碼不可超過 72 bytes')
                        : registering && v.length < 12
                        ? ui(context, '密碼至少 12 字元')
                        : null,
                  ),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: UiText(
                      busy
                          ? '處理中…'
                          : registering
                          ? '註冊並登入'
                          : '登入',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => registering = !registering),
                    child: UiText(registering ? '已有帳號，登入' : '建立新帳號'),
                  ),
                  if (!registering) OidcButtons(enabled: !busy),
                ],
              ),
            ),
          ],
        );
}

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      const DisplaySettings(),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: () => context.push('/account/site-pages'),
            child: const UiText('政策與說明'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/account/support-ai'),
            child: const UiText('政策助理（實驗）'),
          ),
        ],
      ),
      if (!ref.watch(apiProvider).signedIn)
        const Expanded(child: LoginScreen())
      else
        Expanded(child: member(context, ref)),
    ],
  );

  Widget member(BuildContext context, WidgetRef ref) => RequestView(
    load: () => ref.read(apiProvider).request('GET', 'me'),
    render: (data, reload) {
      final mail = data['email'] as String?, mobile = data['phone'] as String?;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          infoCard(ui(context, '會員資料'), [
            Text(ui(context, 'Email：{p0}', [mail ?? ui(context, '未設定')])),
            if (mail != null)
              // Email 驗證信目前為測試環境模擬、不會真的寄出：只顯示狀態，不要求去收信
              UiText(
                data['emailVerified'] == true ? 'Email 已驗證' : 'Email 尚未驗證',
              ),
            Text(ui(context, '手機：{p0}', [mobile ?? ui(context, '未設定')])),
          ], translateTitle: true),
          // P13: grouped by task, same entries and labels as before.
          const SizedBox(height: 16),
          AccountSectionTitle(ui(context, '訂單與購物')),
          OutlinedButton(
            onPressed: () => context.push('/account/shipments'),
            child: const UiText('我的出貨'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/addresses'),
            child: const UiText('收件地址'),
          ),
          const SizedBox(height: 16),
          AccountSectionTitle(ui(context, '會員權益')),
          OutlinedButton(
            onPressed: () => context.push('/account/loyalty'),
            child: const UiText('會員權益中心'),
          ),
          const InvoiceAccountLinks(),
          const ReviewDiscoveryAccountLinks(),
          OutlinedButton(
            onPressed: () => context.push('/account/coupons'),
            child: const UiText('優惠券中心'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/account/favorites'),
            child: const UiText('我的收藏'),
          ),
          const SizedBox(height: 16),
          AccountSectionTitle(ui(context, '通知與服務')),
          OutlinedButton(
            onPressed: () => context.push('/account/notification-preferences'),
            child: const UiText('通知設定'),
          ),
          const NotificationsEntry(),
          OutlinedButton(
            onPressed: () => context.push('/account/push-devices'),
            child: const UiText('推播裝置'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/account/support-tickets'),
            child: const UiText('客服中心'),
          ),
          const SizedBox(height: 16),
          AccountSectionTitle(ui(context, '帳號與隱私')),
          OutlinedButton(
            onPressed: () => context.push('/account/identities'),
            child: const UiText('已綁定帳號'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/account/security'),
            child: const UiText('帳號安全'),
          ),
          OutlinedButton(
            onPressed: () => context.push('/account/privacy'),
            child: const UiText('隱私與個人資料'),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: ref.watch(writesProvider).busy
                ? null
                : () async {
                    try {
                      await ref.read(apiProvider).logout();
                    } catch (e) {
                      if (context.mounted) message(context, e);
                    }
                    await ref.read(writesProvider).restore();
                    if (context.mounted) context.go('/login');
                  },
            child: const UiText('登出此裝置'),
          ),
          const SizedBox(height: 24),
          const UiText('目前付款與配送為模擬流程，尚未接入正式服務。'),
        ],
      );
    },
  );
}

/// P13: small section heading for the member page groups.
class AccountSectionTitle extends StatelessWidget {
  final String label;
  const AccountSectionTitle(this.label, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    // Marked as a heading so screen-reader heading navigation can jump between groups.
    child: Semantics(
      header: true,
      child: UiText(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );
}
