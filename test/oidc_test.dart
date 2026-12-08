import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:figura/core/oidc.dart';
import 'package:figura/core/pkce.dart';
import 'package:figura/core/storage.dart';

import 'api_test.dart' show Adapter, apiFor, response, tokens;
import 'support_test.dart' show mount, tap;

Uri callback({
  String provider = 'google',
  String state = 'own-state',
  String? error,
}) => Uri.https('figura.jackteng.dev', '/app/oidc/$provider/callback', {
  'state': state,
  if (error != null) 'error': error else 'code': 'test-code',
});

void main() {
  testWidgets(
    'OIDC challenge uses the existing MFA form and token acceptance path',
    (tester) async {
      final adapter = Adapter((r) async {
        if (r.path.endsWith('auth/login/mfa')) {
          return response(200, tokens('example-access', 'example-refresh'));
        }
        return response(200, {
          'items': [],
          'page': 1,
          'total': 0,
          'pageSize': 20,
        });
      });
      final session = await mount(tester, adapter, '/login', signedIn: false);
      session.router.go('/login', extra: 'mfa-example');
      await tester.pumpAndSettle();
      expect(find.text('雙因素驗證'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '123456');
      await tap(tester, '驗證並登入');
      final request = adapter.requests.singleWhere(
        (r) => r.path.endsWith('auth/login/mfa'),
      );
      expect(request.data, {'challenge': 'mfa-example', 'code': '123456'});
      expect(session.api.signedIn, true);
      expect(await session.api.store.read('refresh_token'), 'example-refresh');
    },
  );
  test(
    'cold pending LINK is never resumed and expired flows are removed',
    () async {
      final store = MemoryStore();
      final adapter = Adapter(
        (_) async => response(200, {
          'state': 'own-state',
          'authorizationUrl': 'https://accounts.example/authorize',
        }),
      );
      final api = apiFor(adapter, store)
        ..accessToken = 'test-access'
        ..customer = {'id': 'owner'};
      final original = OidcFlow(
        api,
        available: true,
        launch: (_) async => true,
      );
      await original.start('google', link: true, password: 'example-password');
      original.dispose();
      final another = apiFor(adapter, store)
        ..accessToken = 'another-access'
        ..customer = {'id': 'another'};
      final wrongOwner = OidcFlow(another, available: true);
      await wrongOwner.restorePending();
      expect(wrongOwner.busy, false);
      expect(await store.read('oidc_pending'), null);
      wrongOwner.dispose();
      // Even for the same customer a LINK cannot survive a restart (the session it is bound to was refreshed).
      final again = OidcFlow(api, available: true, launch: (_) async => true);
      await again.start('google', link: true, password: 'example-password');
      again.dispose();
      final sameOwner = OidcFlow(api, available: true);
      await sameOwner.restorePending();
      expect(sameOwner.busy, false);
      expect(sameOwner.notice, contains('失敗'));
      expect(await store.read('oidc_pending'), null);
      sameOwner.dispose();
      final short = OidcFlow(
        apiFor(adapter, store),
        available: true,
        launch: (_) async => true,
        timeout: const Duration(milliseconds: 20),
      );
      await short.start('google');
      short.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final expired = OidcFlow(apiFor(adapter, store), available: true);
      await expired.restorePending();
      expect(expired.busy, false);
      expect(await store.read('oidc_pending'), null);
      expired.dispose();
    },
  );
  test('initial App Link resumes an unexpired own secure flow after process restart', () async {
    final store = MemoryStore();
    final adapter = Adapter(
      (r) async => response(
        200,
        r.path.endsWith('/start')
            ? {
                'state': 'own-state',
                'authorizationUrl': 'https://accounts.example/authorize',
              }
            : {
                'status': 'LOGGED_IN',
                'session': tokens('access-example', 'refresh-example'),
              },
      ),
    );
    final first = OidcFlow(
      apiFor(adapter, store),
      available: true,
      launch: (_) async => true,
    );
    await first.start('google');
    first.dispose();
    final api = apiFor(adapter, store);
    final restarted = OidcFlow(api, available: true);
    addTearDown(restarted.dispose);
    await restarted.listenLinks(
      stream: const Stream<Uri>.empty(),
      initialLink: () async => callback(),
    );
    expect(api.signedIn, true);
    expect(await store.read('oidc_pending'), null);
    expect(
      adapter.requests.where((r) => r.path.endsWith('/callback')).length,
      1,
    );
  });
  test('PKCE uses secure unpadded base64url and RFC 7636 S256 vector', () {
    final values = List.generate(30, (_) => createPkceVerifier());
    expect(values.toSet().length, 30);
    for (final verifier in values) {
      expect(verifier, matches(RegExp(r'^[A-Za-z0-9_-]{43,128}$')));
      expect(pkceChallenge(verifier), matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    }
    expect(
      pkceChallenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });
  test('callback only accepts exact HTTPS configured host provider path and own state', () {
    expect(oidcCallbackProvider(callback()), 'google');
    expect(oidcCallbackProvider(callback(provider: 'line')), 'line');
    for (final url in [
      'https://evil.test/app/oidc/google/callback',
      'http://figura.jackteng.dev/app/oidc/google/callback',
      'https://figura.jackteng.dev/app/oidc/google/callback/extra',
      'https://figura.jackteng.dev/app/oidc/apple/callback',
      'https://figura.jackteng.dev/shop/oidc/google/callback',
      'https://user@figura.jackteng.dev/app/oidc/google/callback',
      'https://figura.jackteng.dev:444/app/oidc/google/callback',
      'https://figura.jackteng.dev/app/oidc/google/callback#fragment',
    ]) {
      expect(oidcCallbackProvider(Uri.parse(url)), null);
    }
    expect(matchesOidcState(callback(), 'own-state'), true);
    expect(matchesOidcState(callback(state: 'other'), 'own-state'), false);
    expect(
      matchesOidcState(Uri.parse('${callback()}&state=own-state'), 'own-state'),
      false,
    );
    expect(
      oidcCallbackProvider(
        Uri.https('custom.test', '/app/oidc/google/callback'),
        host: 'custom.test',
      ),
      'google',
    );
  });
  test('LOGIN consumes state once and accepts session using secure refresh storage', () async {
    final store = MemoryStore();
    final adapter = Adapter((r) async {
      if (r.path.endsWith('/start')) {
        return response(200, {
          'state': 'own-state',
          'authorizationUrl': 'https://accounts.example/authorize',
        });
      }
      return response(200, {
        'status': 'LOGGED_IN',
        'session': tokens('access-example', 'refresh-example'),
      });
    });
    final api = apiFor(adapter, store);
    final launched = <Uri>[];
    final flow = OidcFlow(
      api,
      available: true,
      launch: (uri) async {
        launched.add(uri);
        return true;
      },
    );
    addTearDown(flow.dispose);
    await flow.start('google');
    expect(launched.single.host, 'accounts.example');
    await flow.handleLink(callback(state: 'attacker'));
    await flow.handleLink(callback(provider: 'line'));
    expect(adapter.requests.length, 1);
    await Future.wait([
      flow.handleLink(callback()),
      flow.handleLink(callback()),
    ]);
    final start = adapter.requests.first.data as Map;
    final body = adapter.requests.last.data as Map;
    expect(start['intent'], 'LOGIN');
    expect(start['rememberMe'], false);
    expect(start.containsKey('codeVerifier'), false);
    expect(
      pkceChallenge(body['codeVerifier'] as String),
      start['codeChallenge'],
    );
    expect(body['state'], 'own-state');
    expect(body['code'], 'test-code');
    expect(adapter.requests.length, 2);
    expect(api.signedIn, true);
    expect(await store.read('refresh_token'), 'refresh-example');
    expect(store.values.keys.toSet(), {'device_id', 'refresh_token'});
  });
  test(
    'UNLINKED never registers or creates a session; MFA hands off a challenge',
    () async {
      for (final status in ['UNLINKED', 'MFA_REQUIRED', 'ERROR']) {
        final adapter = Adapter(
          (r) async => response(
            200,
            r.path.endsWith('/start')
                ? {
                    'state': 'own-state',
                    'authorizationUrl': 'https://accounts.example/authorize',
                  }
                : {'status': status, 'challenge': 'mfa-example'},
          ),
        );
        final api = apiFor(adapter, MemoryStore());
        final flow = OidcFlow(api, available: true, launch: (_) async => true);
        final events = <OidcEvent>[];
        final subscription = flow.events.stream.listen(events.add);
        await flow.start('line');
        await flow.handleLink(callback(provider: 'line'));
        await Future<void>.delayed(Duration.zero);
        expect(api.signedIn, false);
        if (status == 'UNLINKED') expect(flow.notice, contains('尚未綁定'));
        if (status == 'MFA_REQUIRED') {
          expect(events.single.challenge, 'mfa-example');
        }
        if (status == 'ERROR') expect(flow.notice, contains('失敗'));
        expect(
          adapter.requests.any((r) => r.path.endsWith('/register')),
          false,
        );
        expect(flow.busy, false);
        await subscription.cancel();
        flow.dispose();
      }
    },
  );
  test('LINK reauth precedes start, credentials never enter storage', () async {
    final store = MemoryStore();
    final adapter = Adapter(
      (r) async => response(
        200,
        r.path.endsWith('/callback')
            ? {'status': 'LINKED'}
            : {
                'state': 'own-state',
                'authorizationUrl': 'https://accounts.example/authorize',
              },
      ),
    );
    final api = apiFor(adapter, store)
      ..accessToken = 'test-access'
      ..customer = {'id': 'owner'};
    final flow = OidcFlow(api, available: true, launch: (_) async => true);
    addTearDown(flow.dispose);
    await flow.start('google', link: true, password: 'password-example');
    expect(adapter.requests.map((r) => r.path), [
      'mobile/customer/auth/reauth',
      'mobile/customer/auth/oidc/google/start',
    ]);
    expect((adapter.requests.last.data as Map)['intent'], 'LINK');
    expect(store.values.keys.toSet(), {'device_id', 'oidc_pending'});
    expect(
      store.values.values.any((value) => value.contains('password-example')),
      false,
    );
    await flow.handleLink(callback());
    expect(flow.revision, 1);
  });
  test('cancel, timeout and provider cancellation permit retry', () async {
    final adapter = Adapter(
      (r) async => response(200, {
        'state': 'own-state',
        'authorizationUrl': 'https://accounts.example/authorize',
      }),
    );
    final flow = OidcFlow(
      apiFor(adapter, MemoryStore()),
      available: true,
      launch: (_) async => true,
      timeout: const Duration(milliseconds: 30),
    );
    addTearDown(flow.dispose);
    await flow.start('google');
    flow.cancel();
    expect(flow.busy, false);
    await flow.handleLink(callback());
    expect(adapter.requests.length, 1);
    await flow.start('google');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(flow.busy, false);
    expect(flow.notice, contains('逾時'));
    await flow.start('google');
    await flow.handleLink(callback(error: 'access_denied'));
    expect(flow.busy, false);
    expect(flow.notice, contains('取消'));
  });
  test(
    'canceled stale start cannot overwrite a retried authorization',
    () async {
      final delayed = Completer<void>();
      var starts = 0;
      final adapter = Adapter((r) async {
        final first = starts++ == 0;
        if (first) await delayed.future;
        return response(200, {
          'state': first ? 'stale' : 'fresh',
          'authorizationUrl': 'https://accounts.example/authorize',
        });
      });
      final launched = <Uri>[];
      final flow = OidcFlow(
        apiFor(adapter, MemoryStore()),
        available: true,
        launch: (u) async {
          launched.add(u);
          return true;
        },
      );
      addTearDown(flow.dispose);
      final old = flow.start('google');
      while (adapter.requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      flow.cancel();
      await flow.start('google');
      delayed.complete();
      await old;
      expect(launched.length, 1);
    },
  );
  test(
    'Web and empty provider configuration expose no providers and never start',
    () async {
      final adapter = Adapter((_) async => response(200, []));
      final flow = OidcFlow(apiFor(adapter, MemoryStore()), available: false);
      expect(await flow.providers(), isEmpty);
      await flow.start('google');
      expect(adapter.requests, isEmpty);
      flow.dispose();
      final configured = OidcFlow(
        apiFor(adapter, MemoryStore()),
        available: true,
      );
      expect(await configured.providers(), isEmpty);
      configured.dispose();
    },
  );
}
