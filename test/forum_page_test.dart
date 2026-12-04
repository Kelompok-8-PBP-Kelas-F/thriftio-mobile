import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_page.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';

void main() {
  final samplePostsJson = [
    {
      'id': '0f62ac98-ff69-44d4-8d03-0a2ac3823751',
      'detail_url': '/forum/0f62ac98-ff69-44d4-8d03-0a2ac3823751/',
      'author_username': 'razan_style',
      'title': 'Cara merawat jaket denim vintage agar tidak cepat pudar?',
      'content': 'Baru nemu trucker jacket 90s di bazar Depok.',
      'category': 'Question',
      'category_code': 'QUESTION',
      'image_url': null,
      'image_caption': null,
      'image_count': 0,
      'created_at': DateTime.now()
          .subtract(const Duration(hours: 2))
          .toUtc()
          .toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'total_likes': 34,
      'total_comments': 24,
      'is_liked': true,
    },
    {
      'id': '1a2b3c4d-0000-4000-8000-000000000002',
      'detail_url': '/forum/1a2b3c4d-0000-4000-8000-000000000002/',
      'author_username': 'farrel_arv',
      'title': 'OOTD Kuliah Full Thrift di Bawah Rp 250rb!',
      'content': 'Atasan kemeja flanel Rp 85rb + celana wide-leg Rp 120rb.',
      'category': 'OOTD',
      'category_code': 'OOTD',
      'image_url': null,
      'image_caption': null,
      'image_count': 0,
      'created_at': DateTime.now()
          .subtract(const Duration(hours: 5))
          .toUtc()
          .toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'total_likes': 62,
      'total_comments': 18,
      'is_liked': false,
    },
  ];

  Widget buildTestApp(ForumService service) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: ForumPage(service: service)),
    );
  }

  testWidgets('ForumPage menampilkan daftar thread dari API dan filter kategori', (
    tester,
  ) async {
    final mockClient = MockClient((request) async {
      expect(request.url.path, '/api/v1/forum/posts/');
      return http.Response(
        jsonEncode(samplePostsJson),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ForumService(client: mockClient);

    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    expect(
      find.text('Cara merawat jaket denim vintage agar tidak cepat pudar?'),
      findsOneWidget,
    );
    expect(
      find.text('OOTD Kuliah Full Thrift di Bawah Rp 250rb!'),
      findsOneWidget,
    );
    expect(find.text('34 suka'), findsOneWidget);
    expect(find.text('24 balasan'), findsOneWidget);

    await tester.tap(find.text('OOTD').first);
    await tester.pumpAndSettle();

    expect(
      find.text('OOTD Kuliah Full Thrift di Bawah Rp 250rb!'),
      findsOneWidget,
    );
    expect(
      find.text('Cara merawat jaket denim vintage agar tidak cepat pudar?'),
      findsNothing,
    );
  });

  testWidgets('ForumPage menampilkan pesan error dan tombol Coba Lagi saat gagal', (
    tester,
  ) async {
    var attempts = 0;
    final mockClient = MockClient((request) async {
      attempts++;
      if (attempts == 1) {
        return http.Response('Server Error', 500);
      }
      return http.Response(
        jsonEncode(samplePostsJson),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ForumService(client: mockClient);

    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat diskusi forum'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(
      find.text('Cara merawat jaket denim vintage agar tidak cepat pudar?'),
      findsOneWidget,
    );
  });
}
