import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/app_version.dart';
import 'package:figura/core/storage.dart';

import 'api_test.dart' show Adapter, response, apiFor;

void main() {
  test('appVersionCode equals the pubspec build number', () {
    final version = RegExp(
      r'^version:\s*\S+\+(\d+)\s*$',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!;
    expect(
      appVersionCode,
      int.parse(version.group(1)!),
      reason: 'bump lib/core/app_version.dart with pubspec.yaml',
    );
  });

  test('every request carries the build number', () async {
    final adapter = Adapter((o) async => response(200, {'items': []}));
    final api = apiFor(adapter, MemoryStore());
    await api.publicGet('products');
    expect(
      adapter.requests.single.headers['X-App-Version-Code'],
      '$appVersionCode',
    );
  });

  test(
    '426 APP_UPDATE_REQUIRED blocks the App and is not an uncertain write',
    () async {
      final adapter = Adapter(
        (o) async => ResponseBody.fromString(
          jsonEncode({
            'code': 1,
            'errorCode': appUpdateRequiredCode,
            'message': '請更新 App',
            'data': {
              'minVersionCode': 9,
              'updateUrl': 'https://example.test/figura.apk',
            },
          }),
          426,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        ),
      );
      final api = apiFor(adapter, MemoryStore());
      var notified = 0;
      api.addListener(() => notified++);
      try {
        await api.publicGet('products');
        fail('expected ShopError');
      } on ShopError catch (e) {
        expect(e.status, 426);
        expect(e.errorCode, appUpdateRequiredCode);
        expect(e.uncertain, isFalse);
      }
      expect(api.updateRequired, isTrue);
      expect(api.updateUrl, 'https://example.test/figura.apk');
      expect(notified, 1);
    },
  );

  test('the installed build number (not the constant) is sent, and the exchange-rate path is covered', () async {
    final adapter = Adapter((o) async => response(200, {'rates': []}));
    final api = ShopApi(
      store: MemoryStore(),
      baseUrl: 'https://shop.example/figura/api/',
      client: Dio()..httpClientAdapter = adapter,
      versionCode: 7,
    );
    await api.exchangeRates();
    expect(adapter.requests.single.headers['X-App-Version-Code'], '7');
  });

  test('a 426 on a request outside _send (exchange rates) still shows the update screen', () async {
    final adapter = Adapter(
      (o) async => ResponseBody.fromString(
        jsonEncode({
          'code': 1,
          'errorCode': appUpdateRequiredCode,
          'data': {'minVersionCode': 9},
        }),
        426,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );
    final api = apiFor(adapter, MemoryStore());
    await expectLater(api.exchangeRates(), throwsA(anything));
    expect(api.updateRequired, isTrue);
  });
}
