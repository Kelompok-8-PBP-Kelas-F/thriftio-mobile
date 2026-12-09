import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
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

  test('fetchEvents sends authentication for per-user registration state', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Token session-token');
      return http.Response(
        jsonEncode({
          'count': 1,
          'events': [{...eventJson, 'is_attending': true}],
        }),
        200,
      );
    });
    final service = EventService(
      client: client,
      authTokenProvider: () => 'session-token',
    );

    final events = await service.fetchEvents();

    expect(events.single.isAttending, isTrue);
    service.dispose();
  });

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

  test(
    'createEvent sends authenticated event data and parses the response',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/events/');
        expect(request.headers['Authorization'], 'Token session-token');
        expect(request.headers['Content-Type'], contains('application/json'));
        final body = jsonDecode(request.body);
        expect(body['name'], 'Bazar Preloved Depok');
        expect(body['description'], 'Bazar pakaian preloved.');
        expect(body['rules'], 'Datang tepat waktu.');
        expect(body['date'], '2026-10-03');
        expect(body['max_attendees'], 50);
        return http.Response(jsonEncode(eventJson), 201);
      });
      final service = EventService(
        client: client,
        baseUrl: 'https://example.test',
        authTokenProvider: () => 'session-token',
      );
      final input = EventCreateInput(
        name: 'Bazar Preloved Depok',
        category: 'Thrift/Bazaar',
        description: 'Bazar pakaian preloved.',
        rules: 'Datang tepat waktu.',
        preparationNotes: 'Bawa totebag.',
        date: DateTime(2026, 10, 3),
        time: '09:00',
        endTime: '17:00',
        location: 'Margo City Courtyard',
        registrationFee: '0',
        maxAttendees: '50',
      );

      final created = await service.createEvent(input);

      expect(created.name, 'Bazar Preloved Depok');
      expect(created.organizerName, 'Depok Thrift');
      service.dispose();
    },
  );

  test('createEvent requires an authenticated user', () async {
    final service = EventService(
      client: MockClient((_) async => http.Response('{}', 201)),
    );

    await expectLater(
      service.createEvent(
        EventCreateInput(
          name: 'Test',
          category: 'Swap',
          description: 'Test',
          rules: '',
          preparationNotes: '',
          date: DateTime(2026, 10, 3),
          time: '09:00',
          endTime: null,
          location: 'Depok',
          registrationFee: '0',
          maxAttendees: null,
        ),
      ),
      throwsA(
        isA<EventApiException>().having(
          (error) => error.message,
          'message',
          'Silakan login terlebih dahulu untuk membuat event.',
        ),
      ),
    );
    service.dispose();
  });

  test('registerForEvent sends join action and parses registration state', () async {
    const eventId = '4c4a0d4c-82c1-4f4f-9ab1-74e64d831e1d';
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/events/$eventId/registration/');
      expect(request.headers['Authorization'], 'Token session-token');
      expect(jsonDecode(request.body), {'action': 'join'});
      return http.Response(
        jsonEncode({
          'message': 'Kamu berhasil terdaftar pada event ini.',
          'is_attending': true,
          'attendee_count': 39,
          'is_full': false,
        }),
        200,
      );
    });
    final service = EventService(
      client: client,
      baseUrl: 'https://example.test',
      authTokenProvider: () => 'session-token',
    );

    final result = await service.registerForEvent(eventId, join: true);

    expect(result.isAttending, isTrue);
    expect(result.attendeeCount, 39);
    expect(result.isFull, isFalse);
    service.dispose();
  });
}
