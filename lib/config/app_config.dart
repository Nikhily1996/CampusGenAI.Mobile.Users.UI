import 'package:flutter/foundation.dart';

/// Build/runtime environment for selecting the GateKeeper API endpoint.
enum AppEnvironment { local, prod }

/// Centralized environment configuration for CampusGenAI Mobile.
///
/// Resolution order for [apiBaseUrl]:
/// 1. Explicit `--dart-define=API_BASE_URL=<url>` override.
/// 2. `--dart-define=APP_ENV=prod|local`.
/// 3. Build mode default: [AppEnvironment.prod] in release builds,
///    [AppEnvironment.local] in debug/profile builds.
///
/// Examples:
/// ```powershell
/// # Local dev (defaults to http://localhost:5293)
/// flutter run
///
/// # Local dev on Android emulator without `adb reverse`
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5293
///
/// # Production release build
/// flutter build apk --release --dart-define=API_BASE_URL=https://api.your-domain.com
/// ```
abstract final class AppConfig {
  /// Matches `CampusGenAI.GateKeeper/Properties/launchSettings.json`.
  static const String defaultLocalBaseUrl = 'http://localhost:5293';

  /// Replace with the deployed production GateKeeper API domain, or pass
  /// `--dart-define=API_BASE_URL=https://...` in CI/release builds.
  static const String defaultProdBaseUrl = 'https://api.campusgenai.com';

  static const String _envDefine = String.fromEnvironment('APP_ENV');
  static const String _baseUrlDefine = String.fromEnvironment('API_BASE_URL');

  static AppEnvironment get environment {
    final normalized = _envDefine.trim().toLowerCase();
    if (normalized == 'prod' || normalized == 'production') {
      return AppEnvironment.prod;
    }
    if (normalized == 'local' || normalized == 'dev' || normalized == 'development') {
      return AppEnvironment.local;
    }
    return kReleaseMode ? AppEnvironment.prod : AppEnvironment.local;
  }

  static bool get isProduction => environment == AppEnvironment.prod;
  static bool get isLocal => environment == AppEnvironment.local;

  static String get apiBaseUrl {
    final override = _baseUrlDefine.trim();
    if (override.isNotEmpty) {
      return _stripTrailingSlash(override);
    }
    return isProduction ? defaultProdBaseUrl : defaultLocalBaseUrl;
  }

  static String _stripTrailingSlash(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}
