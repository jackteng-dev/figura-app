import 'dart:async';

String modelViewerScriptUrl(String baseUri) =>
    Uri.parse(baseUri)
        .resolve('assets/packages/model_viewer_plus/assets/model-viewer.min.js')
        .toString();

// Share one in-flight load/definition operation across viewers. Failed attempts
// are discarded so a user retry can load the script again.
class ModelViewerBootstrap {
  final Future<void> Function() loadScript;
  final Future<void> Function() waitForDefinition;
  final bool Function() hasWebGL2;
  final Duration timeout;
  Future<void>? _ready;

  ModelViewerBootstrap({
    required this.loadScript,
    required this.waitForDefinition,
    required this.hasWebGL2,
    this.timeout = const Duration(seconds: 10),
  });

  Future<void> ensureReady() =>
      _ready ??= _initialize().timeout(timeout).onError<Object>((error, stack) {
        _ready = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _initialize() async {
    if (!hasWebGL2()) throw UnsupportedError('WebGL2 unavailable');
    await loadScript();
    await waitForDefinition();
  }
}
