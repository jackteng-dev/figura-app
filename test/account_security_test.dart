import 'package:figura/core/api.dart';
import 'package:figura/core/identity.dart';
import 'package:figura/features/account_security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MFA code normalization accepts TOTP and backup codes', () {
    expect(normalizeMfaCode(' 123 456 '), '123456');
    expect(normalizeMfaCode('12345'), isNull);
    expect(normalizeMfaCode('abcde-fghjk'), 'ABCDEFGHJK');
    expect(normalizeMfaCode('ABCDE-FGHJK', allowBackup: false), isNull);
    expect(
      normalizeMfaCode('ABCDE-FGHJ1'),
      isNull,
      reason: '1 is not in the backup alphabet',
    );
    expect(normalizeMfaCode(null), isNull);
  });

  test('security event and deletion labels fall back to the raw value', () {
    expect(securityEventLabel('LOGIN_NEW_DEVICE'), '新裝置登入');
    expect(securityEventLabel('SOMETHING_NEW'), 'SOMETHING_NEW');
    expect(deletionStatusLabel('APPROVED'), '已核准，等待執行');
    expect(deletionStatusLabel('X'), 'X');
  });

  testWidgets('server detail is preferred over the generic status message', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(
      errorText(ctx, ShopError('請檢查輸入內容', status: 400, detail: '驗證碼不正確')),
      '驗證碼不正確',
    );
    expect(errorText(ctx, ShopError('連線失敗，請稍後重試', status: 503)), '連線失敗，請稍後重試');
  });

  test('command latch freezes id and body while the result is unknown', () {
    var n = 0;
    final latch = CommandLatch(() => 'id-${++n}');
    final first = latch.requestId('consent');
    expect(latch.bodyFor({'requestId': first, 'email': true})['email'], true);
    latch.settle(ShopError('連線失敗', uncertain: true));
    final retry = latch.requestId('consent');
    expect(retry, first);
    expect(
      latch.bodyFor({'requestId': retry, 'email': false})['email'],
      true,
      reason: 'frozen original body',
    );
    latch.settle(null);
    expect(latch.requestId('consent'), 'id-2');
    latch.settle(ShopError('資料已更新', status: 409));
    expect(
      latch.requestId('consent'),
      'id-3',
      reason: 'definite answers release the latch',
    );
    latch.settle(ShopError('伺服器錯誤', status: 503));
    expect(
      latch.requestId('export'),
      'id-4',
      reason: 'other kinds start fresh',
    );
  });
}
