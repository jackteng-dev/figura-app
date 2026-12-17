/// Fallback build number (the `+N` in pubspec.yaml `version`), used only when the platform cannot report the installed
/// build number (main.dart reads it with package_info_plus, so `--build-number` overrides are respected).
/// `test/app_version_test.dart` keeps it equal to pubspec.yaml.
const appVersionCode = 4;

/// API answer when this build is below the minimum supported version.
const appUpdateRequiredCode = 'APP_UPDATE_REQUIRED';
