import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';

void main() {
  const eventJson = {
    'id': '4c4a0d4c-82c1-4f4f-9ab1-74e64d831e1d',
    'name': 'Bazar Preloved Depok',
    'category': 'Thrift/Bazaar',
    'organizer_name': 'Depok Thrift',
    'description': 'Bazar pakaian preloved.',
    'rules': 'Datang tepat waktu.',
    'preparation_notes': 'Bawa totebag.',
    'date': '2026-10-03',
    'time': '09:00:00',
    'end_time': '17:00:00',
    'location': 'Margo City Courtyard',
    'registration_fee': 0.0,
    'max_attendees': 50,
    'attendee_count': 38,
    'latitude': -6.372,
    'longitude': 106.834,
  };

  test(
    'fetchEvents calls the public endpoint and parses event locations',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/events/');
        expect(request.headers['Accept'], 'application/json');
        return http.Response(
          jsonEncode({
            'count': 1,
            'events': [eventJson],
          }),
          200,
        );
      });
      final service = EventService(
        client: client,
        baseUrl: 'https://example.test/',
      );

      final events = await service.fetchEvents();

      expect(events, hasLength(1));
      expect(events.single.name, 'Bazar Preloved Depok');
      expect(events.single.latitude, -6.372);
      expect(events.single.longitude, 106.834);
      expect(events.single.attendeeCount, 38);
      expect(events.single.organizerName, 'Depok Thrift');
      expect(events.single.description, 'Bazar pakaian preloved.');
      expect(events.single.rules, 'Datang tepat waktu.');
      expect(events.single.preparationNotes, 'Bawa totebag.');
      expect(events.single.hasCoordinates, isTrue);
      service.dispose();
    },
  );

  test('events without coordinates remain in the response list', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'count': 1,
          'events': [
            {...eventJson, 'latitude': null, 'longitude': null},
          ],
        }),
        200,
      ),
    );
    final service = EventService(client: client);

    final events = await service.fetchEvents();

    expect(events.single.hasCoordinates, isFalse);
    service.dispose();
  });

  test('fetchEvents surfaces server errors', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'error': 'Event service unavailable'}),
        503,
      ),
    );
    final service = EventService(client: client);

    await expectLater(
      service.fetchEvents(),
      throwsA(
        isA<EventApiException>().having(
          (error) => error.message,
          'message',
          'Event service unavailable',
        ),
      ),
    );
    service.dispose();
  });
}
