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
}
