// Commerce V3 P11: account security (MFA, sessions, events) and privacy (consent, export, deletion).
// Passwords, MFA secrets and backup codes are kept only in widget state; they are never written
// to the pending-write store, logs or analytics.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/identity.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../l10n/ui.dart';
import 'common.dart';

const _eventLabels = {
  'LOGIN_NEW_DEVICE': '新裝置登入',
  'LOGIN_LOCKED': '登入嘗試過多，暫時鎖定',
  'MFA_ENABLED': '啟用雙因素驗證',
  'MFA_DISABLED': '停用雙因素驗證',
  'MFA_BACKUP_REGENERATED': '重新產生備用碼',
  'SESSION_REVOKED': '登出其他裝置',
  'PASSWORD_CHANGED': '密碼已變更',
  'PRIVACY_EXPORT': '匯出個人資料',
  'DELETION_REQUESTED': '申請刪除帳號',
  'DELETION_CANCELLED': '取消刪除申請',
};
String _date(BuildContext context, Object? v) =>
    dateLabel(v as String?, context);

String securityEventLabel(Object? kind) => _eventLabels[kind] ?? '$kind';

const _deletionLabels = {
  'REQUESTED': '冷靜期／待審核',
  'CANCELLED': '已取消',
  'APPROVED': '已核准，等待執行',
  'REJECTED': '已駁回',
  'EXECUTED': '已刪除',
};
String deletionStatusLabel(Object? status) =>
    _deletionLabels[status] ?? '$status';

/// Server message for definite 4xx answers (e.g. wrong code); generic otherwise.
String errorText(BuildContext context, Object e) => e is ShopError
    ? (e.detail ?? shopErrorText(context, e))
    : ui(context, '操作失敗，請稍後重試');

void _show(BuildContext context, Object e) => ScaffoldMessenger.of(context)
    .showSnackBar(
      SnackBar(content: Text(e is String ? e : errorText(context, e))),
    );

/// Review fix (P11): while a command's result is unknown (no response / 5xx), its requestId AND body
/// are frozen. Retrying the same kind resends exactly the original body, even if the form changed,
/// so a late original can never overwrite a newer choice. A definite answer releases the latch.
class CommandLatch {
  String? kind, id;
  Json? body;
  bool uncertain = false;
  final String Function() newId;
  CommandLatch([String Function()? newId])
    : newId = newId ?? (() => const Uuid().v4());

  String requestId(String k) {
    if (kind == k && uncertain) return id!;
    kind = k;
    id = newId();
    body = null;
    uncertain = false;
    return id!;
  }

  /// Returns the body to send: the frozen original while uncertain, otherwise [b] (remembered).
  Json bodyFor(Json b) {
    if (b['requestId'] != id) return b;
    if (uncertain && body != null) return body!;
    body = Map<String, dynamic>.from(b);
    return b;
  }

  void settle(Object? error) {
    final unknown =
        error != null &&
        (error is! ShopError ||
            error.uncertain ||
            error.status == null ||
            error.status! >= 500);
    if (unknown) {
      uncertain = true;
      return;
    }
    kind = null;
    id = null;
    body = null;
    uncertain = false;
  }
}

/// Routes command bodies through a [CommandLatch]; reads pass straight through.
class LatchedApi {
  final ShopApi api;
  final CommandLatch latch;
  LatchedApi(this.api, this.latch);
  Future<dynamic> request(String method, String path, {Json? body}) async {
    final command = body != null && body['requestId'] == latch.id;
    try {
      final r = await api.request(
        method,
        path,
        body: body == null ? null : latch.bodyFor(body),
      );
      if (command) latch.settle(null);
      return r;
    } catch (e) {
      if (command) latch.settle(e);
      rethrow;
    }
  }
}

class AccountSecurityScreen extends ConsumerStatefulWidget {
  const AccountSecurityScreen({super.key});
  @override
  ConsumerState<AccountSecurityScreen> createState() =>
      _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends ConsumerState<AccountSecurityScreen> {
  Json? status;
  List<Json> sessions = [], events = [];
  String? error, setupToken, secret;
  List<String> codes = [];
  String mode = 'idle';
  bool busy = false;
  final password = TextEditingController(), code = TextEditingController();
  // Unknown result: same requestId is reused when the user retries the same action.
  final latch = CommandLatch();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    password.dispose();
    code.dispose();
    super.dispose();
  }

  String requestId(String kind) => latch.requestId(kind);

  Future<void> load() async {
    final api = ref.read(apiProvider);
    try {
      final results = await Future.wait([
        api.request('GET', 'security/mfa'),
        api.request('GET', 'security/sessions'),
        api.request('GET', 'security/events'),
      ]);
      if (!mounted) return;
      setState(() {
        status = object(results[0]);
        sessions = objects(results[1]);
        events = objects(results[2]);
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = errorText(context, e));
    }
  }

  void reset() => setState(() {
    mode = 'idle';
    setupToken = null;
    secret = null;
    password.clear();
    code.clear();
  });

  Future<void> run(Future<void> Function(LatchedApi api) action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action(LatchedApi(ref.read(apiProvider), latch));
    } catch (e) {
      if (mounted) _show(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> startSetup() => run((api) async {
    final r = object(
      await api.request(
        'POST',
        'security/mfa/setup',
        body: {'password': password.text},
      ),
    );
    password.clear();
    setState(() {
      setupToken = r['setupToken'] as String;
      secret = r['secret'] as String;
    });
  });

  Future<void> enable() => run((api) async {
    final c = normalizeMfaCode(code.text, allowBackup: false);
    if (c == null) throw ui(context, '請輸入 6 位數驗證碼');
    final r = object(
      await api.request(
        'POST',
        'security/mfa/enable',
        body: {
          'requestId': requestId('enable'),
          'setupToken': setupToken,
          'code': c,
        },
      ),
    );
    final issued = (r['codes'] as List? ?? []).cast<String>();
    reset();
    setState(() => codes = issued);
    await load();
  });

  Future<void> disable() => run((api) async {
    final c = normalizeMfaCode(code.text, allowBackup: true);
    if (c == null) throw ui(context, '請輸入驗證碼或備用碼');
    await api.request(
      'POST',
      'security/mfa/disable',
      body: {
        'requestId': requestId('disable'),
        'password': password.text,
        'code': c,
      },
    );
    reset();
    await load();
  });

  Future<void> regenerate() => run((api) async {
    final c = normalizeMfaCode(code.text, allowBackup: false);
    if (c == null) throw ui(context, '請輸入 6 位數驗證碼');
    final r = object(
      await api.request(
        'POST',
        'security/mfa/backup-codes',
        body: {'requestId': requestId('regenerate'), 'code': c},
      ),
    );
    final issued = (r['codes'] as List? ?? []).cast<String>();
    reset();
    setState(() => codes = issued);
    await load();
  });

  Future<void> revoke(Json s) => run((api) async {
    await api.request(
      'DELETE',
      'security/sessions/${Uri.encodeComponent('${s['realm']}')}/${Uri.encodeComponent('${s['deviceId']}')}',
      body: {'requestId': requestId('revoke:${s['realm']}${s['deviceId']}')},
    );
    await load();
  });

  Future<void> revokeOthers() => run((api) async {
    await api.request(
      'POST',
      'security/sessions/revoke-others',
      body: {'requestId': requestId('revoke-others')},
    );
    await load();
  });

  Widget mfaCard(BuildContext context) {
    final s = status;
    if (s == null) return const SizedBox.shrink();
    if (s['available'] != true) {
      return infoCard(ui(context, '雙因素驗證'), [
        const UiText('雙因素驗證目前未開放。'),
      ], translateTitle: true);
    }
    final enabled = s['enabled'] == true;
    return infoCard(ui(context, '雙因素驗證'), [
      UiText(
        enabled
            ? '已啟用：登入時除了密碼，還需要驗證 App 產生的 6 位數驗證碼。'
            : '未啟用。啟用後，登入時除了密碼還需要驗證碼，帳號更安全。',
      ),
      if (enabled) Text(ui(context, '剩餘備用碼：{p0}', [s['backupCodesRemaining']])),
      if (codes.isNotEmpty) ...[
        const SizedBox(height: 8),
        const UiText(
          '備用碼（只顯示這一次）',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const UiText('手機遺失時，可用備用碼登入，每組只能用一次。'),
        SelectableText(
          codes.join('\n'),
          style: const TextStyle(fontFamily: 'monospace'),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: codes.join('\n'))),
              child: const UiText('複製備用碼'),
            ),
            TextButton(
              onPressed: () => setState(() => codes = []),
              child: const UiText('我已保存'),
            ),
          ],
        ),
      ],
      const SizedBox(height: 8),
      if (mode == 'idle')
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!enabled)
              FilledButton(
                onPressed: () => setState(() => mode = 'setup'),
                child: const UiText('啟用雙因素驗證'),
              ),
            if (enabled) ...[
              FilledButton(
                onPressed: () => setState(() => mode = 'regenerate'),
                child: const UiText('重新產生備用碼'),
              ),
              OutlinedButton(
                onPressed: () => setState(() => mode = 'disable'),
                child: const UiText('停用雙因素驗證'),
              ),
            ],
          ],
        ),
      if (mode == 'setup' && setupToken == null) ...[
        field(password, ui(context, '請輸入目前密碼'), secret: true),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy ? null : startSetup,
              child: const UiText('下一步'),
            ),
            TextButton(onPressed: reset, child: const UiText('取消')),
          ],
        ),
      ],
      if (mode == 'setup' && setupToken != null) ...[
        const UiText('在驗證 App（如 Google Authenticator、1Password）新增帳號，輸入下方金鑰。'),
        SelectableText(
          secret ?? '',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
        ),
        OutlinedButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: secret ?? '')),
          child: const UiText('複製金鑰'),
        ),
        field(
          code,
          ui(context, '輸入 App 顯示的 6 位數驗證碼'),
          keyboard: TextInputType.number,
        ),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy ? null : enable,
              child: const UiText('確認啟用'),
            ),
            TextButton(onPressed: reset, child: const UiText('取消')),
          ],
        ),
      ],
      if (mode == 'disable') ...[
        field(password, ui(context, '目前密碼'), secret: true),
        field(
          code,
          ui(context, '驗證碼或備用碼'),
          keyboard: TextInputType.visiblePassword,
        ),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy ? null : disable,
              child: const UiText('停用'),
            ),
            TextButton(onPressed: reset, child: const UiText('取消')),
          ],
        ),
      ],
      if (mode == 'regenerate') ...[
        field(code, ui(context, '輸入 6 位數驗證碼'), keyboard: TextInputType.number),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy ? null : regenerate,
              child: const UiText('重新產生'),
            ),
            TextButton(onPressed: reset, child: const UiText('取消')),
          ],
        ),
      ],
    ], translateTitle: true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const UiText('帳號安全')),
    body: RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (status == null && error == null)
            const Center(child: CircularProgressIndicator()),
          mfaCard(context),
          infoCard(ui(context, '登入中的裝置'), [
            const UiText('IP 只顯示前段，裝置名稱為粗略判斷。'),
            for (final s in sessions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s['current'] == true
                      ? ui(context, '{p0}（目前裝置）', [s['clientSummary']])
                      : '${s['clientSummary']}',
                ),
                subtitle: Text(
                  '${_date(context, s['lastSeenAt'])} · ${s['ipMasked']}',
                ),
                trailing: s['current'] == true
                    ? null
                    : TextButton(
                        onPressed: busy ? null : () => revoke(s),
                        child: const UiText('登出'),
                      ),
              ),
            if (sessions.length > 1)
              OutlinedButton(
                onPressed: busy ? null : revokeOthers,
                child: const UiText('登出其他所有裝置'),
              ),
          ], translateTitle: true),
          infoCard(ui(context, '最近的安全紀錄'), [
            if (events.isEmpty) const UiText('尚無紀錄。'),
            for (final e in events)
              Text(
                '${_date(context, e['createdAt'])} · ${uiLabel(context, _eventLabels, e['kind']) ?? '${e['kind']}'} · ${e['clientSummary']}',
              ),
          ], translateTitle: true),
        ],
      ),
    ),
  );
}

class AccountPrivacyScreen extends ConsumerStatefulWidget {
  const AccountPrivacyScreen({super.key});
  @override
  ConsumerState<AccountPrivacyScreen> createState() =>
      _AccountPrivacyScreenState();
}

class _AccountPrivacyScreenState extends ConsumerState<AccountPrivacyScreen> {
  bool loaded = false,
      available = false,
      busy = false,
      email = false,
      push = false,
      confirmDelete = false;
  List<Json> exports = [], deletions = [];
  String? error;
  final exportPassword = TextEditingController(),
      deletePassword = TextEditingController(),
      reason = TextEditingController();
  final latch = CommandLatch();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    exportPassword.dispose();
    deletePassword.dispose();
    reason.dispose();
    super.dispose();
  }

  String requestId(String kind) => latch.requestId(kind);

  Future<void> load() async {
    final api = ref.read(apiProvider);
    try {
      final consent = object(await api.request('GET', 'privacy/consents'));
      final results = await Future.wait([
        api.request('GET', 'privacy/exports'),
        api.request('GET', 'privacy/deletion-requests'),
      ]);
      if (!mounted) return;
      setState(() {
        loaded = true;
        available = true;
        email = consent['marketingEmail'] == true;
        push = consent['marketingPush'] == true;
        exports = objects(results[0]);
        deletions = objects(results[1]);
        error = null;
      });
    } on ShopError catch (e) {
      // 404: the privacy feature is off.
      if (!mounted) return;
      setState(() {
        loaded = true;
        available = e.status != 404 && available;
        error = e.status == 404 ? null : errorText(context, e);
      });
    }
  }

  Future<void> run(
    Future<void> Function(LatchedApi api) action,
    String done,
  ) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action(LatchedApi(ref.read(apiProvider), latch));
      if (mounted) _show(context, ui(context, done));
      await load();
    } catch (e) {
      if (mounted) _show(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Json? get openDeletion {
    for (final d in deletions) {
      if (d['status'] == 'REQUESTED' || d['status'] == 'APPROVED') return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final open = openDeletion;
    return Scaffold(
      appBar: AppBar(title: const UiText('隱私與個人資料')),
      body: !loaded
          ? const Center(child: CircularProgressIndicator())
          : !available
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: error != null
                  ? Text(error!)
                  : const UiText('此功能目前未開放。如需匯出或刪除個人資料，請聯絡客服。'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                infoCard(ui(context, '行銷訊息'), [
                  const UiText('訂單、預購與帳號安全通知不受此設定影響。'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const UiText('同意接收促銷 Email'),
                    value: email,
                    onChanged: busy ? null : (v) => setState(() => email = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const UiText('同意接收促銷推播'),
                    value: push,
                    onChanged: busy ? null : (v) => setState(() => push = v),
                  ),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => run(
                            (api) => api.request(
                              'PUT',
                              'privacy/consents',
                              body: {
                                'requestId': requestId('consent'),
                                'marketingEmail': email,
                                'marketingPush': push,
                              },
                            ),
                            ui(context, '行銷訊息設定已更新。'),
                          ),
                    child: const UiText('儲存'),
                  ),
                ], translateTitle: true),
                infoCard(ui(context, '匯出個人資料'), [
                  const UiText(
                    '產生一份 JSON 檔，包含會員資料、地址、訂單、點數、評價與設定。每 24 小時可匯出一次，檔案保留 7 天。',
                  ),
                  const UiText('匯出檔請在網站「隱私與個人資料」頁下載。'),
                  field(exportPassword, ui(context, '請輸入目前密碼'), secret: true),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => run((api) async {
                            await api.request(
                              'POST',
                              'privacy/exports',
                              body: {
                                'requestId': requestId('export'),
                                'password': exportPassword.text,
                              },
                            );
                            exportPassword.clear();
                          }, ui(context, '個人資料已準備好，可在 7 天內下載。')),
                    child: const UiText('產生匯出檔'),
                  ),
                  for (final x in exports)
                    Text(
                      '${_date(context, x['createdAt'])} · ${((x['sizeBytes'] as num? ?? 0) / 1024).ceil()} KB · ${ui(context, x['status'] == 'READY' ? '可下載' : '已過期')}',
                    ),
                ], translateTitle: true),
                infoCard(ui(context, '刪除帳號'), [
                  if (open != null) ...[
                    Text(
                      ui(context, '目前狀態：{p0}', [
                        uiLabel(context, _deletionLabels, open['status']) ??
                            open['status'],
                      ]),
                    ),
                    Text(
                      ui(context, '冷靜期至 {p0}', [
                        _date(context, open['coolingUntil']),
                      ]),
                    ),
                    if ((open['blockers'] as List? ?? []).isNotEmpty)
                      Text(
                        ui(context, '需先完成：{p0}', [
                          (open['blockers'] as List).join('、'),
                        ]),
                      ),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => run(
                              (api) => api.request(
                                'POST',
                                'privacy/deletion-requests/${Uri.encodeComponent('${open['id']}')}/cancel',
                                body: {
                                  'requestId': requestId(
                                    'cancel:${open['id']}',
                                  ),
                                },
                              ),
                              ui(context, '已取消刪除申請。'),
                            ),
                      child: const UiText('取消刪除申請'),
                    ),
                  ] else ...[
                    const UiText(
                      '申請後有 7 天冷靜期，期間可以取消。審核通過且沒有未完成的訂單後，帳號會被停用並移除可識別的個人資料；訂單與付款紀錄依法保留一段期間後再匿名化。',
                    ),
                    field(deletePassword, ui(context, '請輸入目前密碼'), secret: true),
                    field(reason, ui(context, '原因（選填）')),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const UiText('我了解刪除後無法復原'),
                      value: confirmDelete,
                      onChanged: (v) =>
                          setState(() => confirmDelete = v == true),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: busy || !confirmDelete
                          ? null
                          : () => run((api) async {
                              await api.request(
                                'POST',
                                'privacy/deletion-requests',
                                body: {
                                  'requestId': requestId('delete'),
                                  'password': deletePassword.text,
                                  if (reason.text.trim().isNotEmpty)
                                    'reason': reason.text.trim(),
                                },
                              );
                              deletePassword.clear();
                              reason.clear();
                              confirmDelete = false;
                            }, ui(context, '已收到刪除申請。7 天冷靜期內可以取消。')),
                      child: const UiText('申請刪除帳號'),
                    ),
                  ],
                  for (final d in deletions)
                    Text(
                      '${_date(context, d['createdAt'])} · ${uiLabel(context, _deletionLabels, d['status']) ?? '${d['status']}'}',
                    ),
                ], translateTitle: true),
              ],
            ),
    );
  }
}
