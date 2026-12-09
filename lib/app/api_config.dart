/// Konfigurasi base URL untuk koneksi ke backend Django Thrift.io.
///
/// Default mengarah ke backend PWS produksi. Bisa di-override saat build/run:
/// `--dart-define=API_BASE_URL=http://127.0.0.1:8000`
/// (atau `http://10.0.2.2:8000` untuk Android Emulator).
abstract final class ApiConfig {
  static const String defaultBaseUrl =
      'https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    final raw = _envBaseUrl.isNotEmpty ? _envBaseUrl : defaultBaseUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  static String get newsEndpoint => '$baseUrl/api/v1/news/';
  static String get loginEndpoint => '$baseUrl/api/v1/auth/login/';
  static String get registerEndpoint => '$baseUrl/api/v1/auth/register/';
  static String get meEndpoint => '$baseUrl/api/v1/auth/me/';
  static String get logoutEndpoint => '$baseUrl/api/v1/auth/logout/';
  static String get profileEndpoint => '$baseUrl/api/v1/profile/';
  static String userProfileEndpoint(String username) =>
      '$baseUrl/api/v1/profile/${Uri.encodeComponent(username)}/';
  static String get marketplaceItemsEndpoint =>
      '$baseUrl/api/v1/marketplace/items/';
  static String get marketplaceCategoriesEndpoint =>
      '$baseUrl/api/v1/marketplace/categories/';
  static String get marketplaceWishlistEndpoint =>
      '$baseUrl/api/v1/marketplace/wishlist/';
  static String get marketplaceSellerItemsEndpoint =>
      '$baseUrl/api/v1/marketplace/seller/items/';
  static String get eventsEndpoint => '$baseUrl/api/v1/events/';
}
