import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/news/pages/news_page.dart';
import 'package:thriftio_mobile/features/news/services/news_service.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

Map<String, dynamic> _sampleArticle(int index) => {
      'title': 'Fashion article $index',
      'description': 'Description for article $index',
      'content': 'Content for article $index',
      'url': 'https://example.com/$index',
      'image_url': '',
      'source_name': 'Style Daily',
      'author': 'Reporter $index',
      'published_at': '2026-12-01T10:00:00Z',
    };

void main() {
  group('NewsService', () {
    test('fetches and parses articles with optional query', () async {
      Uri? capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'query': 'denim',
            'count': 1,
            'articles': [_sampleArticle(1)],
          }),
          200,
        );
      });

      final service = NewsService(
        client: client,
        baseUrl: 'http://127.0.0.1:8000',
      );
      final articles = await service.fetchArticles(query: '  denim ');

      expect(capturedUri.toString(), 'http://127.0.0.1:8000/api/v1/news/?q=denim');
      expect(articles, hasLength(1));
      expect(articles.first.title, 'Fashion article 1');
      expect(articles.first.sourceName, 'Style Daily');
    });

    test('throws NewsApiException on 503 response', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': 'Berita fashion tidak tersedia saat ini. Silakan coba lagi nanti.',
            'articles': [],
          }),
          503,
        );
      });

      final service = NewsService(
        client: client,
        baseUrl: 'http://127.0.0.1:8000',
      );

      expect(
        () => service.fetchArticles(),
        throwsA(
          isA<NewsApiException>().having(
            (e) => e.message,
            'message',
            'Berita fashion tidak tersedia saat ini. Silakan coba lagi nanti.',
          ),
        ),
      );
    });
  });

  group('NewsPage', () {
    testWidgets('displays headline, top stories, more news, and warning dialog', (
      tester,
    ) async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'query': '',
            'count': 5,
            'articles': [for (var i = 1; i <= 5; i++) _sampleArticle(i)],
          }),
          200,
        );
      });
      final service = NewsService(client: client, baseUrl: 'http://127.0.0.1:8000');

      await tester.pumpWidget(_wrapWithTheme(NewsPage(service: service)));
      await tester.pumpAndSettle();

      expect(find.text('Menampilkan 5 berita terbaru.'), findsOneWidget);
      expect(find.text('01 / BERITA TERATAS'), findsOneWidget);
      expect(find.text('Fashion article 1'), findsOneWidget);

      final readButton = find.text('Baca artikel').first;
      await tester.ensureVisible(readButton);
      await tester.pumpAndSettle();
      await tester.tap(readButton);
      await tester.pumpAndSettle();

      expect(find.text('Anda akan membuka website lain'), findsOneWidget);
      expect(find.text('example.com'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Anda akan membuka website lain'), findsNothing);

      await tester.scrollUntilVisible(find.text('Top Stories'), 250);
      expect(find.text('Top Stories'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('02 / BERITA LAINNYA'), 250);
      expect(find.text('02 / BERITA LAINNYA'), findsOneWidget);
    });

    testWidgets('searches articles and clears search', (tester) async {
      final client = MockClient((request) async {
        final q = request.url.queryParameters['q'] ?? '';
        if (q == 'denim') {
          return http.Response(
            jsonEncode({
              'query': 'denim',
              'count': 1,
              'articles': [_sampleArticle(99)],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'query': '',
            'count': 2,
            'articles': [_sampleArticle(1), _sampleArticle(2)],
          }),
          200,
        );
      });
      final service = NewsService(client: client, baseUrl: 'http://127.0.0.1:8000');

      await tester.pumpWidget(_wrapWithTheme(NewsPage(service: service)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'denim');
      await tester.tap(find.text('Cari'));
      await tester.pumpAndSettle();

      expect(find.text('Menampilkan 1 hasil untuk “denim”.'), findsOneWidget);
      expect(find.text('Fashion article 99'), findsOneWidget);
      expect(find.text('Hapus pencarian'), findsOneWidget);

      await tester.tap(find.text('Hapus pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Menampilkan 2 berita terbaru.'), findsOneWidget);
    });

    testWidgets('shows error state and retries on failure', (tester) async {
      var attempts = 0;
      final client = MockClient((request) async {
        attempts++;
        if (attempts == 1) {
          return http.Response(
            jsonEncode({'error': 'Server sedang sibuk.'}),
            503,
          );
        }
        return http.Response(
          jsonEncode({
            'query': '',
            'count': 1,
            'articles': [_sampleArticle(1)],
          }),
          200,
        );
      });
      final service = NewsService(client: client, baseUrl: 'http://127.0.0.1:8000');

      await tester.pumpWidget(_wrapWithTheme(NewsPage(service: service)));
      await tester.pumpAndSettle();

      expect(find.text('Gagal Memuat Berita'), findsOneWidget);
      expect(find.text('Server sedang sibuk.'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Fashion article 1'), findsOneWidget);
    });
  });
}
