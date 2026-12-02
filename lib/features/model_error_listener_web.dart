import 'dart:async';
import 'dart:js_interop';

import 'model_viewer_bootstrap.dart';

@JS('document')
external _Document get _document;

@JS('customElements')
external _CustomElements get _customElements;

extension type _CustomElements(JSObject _) implements JSObject {
  external JSPromise<JSAny?> whenDefined(String name);
}

extension type _Document(JSObject _) implements JSObject {
  external String get baseURI;
  external _Element get head;
  external JSObject createElement(String tag);
  external void addEventListener(
    String type,
    JSFunction listener,
    bool capture,
  );
  external void removeEventListener(
    String type,
    JSFunction listener,
    bool capture,
  );
}

extension type _Event(JSObject _) implements JSObject {
  external _Element? get target;
}

extension type _Element(JSObject _) implements JSObject {
  external String? get id;
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
  external void appendChild(JSObject element);
  external void remove();
}

extension type _Script(JSObject _) implements _Element {
  external set type(String value);
  external set src(String value);
}

extension type _Canvas(JSObject _) implements JSObject {
  external _WebGLContext? getContext(String type);
}

extension type _WebGLContext(JSObject _) implements JSObject {
  external _LoseContext? getExtension(String name);
}

extension type _LoseContext(JSObject _) implements JSObject {
  external void loseContext();
}

bool _hasWebGL2() {
  final context = _Canvas(_document.createElement('canvas'))
      .getContext('webgl2');
  if (context == null) return false;
  context.getExtension('WEBGL_lose_context')?.loseContext();
  return true;
}

void Function()? _discardScript;

Future<void> _loadScript() {
  final result = Completer<void>();
  final script = _Script(_document.createElement('script'))
    ..type = 'module'
    ..src = modelViewerScriptUrl(_document.baseURI);
  final loaded = (() => result.complete()).toJS;
  final failed = (() => result.completeError(
    StateError('Viewer script failed'),
  )).toJS;
  void removeListeners() {
    script.removeEventListener('load', loaded);
    script.removeEventListener('error', failed);
  }

  _discardScript = () {
    removeListeners();
    script.remove();
  };
  script.addEventListener('load', loaded);
  script.addEventListener('error', failed);
  _document.head.appendChild(script);
  return result.future.whenComplete(removeListeners);
}

// The shared Future wraps script loading and the custom-elements JS Promise;
// merely importing this library never creates a script or a WebGL context.
final _bootstrap = ModelViewerBootstrap(
  loadScript: _loadScript,
  waitForDefinition: () async {
    await _customElements.whenDefined('model-viewer').toDart;
  },
  hasWebGL2: _hasWebGL2,
);

Future<void> prepareModelViewer() async {
  try {
    await _bootstrap.ensureReady();
    _discardScript = null;
  } catch (_) {
    _discardScript?.call();
    _discardScript = null;
    rethrow;
  }
}

// model-viewer's error does not bubble. Capture it only for this viewer and
// remove the listener on disposal, including when a load fails after leaving.
void Function() listenForModelEvents(
  String id, {
  required void Function() onError,
  required void Function() onLoad,
  required void Function() onProgress,
}) {
  final listeners = <String, JSFunction>{};
  for (final entry in {
    'error': onError,
    'load': onLoad,
    'progress': onProgress,
  }.entries) {
    final listener = ((_Event event) {
      if (event.target?.id == id) entry.value();
    }).toJS;
    listeners[entry.key] = listener;
    _document.addEventListener(entry.key, listener, true);
  }
  return () {
    for (final entry in listeners.entries) {
      _document.removeEventListener(entry.key, entry.value, true);
    }
  };
}
