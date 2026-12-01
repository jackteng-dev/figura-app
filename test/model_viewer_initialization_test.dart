import 'dart:async';

import 'package:figura/core/models.dart';
import 'package:figura/features/catalog_model.dart';
import 'package:figura/features/model_viewer_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

typedef ViewerSignals = ({
  VoidCallback error,
  VoidCallback load,
  VoidCallback progress,
});

class FakeViewer {
  final signals = <ViewerSignals>[];

  Widget build(
    BuildContext context, {
    required String src,
    required String title,
    required bool arEnabled,
    required VoidCallback onError,
    required VoidCallback onLoad,
    required VoidCallback onProgress,
  }) {
    signals.add((error: onError, load: onLoad, progress: onProgress));
    return const Text('fake viewer');
  }
}

Future<void> showViewer(
  WidgetTester tester,
  FakeViewer viewer, {
  Future<void> Function()? initialize,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ProductModelScreen(
        model: PublicModel.fromJson({
          'id': 'm1',
          'notices': ['保留模型提示'],
          'licenseName': 'CC BY 4.0',
        })!,
        src: 'https://example.com/model.glb',
        title: '模型',
        viewerBuilder: viewer.build,
        // Skip platform initialization when testing WebView signals on the VM.
        initializeViewer: initialize ?? () async {},
      ),
    ),
  );
  await tester.pump();
}

void expectFailure() {
  expect(find.text('此裝置無法顯示 3D 模型'), findsOneWidget);
  expect(find.text('重試'), findsOneWidget);
  expect(find.text('保留模型提示'), findsOneWidget);
  expect(find.text('授權：CC BY 4.0'), findsOneWidget);
  expect(find.text('返回商品'), findsOneWidget);
  expect(find.text('fake viewer'), findsNothing);
}

void main() {
  test('bundled script resolves against document base URI, including subpaths', () {
    for (final base in [
      'https://example.com/',
      'https://example.com/figura/',
      'https://example.com/figura/index.html',
    ]) {
      final prefix = base == 'https://example.com/'
          ? 'https://example.com/'
          : 'https://example.com/figura/';
      expect(
        modelViewerScriptUrl(base),
        '${prefix}assets/packages/model_viewer_plus/assets/model-viewer.min.js',
      );
    }
  });

  testWidgets(
    'bootstrap is lazy and shared; definition gates viewer creation',
    (tester) async {
      final script = Completer<void>();
      final definition = Completer<void>();
      var loads = 0;
      var definitions = 0;
      var webGLChecks = 0;
      final bootstrap = ModelViewerBootstrap(
        hasWebGL2: () {
          webGLChecks++;
          return true;
        },
        loadScript: () {
          loads++;
          return script.future;
        },
        waitForDefinition: () {
          definitions++;
          return definition.future;
        },
      );
      expect(loads, 0);
      expect(webGLChecks, 0);
      final first = bootstrap.ensureReady();
      expect(identical(first, bootstrap.ensureReady()), isTrue);
      final viewer = FakeViewer();
      await showViewer(tester, viewer, initialize: bootstrap.ensureReady);
      expect(viewer.signals, isEmpty);
      expect(loads, 1);
      expect(webGLChecks, 1);
      expect(definitions, 0);
      script.complete();
      await tester.pump();
      expect(definitions, 1);
      expect(viewer.signals, isEmpty);
      definition.complete();
      await tester.pump();
      await first;
      expect(viewer.signals, hasLength(1));
      expect(find.text('fake viewer'), findsOneWidget);
      expect(identical(first, bootstrap.ensureReady()), isTrue);
      expect(loads, 1);
      viewer.signals.single.load();
    },
  );

  for (final failure in ['script', 'definition', 'WebGL2', 'WebGL exception']) {
    testWidgets('$failure initialization failure reaches the failure UI', (
      tester,
    ) async {
      var loads = 0;
      final bootstrap = ModelViewerBootstrap(
        hasWebGL2: () {
          if (failure == 'WebGL exception') throw StateError('context failed');
          return failure != 'WebGL2';
        },
        loadScript: () async {
          loads++;
          if (failure == 'script') throw StateError('script error');
        },
        waitForDefinition: () async {
          if (failure == 'definition') throw StateError('definition error');
        },
      );
      final viewer = FakeViewer();
      await showViewer(tester, viewer, initialize: bootstrap.ensureReady);
      await tester.pump();
      expectFailure();
      expect(viewer.signals, isEmpty);
      expect(loads, failure.startsWith('WebGL') ? 0 : 1);
      expect(tester.takeException(), isNull);
    });
  }

  for (final stalledStage in ['script', 'definition']) {
    testWidgets('$stalledStage times out at 10 seconds and retry can succeed', (
      tester,
    ) async {
      final stalled = Completer<void>();
      var shouldStall = true;
      var loads = 0;
      final bootstrap = ModelViewerBootstrap(
        hasWebGL2: () => true,
        loadScript: () async {
          loads++;
          if (stalledStage == 'script' && shouldStall) await stalled.future;
        },
        waitForDefinition: () async {
          if (stalledStage == 'definition' && shouldStall) await stalled.future;
        },
      );
      final viewer = FakeViewer();
      await showViewer(tester, viewer, initialize: bootstrap.ensureReady);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('此裝置無法顯示 3D 模型'), findsNothing);
      expect(viewer.signals, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expectFailure();
      shouldStall = false;
      await tester.tap(find.text('重試'));
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(viewer.signals, hasLength(1));
      expect(find.text('fake viewer'), findsOneWidget);
      stalled.complete(); // Late completion of the first attempt is ignored.
      await tester.pump();
      expect(viewer.signals, hasLength(1));
      viewer.signals.single.load();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('failed script is not cached and explicit retry reloads it', (
    tester,
  ) async {
    var loads = 0;
    final bootstrap = ModelViewerBootstrap(
      hasWebGL2: () => true,
      loadScript: () async {
        if (++loads == 1) throw StateError('script blocked');
      },
      waitForDefinition: () async {},
    );
    final viewer = FakeViewer();
    await showViewer(tester, viewer, initialize: bootstrap.ensureReady);
    await tester.pump();
    expectFailure();
    await tester.tap(find.text('重試'));
    await tester.pumpAndSettle();
    expect(loads, 2);
    expect(viewer.signals, hasLength(1));
    viewer.signals.single.load();
  });

  testWidgets(
    'silent WebView times out at 20 seconds; retry isolates callbacks',
    (tester) async {
      final viewer = FakeViewer();
      await showViewer(tester, viewer);
      final old = viewer.signals.single;
      await tester.pump(const Duration(seconds: 19));
      expect(find.text('fake viewer'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expectFailure();
      await tester.tap(find.text('重試'));
      await tester.pumpAndSettle();
      expect(viewer.signals, hasLength(2));
      old.error();
      old.load();
      old.progress();
      await tester.pump(const Duration(seconds: 20));
      await tester.pump();
      expectFailure(); // Old load cannot cancel the new attempt's watchdog.
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('progress refreshes deadline; stalled progress still times out', (
    tester,
  ) async {
    final viewer = FakeViewer();
    await showViewer(tester, viewer);
    await tester.pump(const Duration(seconds: 19));
    viewer.signals.single.progress();
    await tester.pump(const Duration(seconds: 19));
    expect(find.text('fake viewer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expectFailure();
  });

  testWidgets('load cancels timeout; later model errors are still handled', (
    tester,
  ) async {
    final viewer = FakeViewer();
    await showViewer(tester, viewer);
    viewer.signals.single.load();
    viewer.signals.single.progress();
    await tester.pump(const Duration(seconds: 40));
    expect(find.text('fake viewer'), findsOneWidget);
    viewer.signals.single.error();
    await tester.pumpAndSettle();
    expectFailure();
  });

  testWidgets('leaving during initialization ignores completion and failure', (
    tester,
  ) async {
    for (final fail in [false, true]) {
      final pending = Completer<void>();
      final viewer = FakeViewer();
      await showViewer(tester, viewer, initialize: () => pending.future);
      await tester.pumpWidget(const SizedBox.shrink());
      if (fail) {
        pending.completeError(StateError('late script failure'));
      } else {
        pending.complete();
      }
      await tester.pump(const Duration(seconds: 30));
      expect(viewer.signals, isEmpty);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'leaving a silent viewer cancels timer and ignores late signals',
    (tester) async {
      final viewer = FakeViewer();
      await showViewer(tester, viewer);
      await tester.pumpWidget(const SizedBox.shrink());
      final signals = viewer.signals.single;
      signals.progress();
      signals.load();
      signals.error();
      await tester.pump(const Duration(seconds: 30));
      expect(tester.takeException(), isNull);
    },
  );
}
