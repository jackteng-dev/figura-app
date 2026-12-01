// Native errors arrive through ModelViewer's JavascriptChannel instead.
void Function() listenForModelError(String id, void Function() onError) =>
    () {};
