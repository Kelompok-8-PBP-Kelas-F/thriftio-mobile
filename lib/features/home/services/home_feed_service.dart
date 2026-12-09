import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';

class HomeFeedData {
  const HomeFeedData({
    required this.products,
    required this.categories,
    this.featuredEvent,
    this.topForumPost,
    this.productsError,
    this.eventError,
    this.forumError,
  });

  final List<MarketplaceItem> products;
  final List<String> categories;
  final Event? featuredEvent;
  final ForumPost? topForumPost;
  final String? productsError;
  final String? eventError;
  final String? forumError;
}

class HomeFeedService {
  HomeFeedService({
    MarketplaceService? marketplaceService,
    EventService? eventService,
    ForumService? forumService,
    this.authTokenProvider,
  }) : marketplaceService = marketplaceService ?? MarketplaceService(),
       eventService =
           eventService ?? EventService(authTokenProvider: authTokenProvider),
       forumService =
           forumService ?? ForumService(authTokenProvider: authTokenProvider),
       _ownsMarketplace = marketplaceService == null,
       _ownsEvent = eventService == null,
       _ownsForum = forumService == null;

  final MarketplaceService marketplaceService;
  final EventService eventService;
  final ForumService forumService;
  final String? Function()? authTokenProvider;

  final bool _ownsMarketplace;
  final bool _ownsEvent;
  final bool _ownsForum;

  Future<HomeFeedData> loadFeed() async {
    final token = authTokenProvider?.call()?.trim();
    final effectiveToken = (token != null && token.isNotEmpty) ? token : null;

    List<MarketplaceItem> products = const [];
    List<String> categories = const ['Semua'];
    Event? featuredEvent;
    ForumPost? topForumPost;
    String? productsError;
    String? eventError;
    String? forumError;

    await Future.wait([
      () async {
        try {
          final page = await marketplaceService.fetchItems(
            sort: 'newest',
            page: 1,
            pageSize: 6,
            authToken: effectiveToken,
          );
          products = page.items;

          final catSet = <String>{'Semua'};
          try {
            final apiCats = await marketplaceService.fetchCategories();
            for (final cat in apiCats) {
              if (cat.name.trim().isNotEmpty) {
                catSet.add(cat.name.trim());
              }
            }
          } catch (_) {
            for (final item in products) {
              if (item.categoryName.trim().isNotEmpty) {
                catSet.add(item.categoryName.trim());
              }
            }
          }
          categories = catSet.toList(growable: false);
        } catch (e) {
          productsError = e is MarketplaceApiException
              ? e.message
              : 'Gagal memuat barang marketplace.';
        }
      }(),
      () async {
        try {
          final events = await eventService.fetchEvents();
          if (events.isNotEmpty) {
            final now = DateTime.now();
            final upcoming = events
                .where(
                  (ev) => !ev.date.isBefore(
                    DateTime(now.year, now.month, now.day),
                  ),
                )
                .toList()
              ..sort((a, b) => a.date.compareTo(b.date));
            featuredEvent = upcoming.isNotEmpty ? upcoming.first : events.first;
          }
        } catch (e) {
          eventError = e is EventApiException
              ? e.message
              : 'Gagal memuat event terdekat.';
        }
      }(),
      () async {
        try {
          final posts = await forumService.fetchPosts(sort: 'trending');
          if (posts.isNotEmpty) {
            topForumPost = posts.first;
          }
        } catch (e) {
          forumError = e is ForumServiceException
              ? e.message
              : 'Gagal memuat diskusi forum.';
        }
      }(),
    ]);

    return HomeFeedData(
      products: products,
      categories: categories,
      featuredEvent: featuredEvent,
      topForumPost: topForumPost,
      productsError: productsError,
      eventError: eventError,
      forumError: forumError,
    );
  }

  void dispose() {
    if (_ownsMarketplace) marketplaceService.dispose();
    if (_ownsEvent) eventService.dispose();
    if (_ownsForum) forumService.dispose();
  }
}
