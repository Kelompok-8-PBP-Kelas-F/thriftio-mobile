import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';

class EventApiException implements Exception {
  const EventApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EventService {
  EventService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _endpoint = Uri.parse(
        '${(baseUrl ?? ApiConfig.baseUrl).replaceFirst(RegExp(r'/$'), '')}/api/v1/events/',
      );

  final http.Client _client;
  final bool _ownsClient;
  final Uri _endpoint;

  static const _timeout = Duration(seconds: 12);
  static const _defaultError =
      'Event tidak tersedia saat ini. Silakan coba lagi nanti.';

  Future<List<Event>> fetchEvents() async {
    late final http.Response response;
    try {
      response = await _client
          .get(_endpoint, headers: const {'Accept': 'application/json'})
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

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
