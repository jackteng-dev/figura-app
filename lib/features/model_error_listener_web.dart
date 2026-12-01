import 'dart:js_interop';

@JS('document')
external _Document get _document;

extension type _Document(JSObject _) implements JSObject {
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
}

// model-viewer's error does not bubble. Capture it only for this viewer and
// remove the listener on disposal, including when a load fails after leaving.
void Function() listenForModelError(String id, void Function() onError) {
  final listener = ((_Event event) {
    if (event.target?.id == id) onError();
  }).toJS;
  _document.addEventListener('error', listener, true);
  return () => _document.removeEventListener('error', listener, true);
}
