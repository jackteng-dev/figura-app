import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:figura/core/api.dart';
import 'package:figura/core/storage.dart';

import 'api_test.dart' show Adapter, response, apiFor;

ResponseBody refused(int retry) => ResponseBody.fromString(
  jsonEncode({
    'code': 1,
    'errorCode': maintenanceErrorCode,
    'message': '系統維護中',
    'data': {'retryAfterSeconds': retry},
  }),
  503,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
    'retry-after': ['$retry'],
  },
);

void main() {
  test(
    'a refused write is reported as maintenance, not as an uncertain write',
    () async {
      final api = apiFor(Adapter((_) async => refused(2700)), MemoryStore())
        ..accessToken = 'access'
        ..customer = {'id': 'owner'};
      try {
        await api.request('POST', 'cart/items', body: {'x': 1});
        fail('expected ShopError');
      } on ShopError catch (e) {
        expect(e.status, 503);
        expect(e.errorCode, maintenanceErrorCode);
        expect(
          e.uncertain,
          isFalse,
          reason: 'the API refused it before processing',
        );
        expect(e.message, '系統維護中，請稍後');
      }
      expect(api.maintenance, isTrue);
      final left = api.maintenanceUntil!.difference(DateTime.now()).inSeconds;
      expect(
        left,
        lessThanOrEqualTo(60),
        reason: 'a long CD TTL is capped to a 60-second probe window',
      );
      api.clearMaintenance();
    },
  );

  test('a successful write clears maintenance; a read does not', () async {
    var refuse = true;
    final adapter = Adapter(
      (o) async => refuse ? refused(30) : response(200, {'ok': true}),
    );
    final api = apiFor(adapter, MemoryStore())
      ..accessToken = 'access'
      ..customer = {'id': 'owner'};
    await expectLater(
      api.request('POST', 'cart/items', body: {}),
      throwsA(isA<ShopError>()),
    );
    expect(api.maintenance, isTrue);
    refuse = false;
    await api.request('GET', 'cart');
    expect(api.maintenance, isTrue, reason: 'a read says nothing about writes');
    await api.request('POST', 'cart/items', body: {});
    expect(api.maintenance, isFalse);
  });

  test('a maintenance-refused replay keeps the unresolved write; a fresh refused write is cleared', () async {
    var mode = 'lost';
    final adapter = Adapter((o) async {
      if (mode == 'lost') {
        throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
        );
      }
      return refused(30);
    });
    final api = apiFor(adapter, MemoryStore())
      ..accessToken = 'access'
      ..customer = {'id': 'owner'};
    final writes = Writes(api);
    await expectLater(
      writes.run('POST', 'orders', {'requestId': 'r1'}, replayable: true),
      throwsA(isA<ShopError>().having((e) => e.uncertain, 'uncertain', isTrue)),
    );
    expect(writes.pending, isNotNull, reason: 'lost response: outcome unknown');
    mode = 'maintenance';
    await expectLater(writes.retry(), throwsA(isA<ShopError>()));
    expect(
      writes.pending,
      isNotNull,
      reason: 'the original may already be committed',
    );
    expect(await api.store.read('pending_owner'), isNotNull);

    await writes.confirmAfterRead();
    await expectLater(
      writes.run('POST', 'orders', {'requestId': 'r2'}, replayable: true),
      throwsA(isA<ShopError>()),
    );
    expect(
      writes.pending,
      isNull,
      reason:
          'a fresh write refused before processing is definitely not applied',
    );
    api.clearMaintenance();
  });

  test('disposing during maintenance cancels the timer', () async {
    final api = apiFor(Adapter((_) async => refused(5)), MemoryStore())
      ..accessToken = 'access'
      ..customer = {'id': 'owner'};
    await expectLater(
      api.request('POST', 'cart/items', body: {}),
      throwsA(isA<ShopError>()),
    );
    expect(api.maintenance, isTrue);
    api.dispose();
    await Future<void>.delayed(const Duration(seconds: 6));
  });
}
