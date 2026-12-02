// Native errors arrive through ModelViewer's JavascriptChannel instead.
Future<void> prepareModelViewer() async {}

void Function() listenForModelEvents(
  String id, {
  required void Function() onError,
  required void Function() onLoad,
  required void Function() onProgress,
}) => () {};
