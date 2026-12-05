import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/auth/models/auth_user.dart';

class AuthApiException implements Exception {
  const AuthApiException(
    this.message, {
    this.fieldErrors = const {},
  });

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({http.Client? client, this.baseUrl})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final String? baseUrl;

  static const Duration _timeout = Duration(seconds: 12);
  static const String _defaultError =
      'Terjadi kesalahan saat memproses autentikasi. Silakan coba lagi.';

  String get _normalizedBase {
    final raw = baseUrl ?? ApiConfig.baseUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  Uri _uri(String path) => Uri.parse('$_normalizedBase$path');

  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    return _postAuth(
      path: '/api/v1/auth/login/',
      body: {'username': username.trim(), 'password': password},
    );
  }

  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    return _postAuth(
      path: '/api/v1/auth/register/',
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirm': passwordConfirm,
      },
    );
  }

  Future<void> logout(String token) async {
    try {
      await _client
          .post(
            _uri('/api/v1/auth/logout/'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Token $token',
            },
          )
          .timeout(_timeout);
    } catch (_) {
      // Tetap bersihkan sesi lokal meskipun server tidak terjangkau.
    }
  }

  Future<AuthSession> _postAuth({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await _client
          .post(
            _uri(path),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      final dynamic decoded =
          response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AuthApiException(_defaultError);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _parseError(decoded);
      }

      final session = AuthSession.fromJson(decoded);
      if (session.token.isEmpty) {
        throw const AuthApiException(_defaultError);
      }
      return session;
    } on AuthApiException {
      rethrow;
    } on TimeoutException {
      throw const AuthApiException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on FormatException {
      throw const AuthApiException(_defaultError);
    } catch (_) {
      throw const AuthApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    }
  }

  AuthApiException _parseError(Map<String, dynamic> data) {
    final fieldErrors = <String, String>{};
    String? primaryMessage;

    String? extractMessage(dynamic value) {
      if (value is List && value.isNotEmpty) {
        return value.first?.toString().trim();
      }
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      return null;
    }

    for (final entry in data.entries) {
      final msg = extractMessage(entry.value);
      if (msg == null || msg.isEmpty) continue;
      if (entry.key == 'detail' || entry.key == 'non_field_errors') {
        primaryMessage ??= msg;
      } else {
        fieldErrors[entry.key] = msg;
        primaryMessage ??= msg;
      }
    }

    return AuthApiException(
      primaryMessage ?? _defaultError,
      fieldErrors: fieldErrors,
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
