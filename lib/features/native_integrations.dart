import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/oidc.dart';
import '../core/providers.dart';
import '../core/push.dart';

// Mounted below the router and Scaffold so external callbacks share one listener.
class NativeIntegrations extends ConsumerStatefulWidget {
  final Widget child;
  const NativeIntegrations({super.key, required this.child});
  @override
  ConsumerState<NativeIntegrations> createState() => _NativeIntegrationsState();
}

class _NativeIntegrationsState extends ConsumerState<NativeIntegrations> {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _deferredRoute;
  @override
  void initState() {
    super.initState();
    final flow = ref.read(oidcProvider), push = ref.read(pushProvider);
    _subscriptions.add(flow.events.stream.listen(_oidc));
    _subscriptions.add(
      push.routes.stream.listen((route) {
        if (mounted) {
          if (ref.read(apiProvider).signedIn) {
            context.go(route);
          } else {
            _deferredRoute = route;
            context.go('/login');
          }
        }
      }),
    );
    _subscriptions.add(push.messages.stream.listen(_message));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(flow.listenLinks());
        unawaited(push.check());
      }
    });
  }

  Future<void> _oidc(OidcEvent event) async {
    if (!mounted) return;
    if (event.status == 'MFA_REQUIRED') {
      context.go('/login', extra: event.challenge);
    } else if (event.status == 'LOGIN') {
      await ref.read(writesProvider).restore();
      if (mounted) context.go(_deferredRoute ?? '/account');
      _deferredRoute = null;
    }
  }

  void _message(PushMessage message) {
    if (!mounted) return;
    final text = [
      message.title,
      message.body,
    ].whereType<String>().where((s) => s.isNotEmpty).join('\n');
    if (text.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(apiProvider, (previous, next) {
      if (next.signedIn) {
        unawaited(ref.read(pushProvider).check());
        if (_deferredRoute != null) {
          final route = _deferredRoute!;
          _deferredRoute = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go(route);
          });
        }
      }
    });
    return widget.child;
  }
}
