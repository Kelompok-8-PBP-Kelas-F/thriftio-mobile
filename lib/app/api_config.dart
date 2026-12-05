import 'package:flutter/foundation.dart';

/// Konfigurasi base URL untuk koneksi ke backend Django Thrift.io.
///
/// Bisa di-override saat build/run menggunakan:
/// `--dart-define=API_BASE_URL=https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id`
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String get newsEndpoint => '$baseUrl/api/v1/news/';
  static String get loginEndpoint => '$baseUrl/api/v1/auth/login/';
  static String get registerEndpoint => '$baseUrl/api/v1/auth/register/';
  static String get meEndpoint => '$baseUrl/api/v1/auth/me/';
  static String get logoutEndpoint => '$baseUrl/api/v1/auth/logout/';
}
