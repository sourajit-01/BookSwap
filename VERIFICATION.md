# BookSwap white-first update: change and verification notes

## Modified areas
- `lib/core/appearance.dart`, `lib/core/app_theme.dart`, `lib/main.dart`: light-by-default, saved appearance selection, reference-based surfaces and typography.
- `lib/widgets/auth_page_frame.dart`, `lib/widgets/app_logo.dart`, `lib/screens/splash_screen.dart`, launcher resources and `assets/images/`: new white sign-in composition and AI-generated adaptive branding.
- `lib/screens/home_screen.dart`, `lib/widgets/category_chips.dart`, `lib/widgets/marketplace_filters.dart`, shared book cards/images: spaced, scrollable filters and light/dark marketplace.
- `lib/services/starter_catalog.dart`, book/favorite services, details, and `assets/starter/`: stable, clearly marked reference sample books without fake owners or prices. `scripts/seed-starter-books.cjs` supports Admin-only idempotent seeding.
- Profile and My Listings: owner filter, live retry after timeout, distinct network/error/cache/empty states; profile photo, preferences, and names.
- Messages: real scoped streams, previews, search, local unread markers, Firestore pending/saved state, retry, and an optional AI entry.
- `functions/`, assistant screen and additive Firebase rules: verified Firebase users and bounded model requests; provider secret stays server-side.

## Checks completed
- Dart Pub dependency resolution, Dart formatter and standalone Dart analysis. No compile errors or warnings; Flutter's underlying Material import migration notices remain on this SDK.
- Flutter engine screenshots using the app widgets: 400 dp light/dark and 320 dp narrow smoke capture with no Flutter rendering errors. Sample catalog and local account fixtures are not live seller data.
- Flutter runtime checks: six unique sample IDs; rupee prices/discounts; title/author/ISBN search, sorting, price and condition filters, mode/reset, bookmark interaction; My Listings timeout, late recovery, error, retry, and confirmed empty behavior; appearance controller; chat search/unread and pending/saved labels.
- Firestore Emulator: two synthetic accounts exchanged messages using the real conversation/message rules; outsider access and sender spoofing were denied. No production database was used.
- Starter seed dry run found six titles and made no writes. Four AI payload/catalog tests passed. Android XML, adaptive icon reference and launcher density files were checked.

## Still requires your project/device
- No new Firebase rules were deployed, no cloud catalog was seeded, and no live accounts/listings were changed. Home/Explore show the bundled fallback before server setup; deploy reviewed rules and seed once to share the server catalog. See `scripts/STARTER_CATALOG.md`.
- Optional AI requires a deployed Firebase Function, Gemini secret and endpoint; the model was not called live here. See `BOOK_AI_SETUP.md`. Check billing before using it.
- Android APK assembly/install, real login/registration, file uploads, photo selection, biometric prompts and live two-device Firebase messaging have not been verified here. There is no mock success state for these.
- Google OAuth, transaction settlement/history and Firebase account deletion are not implemented. No sales, swaps, donation totals or read receipts are fabricated.
