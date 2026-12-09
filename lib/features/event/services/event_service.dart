import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';

class EventApiException implements Exception {
  const EventApiException(
    this.message, {
    this.attendeeCount,
    this.isAttending,
    this.isFull,
  });

  final String message;
  final int? attendeeCount;
  final bool? isAttending;
  final bool? isFull;

  @override
  String toString() => message;
}

class EventService {
  EventService({http.Client? client, String? baseUrl, this.authTokenProvider})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _endpoint = Uri.parse(
        '${(baseUrl ?? ApiConfig.baseUrl).replaceFirst(RegExp(r'/$'), '')}/api/v1/events/',
      );

  final http.Client _client;
  final bool _ownsClient;
  final String? Function()? authTokenProvider;
  final Uri _endpoint;

  static const _timeout = Duration(seconds: 12);
  static const _defaultError =
      'Event tidak tersedia saat ini. Silakan coba lagi nanti.';

  Future<List<Event>> fetchEvents() async {
    late final http.Response response;
    final token = authTokenProvider?.call()?.trim();
    try {
      response = await _client
          .get(
            _endpoint,
            headers: {
              'Accept': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Token $token',
            },
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const EventApiException(
        'Koneksi ke server event habis waktu. Silakan coba lagi.',
      );
    } on SocketException {
      throw const EventApiException(
        'Tidak dapat terhubung ke server event. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const EventApiException(
        'Tidak dapat terhubung ke server event. Periksa koneksi Anda.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const EventApiException(_defaultError);
    }

    if (decoded is! Map) {
      throw const EventApiException(_defaultError);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'] ?? decoded['detail'];
      throw EventApiException(
        error is String && error.trim().isNotEmpty
            ? error.trim()
            : 'Gagal memuat event (HTTP ${response.statusCode}).',
      );
    }

    final rawEvents = decoded['events'];
    if (rawEvents is! List) {
      throw const EventApiException(_defaultError);
    }

    try {
      return rawEvents
          .map((rawEvent) {
            if (rawEvent is! Map) {
              throw const FormatException('Invalid event entry.');
            }
            return Event.fromJson(Map<String, dynamic>.from(rawEvent));
          })
          .toList(growable: false);
    } on FormatException {
      throw const EventApiException(
        'Format data event dari server tidak valid.',
      );
    }
  }

  Future<Event> createEvent(EventCreateInput input) async {
    final token = authTokenProvider?.call()?.trim();
    if (token == null || token.isEmpty) {
      throw const EventApiException(
        'Silakan login terlebih dahulu untuk membuat event.',
      );
    }

    final imageBytes = input.coverImageBytes;
    late final http.Response response;
    if (imageBytes == null) {
      response = await _sendRequest(
        () => _client
            .post(
              _endpoint,
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Authorization': 'Token $token',
              },
              body: jsonEncode(input.toJson()),
            )
            .timeout(_timeout),
      );
    } else {
      final fileName = input.coverImageName?.trim();
      if (imageBytes.isEmpty || fileName == null || fileName.isEmpty) {
        throw const EventApiException('File gambar cover tidak valid.');
      }
      final request = http.MultipartRequest('POST', _endpoint)
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        })
        ..fields.addAll(input.toFields())
        ..files.add(
          http.MultipartFile.fromBytes(
            'cover_image',
            imageBytes,
            filename: fileName,
          ),
        );
      response = await _sendRequest(
        () async => http.Response.fromStream(
          await _client.send(request).timeout(_timeout),
        ).timeout(_timeout),
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 201) {
      throw EventApiException(
        _extractErrorMessage(
          decoded,
          response,
          fallback: 'Gagal membuat event (HTTP ${response.statusCode}).',
        ),
      );
    }
    if (decoded is! Map) {
      throw const EventApiException('Format respons event tidak valid.');
    }
    try {
      return Event.fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException {
      throw const EventApiException('Format respons event tidak valid.');
    }
  }

  Future<EventRegistrationResult> registerForEvent(
    String eventId, {
    required bool join,
  }) async {
    final token = authTokenProvider?.call()?.trim();
    if (token == null || token.isEmpty) {
      throw const EventApiException(
        'Silakan login terlebih dahulu untuk mendaftar.',
      );
    }

    final uri = _endpoint.resolve('$eventId/registration/');
    final response = await _sendRequest(
      () => _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Token $token',
            },
            body: jsonEncode({'action': join ? 'join' : 'leave'}),
          )
          .timeout(_timeout),
    );
    final decoded = _decodeResponse(response);
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractErrorMessage(
          decoded,
          response,
          fallback:
              'Gagal memperbarui pendaftaran event (HTTP ${response.statusCode}).',
        ),
        attendeeCount: decoded is Map && decoded['attendee_count'] is num
            ? (decoded['attendee_count'] as num).toInt()
            : null,
        isAttending: decoded is Map && decoded['is_attending'] is bool
            ? decoded['is_attending'] as bool
            : null,
        isFull: decoded is Map && decoded['is_full'] is bool
            ? decoded['is_full'] as bool
            : null,
      );
    }
    if (decoded is! Map ||
        decoded['is_attending'] is! bool ||
        decoded['attendee_count'] is! num ||
        decoded['is_full'] is! bool) {
      throw const EventApiException(
        'Format respons pendaftaran event tidak valid.',
      );
    }
    return EventRegistrationResult(
      isAttending: decoded['is_attending'] as bool,
      attendeeCount: (decoded['attendee_count'] as num).toInt(),
      isFull: decoded['is_full'] as bool,
      message: decoded['message'] is String
          ? decoded['message'] as String
          : 'Status pendaftaran event diperbarui.',
    );
  }

  Future<http.Response> _sendRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request();
    } on TimeoutException {
      throw const EventApiException(
        'Koneksi ke server event habis waktu. Silakan coba lagi.',
      );
    } on SocketException {
      throw const EventApiException(
        'Tidak dapat terhubung ke server event. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const EventApiException(
        'Tidak dapat terhubung ke server event. Periksa koneksi Anda.',
      );
    }
  }

  dynamic _decodeResponse(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  String _extractErrorMessage(
    dynamic decoded,
    http.Response response, {
    required String fallback,
  }) {
    if (response.statusCode == 401) {
      return 'Sesi login tidak valid. Silakan login kembali.';
    }
    if (decoded is Map) {
      final direct = decoded['error'] ?? decoded['detail'];
      if (direct is String && direct.trim().isNotEmpty) return direct.trim();
      final errors = decoded['errors'] ?? decoded;
      if (errors is Map) {
        for (final entry in errors.entries) {
          final value = entry.value;
          if (value is List && value.isNotEmpty) {
            return '${entry.key}: ${value.first}';
          }
          if (value is String && value.trim().isNotEmpty) {
            return '${entry.key}: ${value.trim()}';
          }
        }
      }
    }
    return fallback;
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class EventRegistrationResult {
  const EventRegistrationResult({
    required this.isAttending,
    required this.attendeeCount,
    required this.isFull,
    required this.message,
  });

  final bool isAttending;
  final int attendeeCount;
  final bool isFull;
  final String message;
}
