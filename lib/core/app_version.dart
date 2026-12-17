/// Build number of this App (the `+N` in pubspec.yaml `version`). Sent as `X-App-Version-Code` so the API can ask
/// outdated builds to update (item I). `test/app_version_test.dart` keeps it equal to pubspec.yaml.
const appVersionCode = 4;

/// API answer when this build is below the minimum supported version.
const appUpdateRequiredCode = 'APP_UPDATE_REQUIRED';
