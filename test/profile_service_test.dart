import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/features/profile/models/user_profile.dart';
import 'package:thriftio_mobile/features/profile/services/profile_service.dart';

void main() {
  const sampleProfileJson = {
    'id': 7,
    'username': 'nadia',
    'email': 'nadia@example.com',
    'first_name': 'Nadia',
    'last_name': 'Putri',
    'full_name': 'Nadia Putri',
    'date_joined': '2026-03-10T08:00:00Z',
    'bio': 'Suka berburu jaket vintage.',
    'location': 'Depok',
    'phone': '08123456789',
    'line_id': 'nadia_thrift',
    'avatar_url': '/media/profiles/avatars/nadia.jpg',
    'is_owner': true,
    'listings_count': 1,
    'listings': [
      {
        'id': 12,
        'title': 'Jaket Denim Levi',
        'description': 'Kondisi mulus.',
        'price': '185000.00',
        'condition': 'like_new',
        'condition_display': 'Seperti Baru',
        'category': 2,
        'category_name': 'Outerwear',
        'seller_username': 'nadia',
        'image_url': '/media/items/denim.jpg',
        'is_available': true,
        'created_at': '2026-10-01T10:00:00Z',
        'wishlisted': false,
      },
    ],
  };

  test('fetchMyProfile calls /api/v1/profile/ with token and parses data', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/profile/');
      expect(request.headers['Authorization'], 'Token secret-token');
      return http.Response(jsonEncode(sampleProfileJson), 200);
    });

    final service = ProfileService(
      client: client,
      baseUrl: 'https://thriftio.test',
    );
    final profile = await service.fetchMyProfile(token: 'secret-token');

    expect(profile.username, 'nadia');
    expect(profile.displayName, 'Nadia Putri');
    expect(profile.bio, 'Suka berburu jaket vintage.');
    expect(profile.location, 'Depok');
    expect(profile.lineId, 'nadia_thrift');
    expect(
      profile.avatarUrl,
      'https://thriftio.test/media/profiles/avatars/nadia.jpg',
    );
    expect(profile.isOwner, isTrue);
    expect(profile.listingsCount, 1);
    expect(profile.listings.single.title, 'Jaket Denim Levi');
    expect(
      profile.listings.single.imageUrl,
      'https://thriftio.test/media/items/denim.jpg',
    );
  });

  test('fetchUserProfile calls /api/v1/profile/<username>/', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/profile/budi/');
      return http.Response(
        jsonEncode({
          ...sampleProfileJson,
          'username': 'budi',
          'email': '',
          'first_name': '',
          'last_name': '',
          'full_name': '',
          'is_owner': false,
        }),
        200,
      );
    });

    final service = ProfileService(
      client: client,
      baseUrl: 'https://thriftio.test',
    );
    final profile = await service.fetchUserProfile('budi');

    expect(profile.username, 'budi');
    expect(profile.displayName, 'budi');
    expect(profile.isOwner, isFalse);
  });

  test('updateMyProfile sends JSON PATCH when no avatar bytes provided', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/profile/');
      expect(request.headers['Authorization'], 'Token secret-token');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['first_name'], 'Nadia');
      expect(body['location'], 'Bandung');
      expect(body['line_id'], 'nadia_bdg');
      return http.Response(
        jsonEncode({
          ...sampleProfileJson,
          'location': 'Bandung',
          'line_id': 'nadia_bdg',
        }),
        200,
      );
    });

    final service = ProfileService(
      client: client,
      baseUrl: 'https://thriftio.test',
    );
    final updated = await service.updateMyProfile(
      token: 'secret-token',
      draft: const UserProfileDraft(
        firstName: 'Nadia',
        lastName: 'Putri',
        bio: 'Suka berburu jaket vintage.',
        location: 'Bandung',
        phone: '08123456789',
        lineId: 'nadia_bdg',
      ),
    );

    expect(updated.location, 'Bandung');
    expect(updated.lineId, 'nadia_bdg');
  });

  test('updateMyProfile sends multipart PATCH when avatar bytes provided', () async {
    final client = MockClient.streaming((request, bodyStream) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/profile/');
      expect(request.headers['Authorization'], 'Token secret-token');
      expect(request.headers['content-type'], contains('multipart/form-data'));
      final bytes = await bodyStream.toBytes();
      final bodyText = utf8.decode(bytes, allowMalformed: true);
      expect(bodyText, contains('name="avatar"'));
      expect(bodyText, contains('filename="avatar.png"'));
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(sampleProfileJson))),
        200,
      );
    });

    final service = ProfileService(
      client: client,
      baseUrl: 'https://thriftio.test',
    );
    final updated = await service.updateMyProfile(
      token: 'secret-token',
      draft: UserProfileDraft(
        firstName: 'Nadia',
        lastName: 'Putri',
        bio: 'Bio',
        location: 'Depok',
        phone: '08123',
        lineId: 'nadia',
        avatarBytes: Uint8List.fromList([137, 80, 78, 71]),
        avatarName: 'avatar.png',
      ),
    );

    expect(updated.username, 'nadia');
  });

  test('updateMyProfile parses DRF field errors on 400', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'phone': ['Ensure this field has no more than 20 characters.'],
        }),
        400,
      );
    });

    final service = ProfileService(
      client: client,
      baseUrl: 'https://thriftio.test',
    );

    await expectLater(
      service.updateMyProfile(
        token: 'secret-token',
        draft: const UserProfileDraft(
          firstName: 'Nadia',
          lastName: 'Putri',
          bio: '',
          location: '',
          phone: '1234567890123456789012345',
          lineId: '',
        ),
      ),
      throwsA(
        isA<ProfileApiException>()
            .having((e) => e.fieldErrors['phone'], 'phone error', isNotNull),
      ),
    );
  });
}
