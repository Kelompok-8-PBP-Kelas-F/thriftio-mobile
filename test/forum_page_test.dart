import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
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

  testWidgets('ForumPage mendukung CRUD thread (buat, edit, hapus)', (
    tester,
  ) async {
    final posts = samplePostsJson
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/v1/forum/posts/') {
        return http.Response(
          jsonEncode(posts),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' && request.url.path == '/api/v1/forum/posts/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': '99999999-0000-4000-8000-000000000003',
          'detail_url': '/forum/99999999-0000-4000-8000-000000000003/',
          'author_username': 'farrel_arv',
          'title': body['title'],
          'content': body['content'],
          'category': body['category'],
          'category_code': body['category'],
          'image_url': body['image_url'],
          'image_caption': body['image_caption'],
          'image_count': 0,
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'total_likes': 0,
          'total_comments': 0,
          'is_liked': false,
        };
        posts.insert(0, created);
        return http.Response(
          jsonEncode(created),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'PATCH' &&
          request.url.path ==
              '/api/v1/forum/posts/99999999-0000-4000-8000-000000000003/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final target = posts.firstWhere(
          (p) => p['id'] == '99999999-0000-4000-8000-000000000003',
        );
        target['title'] = body['title'];
        target['content'] = body['content'];
        target['category_code'] = body['category'];
        return http.Response(
          jsonEncode(target),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'DELETE' &&
          request.url.path ==
              '/api/v1/forum/posts/99999999-0000-4000-8000-000000000003/') {
        posts.removeWhere(
          (p) => p['id'] == '99999999-0000-4000-8000-000000000003',
        );
        return http.Response('', 204);
      }

      return http.Response('Not Found', 404);
    });

    final service = ForumService(client: mockClient, authToken: 'test-token');

    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    // 1. CREATE
    await tester.tap(find.text('Buat Thread'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Rekomendasi Thrift Shop Bandung',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Ada yang punya rekomendasi tempat thrift murah di Bandung?',
    );
    await tester.ensureVisible(find.text('Publikasikan Thread'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publikasikan Thread'));
    await tester.pumpAndSettle();

    expect(find.text('Rekomendasi Thrift Shop Bandung'), findsOneWidget);

    // 2. UPDATE
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Aksi Thread').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Thread'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Rekomendasi Thrift Shop Bandung & Cimahi',
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Rekomendasi Thrift Shop Bandung & Cimahi'),
      findsOneWidget,
    );

    // 3. DELETE
    await tester.tap(find.byTooltip('Aksi Thread').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Thread'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Thread?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Rekomendasi Thrift Shop Bandung & Cimahi'), findsNothing);
  });

  testWidgets('ForumPostDetailPage mendukung list, tambah, dan hapus komentar', (
    tester,
  ) async {
    const postId = '0f62ac98-ff69-44d4-8d03-0a2ac3823751';
    final comments = <Map<String, dynamic>>[
      {
        'id': 'c-1',
        'forum_id': postId,
        'author_username': 'luthfi_f',
        'content': 'Cuci pakai air dingin saja biar warna awet!',
        'created_at': DateTime.now()
            .subtract(const Duration(hours: 1))
            .toUtc()
            .toIso8601String(),
        'created_at_formatted': '05 Dec 2026, 22:00',
        'is_post_author': false,
        'can_delete': false,
      },
    ];

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/v1/forum/posts/') {
        return http.Response(
          jsonEncode(samplePostsJson),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' &&
          request.url.path == '/api/v1/forum/posts/$postId/comments/') {
        return http.Response(
          jsonEncode({
            'comments': comments,
            'total_comments': comments.length,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' &&
          request.url.path == '/api/v1/forum/posts/$postId/comments/') {
        expect(request.headers['Authorization'], 'Token test-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': 'c-2',
          'forum_id': postId,
          'author_username': 'farrel_arv',
          'content': body['content'],
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'created_at_formatted': '05 Dec 2026, 23:00',
          'is_post_author': false,
          'can_delete': true,
        };
        comments.insert(0, created);
        return http.Response(
          jsonEncode({
            'message': 'Komentar berhasil ditambahkan.',
            'comment': created,
            'total_comments': comments.length,
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'DELETE' &&
          request.url.path == '/api/v1/forum/comments/c-2/') {
        expect(request.headers['Authorization'], 'Token test-token');
        comments.removeWhere((c) => c['id'] == 'c-2');
        return http.Response(
          jsonEncode({
            'message': 'Komentar berhasil dihapus.',
            'comment_id': 'c-2',
            'total_comments': comments.length,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('Not Found', 404);
    });

    final service = ForumService(client: mockClient, authToken: 'test-token');

    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    // Tap thread card to open Detail Diskusi
    await tester.tap(
      find.text('Cara merawat jaket denim vintage agar tidak cepat pudar?'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detail Diskusi'), findsOneWidget);
    expect(find.text('Balasan Komunitas (1)'), findsOneWidget);
    expect(
      find.text('Cuci pakai air dingin saja biar warna awet!'),
      findsOneWidget,
    );

    // Create comment
    await tester.enterText(
      find.byType(TextField),
      'Jangan lupa jemur di tempat teduh ya!',
    );
    await tester.tap(find.byTooltip('Kirim Komentar'));
    await tester.pumpAndSettle();

    expect(find.text('Balasan Komunitas (2)'), findsOneWidget);
    expect(find.text('Jangan lupa jemur di tempat teduh ya!'), findsOneWidget);

    // Delete comment
    await tester.tap(find.byTooltip('Hapus Komentar'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Komentar?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Balasan Komunitas (1)'), findsOneWidget);
    expect(find.text('Jangan lupa jemur di tempat teduh ya!'), findsNothing);
  });

  testWidgets('ForumPage membedakan izin Guest, User biasa, dan Superuser', (
    tester,
  ) async {
    ForumService createMockForumService() {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(samplePostsJson),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      return ForumService(client: client);
    }

    Future<AuthController> createLoggedInController({
      required String username,
      required bool isSuperuser,
    }) async {
      final authClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'token': 'tok-$username',
            'user': {
              'id': 1,
              'username': username,
              'email': '$username@example.com',
              'is_superuser': isSuperuser,
              'is_staff': isSuperuser,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final controller = AuthController(
        service: AuthService(client: authClient, baseUrl: 'http://test.local'),
      );
      await controller.login(username: username, password: 'secret');
      return controller;
    }

    // 1. Guest: tidak bisa buat/edit/hapus
    final guestController = AuthController()..enterGuestMode();
    await tester.pumpWidget(
      AuthScope(
        controller: guestController,
        child: buildTestApp(createMockForumService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat Thread'), findsNothing);
    expect(find.byTooltip('Aksi Thread'), findsNothing);

    // 2. User biasa (farrel_arv): hanya bisa kelola 1 post miliknya
    final regularController = await createLoggedInController(
      username: 'farrel_arv',
      isSuperuser: false,
    );
    await tester.pumpWidget(
      AuthScope(
        controller: regularController,
        child: buildTestApp(createMockForumService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat Thread'), findsOneWidget);
    expect(find.byTooltip('Aksi Thread'), findsOneWidget);

    // 3. Superuser (admin): bisa kelola semua post (2 post)
    final superuserController = await createLoggedInController(
      username: 'admin',
      isSuperuser: true,
    );
    await tester.pumpWidget(
      AuthScope(
        controller: superuserController,
        child: buildTestApp(createMockForumService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat Thread'), findsOneWidget);
    expect(find.byTooltip('Aksi Thread'), findsNWidgets(2));

    guestController.dispose();
    regularController.dispose();
    superuserController.dispose();
  });

  testWidgets('ForumPage dan ForumPostDetailPage mendukung toggle like', (
    tester,
  ) async {
    const postId = '0f62ac98-ff69-44d4-8d03-0a2ac3823751';
    var liked = true;
    var totalLikes = 34;

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/v1/forum/posts/') {
        return http.Response(
          jsonEncode(samplePostsJson),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' &&
          request.url.path == '/api/v1/forum/posts/$postId/like/') {
        expect(request.headers['Authorization'], 'Token test-token');
        liked = !liked;
        totalLikes += liked ? 1 : -1;
        return http.Response(
          jsonEncode({
            'message': liked ? 'Post liked' : 'Post unliked',
            'liked': liked,
            'total_likes': totalLikes,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('Not Found', 404);
    });

    final service = ForumService(client: mockClient, authToken: 'test-token');
    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    expect(find.text('34 suka'), findsOneWidget);

    await tester.tap(find.text('34 suka'));
    await tester.pumpAndSettle();
    expect(find.text('33 suka'), findsOneWidget);

    await tester.tap(find.text('33 suka'));
    await tester.pumpAndSettle();
    expect(find.text('34 suka'), findsOneWidget);
  });

  testWidgets('ForumPage mendukung pencarian judul, @penulis, dan reset', (
    tester,
  ) async {
    final requestedQueries = <String?>[];
    final mockClient = MockClient((request) async {
      final q = request.url.queryParameters['q'];
      requestedQueries.add(q);

      var filtered = samplePostsJson;
      if (q != null && q.trim().isNotEmpty) {
        final lower = q.trim().toLowerCase();
        filtered = samplePostsJson.where((item) {
          final title = (item['title'] as String).toLowerCase();
          final author = (item['author_username'] as String).toLowerCase();
          if (lower.startsWith('@')) {
            return author.contains(lower.substring(1));
          }
          return title.contains(lower) || author.contains(lower);
        }).toList();
      }

      return http.Response(
        jsonEncode(filtered),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = ForumService(client: mockClient);
    await tester.pumpWidget(buildTestApp(service));
    await tester.pumpAndSettle();

    // Search by title keyword
    await tester.enterText(find.byType(TextField), 'denim');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(requestedQueries.last, 'denim');
    expect(
      find.text('Cara merawat jaket denim vintage agar tidak cepat pudar?'),
      findsOneWidget,
    );
    expect(
      find.text('OOTD Kuliah Full Thrift di Bawah Rp 250rb!'),
      findsNothing,
    );

    // Search with no match shows empty state + Reset Pencarian
    await tester.enterText(find.byType(TextField), 'tidakada123');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Diskusi tidak ditemukan'), findsOneWidget);
    expect(find.text('Reset Pencarian'), findsOneWidget);

    await tester.tap(find.text('Reset Pencarian'));
    await tester.pumpAndSettle();

    expect(
      find.text('OOTD Kuliah Full Thrift di Bawah Rp 250rb!'),
      findsOneWidget,
    );
  });
}
