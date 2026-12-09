import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/profile/models/user_profile.dart';

class ProfileApiException implements Exception {
  const ProfileApiException(
    this.message, {
    this.fieldErrors = const {},
    this.statusCode,
  });

  final String message;
  final Map<String, String> fieldErrors;
  final int? statusCode;

  @override
  String toString() => message;
}

class ProfileService {
  ProfileService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _baseUri = Uri.parse(
        (baseUrl ?? ApiConfig.baseUrl).replaceFirst(RegExp(r'/$'), ''),
      );

  final http.Client _client;
  final bool _ownsClient;
  final Uri _baseUri;

  static const Duration _timeout = Duration(seconds: 12);
  static const String _defaultError =
      'Terjadi kesalahan saat memuat profil. Silakan coba lagi.';

  Uri _uri(String path) => _baseUri.resolve(path);

  Map<String, String> _headers({String? token, bool jsonBody = false}) => {
    'Accept': 'application/json',
    if (jsonBody) 'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
  };

  Future<UserProfile> fetchMyProfile({required String token}) async {
    return _getProfile(_uri('/api/v1/profile/'), token: token);
  }

  Future<UserProfile> fetchUserProfile(
    String username, {
    String? token,
  }) async {
    final encoded = Uri.encodeComponent(username.trim());
    return _getProfile(_uri('/api/v1/profile/$encoded/'), token: token);
  }

  Future<UserProfile> updateMyProfile({
    required String token,
    required UserProfileDraft draft,
  }) async {
    final uri = _uri('/api/v1/profile/');
    final avatarBytes = draft.avatarBytes;
    late final http.Response response;

    if (avatarBytes == null) {
      response = await _send(() {
        return _client.patch(
          uri,
          headers: _headers(token: token, jsonBody: true),
          body: jsonEncode(draft.toJson()),
        );
      });
    } else {
      final fileName = draft.avatarName?.trim();
      if (avatarBytes.isEmpty || fileName == null || fileName.isEmpty) {
        throw const ProfileApiException('File foto profil tidak valid.');
      }
      final request = http.MultipartRequest('PATCH', uri)
        ..headers.addAll(_headers(token: token))
        ..fields.addAll(draft.toFields())
        ..files.add(
          http.MultipartFile.fromBytes(
            'avatar',
            avatarBytes,
            filename: fileName,
          ),
        );
      response = await _sendStream(request);
    }

    return _parseProfileResponse(response);
  }

  Future<UserProfile> _getProfile(Uri uri, {String? token}) async {
    final response = await _send(
      () => _client.get(uri, headers: _headers(token: token)),
    );
    return _parseProfileResponse(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(_timeout);
    } on TimeoutException {
      throw const ProfileApiException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on SocketException {
      throw const ProfileApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const ProfileApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    }
  }

  Future<http.Response> _sendStream(http.BaseRequest request) async {
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ProfileApiException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on SocketException {
      throw const ProfileApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const ProfileApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    }
  }

  UserProfile _parseProfileResponse(http.Response response) {
    final bodyText = utf8.decode(response.bodyBytes);
    dynamic decoded;
    if (bodyText.isNotEmpty) {
      try {
        decoded = jsonDecode(bodyText);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ProfileApiException('Format respons profil tidak valid.');
        }
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 404) {
        throw const ProfileApiException(
          'Profil pengguna tidak ditemukan.',
          statusCode: 404,
        );
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw ProfileApiException(
          'Sesi berakhir atau tidak memiliki akses. Silakan masuk ulang.',
          statusCode: response.statusCode,
        );
      }
      if (decoded is Map) {
        throw _parseError(
          Map<String, dynamic>.from(decoded),
          statusCode: response.statusCode,
        );
      }
      throw ProfileApiException(
        _defaultError,
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map) {
      throw const ProfileApiException('Format respons profil tidak valid.');
    }

    return UserProfile.fromJson(
      Map<String, dynamic>.from(decoded),
      baseUri: _baseUri,
    );
  }

  ProfileApiException _parseError(
    Map<String, dynamic> data, {
    int? statusCode,
  }) {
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

    return ProfileApiException(
      primaryMessage ?? _defaultError,
      fieldErrors: fieldErrors,
      statusCode: statusCode,
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
