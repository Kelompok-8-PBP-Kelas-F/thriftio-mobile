# Marketplace implementation handoff

## Status

The mobile marketplace UI and API integration are implemented. The marketplace work was merged through PR #6 into `master`; its implementation commits are:

- `89fdff6` — marketplace page UI
- `e8b698c` — public catalog integration
- `3fdb7146` — wishlist integration
- `ee3a1bf` — seller inventory integration
- `3eb381a` — support deployed API response envelopes

Do not add a Copilot coauthor trailer to future commits.

## Features

- Catalog with remote search, category and condition filters, sort, pagination, item detail, and remote images.
- Wishlist list/add/remove/toggle for authenticated users, with a login prompt for guests.
- Seller inventory listing management: create, edit, delete, and image uploads using multipart form data.
- Auth state comes from the app's existing `AuthScope`.

## API configuration and contract

Base URL is configured in `lib/app/api_config.dart`. Its default is:

`https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id`

Override it at build/run time with `--dart-define=API_BASE_URL=<url>`.

Marketplace endpoints:

- `GET /api/v1/marketplace/items/`
- `GET /api/v1/marketplace/items/<uuid>/`
- `GET /api/v1/marketplace/categories/`
- `GET|POST /api/v1/marketplace/wishlist/`
- `DELETE /api/v1/marketplace/wishlist/<uuid:item_id>/`
- `POST /api/v1/marketplace/wishlist/toggle/<uuid:item_id>/`
- `GET|POST /api/v1/marketplace/seller/items/`
- `GET|PUT|PATCH|DELETE /api/v1/marketplace/seller/items/<uuid:item_id>/`

Protected requests use `Authorization: Token <token>`. Seller item image uploads use the multipart field `image`.

The deployed public endpoints were checked and return HTTP 200. Their actual list envelopes differ from the original API notes:

- Items: `{"items": [...], "count": ..., "has_next": ..., ...}`
- Categories: `{"count": ..., "categories": [...]}`

The mobile parsers support these deployed envelopes and the `results` envelope as well. The deployed detail endpoint returns the item object directly.

## Main implementation files

- `lib/features/marketplace/models/marketplace_item.dart` — item, category, draft, and paginated response models.
- `lib/features/marketplace/services/marketplace_service.dart` — HTTP requests, response parsing, authentication headers, errors, and multipart upload.
- `lib/features/marketplace/pages/marketplace_page.dart` — catalog, wishlist controls, and seller entry point.
- `lib/features/marketplace/widgets/seller_inventory_sheet.dart` — seller inventory and create/edit form.
- `lib/app/api_config.dart` — backend base URL and endpoint paths.
- `test/marketplace_service_test.dart` — service/API contract tests.
- `test/marketplace_page_test.dart` — marketplace UI tests.

`file_picker` is used for seller image selection; it is declared in `pubspec.yaml` and `pubspec.lock`.

## Verification and follow-ups

After adding support for the deployed response envelopes, the full Flutter test suite passed (26 tests) and `flutter analyze` reported no issues. These results are from the marketplace integration work; rerun validation after rebasing or changing related code.

Wishlist and seller endpoints have not been smoke-tested against the live deployment because no authenticated test account was provided. If testing them, use a test account and avoid modifying real listings.