# BookSwap redesign notes

Typography uses the same font pairing as TripGenius: Manrope ExtraBold for display headings and Inter for body text. Offline TTF assets and SIL OFL notices are in `assets/fonts/`.

## What changed

| Area | Source |
| --- | --- |
| Shared colours, text, and component themes | `lib/core/app_theme.dart` |
| Logo, Android launcher, native and Flutter splash | `lib/widgets/app_logo.dart`, `assets/images/`, `android/app/src/main/res/`, `lib/screens/splash_screen.dart` |
| Sign in, signup, and recovery | `lib/screens/login_screen.dart`, `signup_screen.dart`, `password_recovery_screen.dart`, `lib/widgets/auth_page_frame.dart` |
| Marketplace, navigation, cards and bookmarks | `lib/screens/home_screen.dart`, `main_screen.dart`, `profile_screen.dart`, `lib/widgets/book_card.dart`, `book_grid.dart` |
| Book details and related listings | `lib/screens/book_details_screen.dart` |
| Listing form, INR formatting, pricing and cover handling | `lib/screens/add_edit_book_screen.dart`, `lib/core/formatters.dart`, `constants.dart`, `validators.dart`, `lib/models/book.dart`, `lib/services/book_service.dart`, `storage_service.dart` |

## Compatibility and scope

- This is an update to the existing app. Firebase options, registered Android package, rules, and production records were not changed by the redesign. It does not publish rules or modify GitHub.
- Listing prices already intended as rupees are formatted as INR, with no currency conversion. Older listings do not need new fields.
- The existing backend stores one cover image. Cover controls use the existing Storage integration, not a new gallery schema or storage service.
- Details can enlarge the cover and copy a listing summary. Related books use actual category data; recommendations and popularity are not fabricated.
- Password recovery uses the existing Firebase email flow. Google Sign-In is not offered because it was not configured and verified for this app. The existing optional Android biometric gate stays in place.
- The rendered screenshots use illustrative catalog records and messages to show the layout. These fixtures are not included in production source.
- Live sign-in, publishing, cover uploads, chat, and device biometrics were not verified. A signed Android APK is not included.

## Verification performed

- Rendered the Flutter screens using the real app layouts with local preview fixtures.
- Ran 12 targeted INR, discount, and input validation checks.
- Exercised the actual listing form at phone size: required fields stay validated even when off-screen; the photo picker and listing preview open, and the discount updates from the entered prices.
- Android release/device and live Firebase writes were not verified in this environment.

## Login banner and listing covers

- The shared account banner uses a two-tone BookSwap wordmark and custom book illustration. Authentication logic is unchanged.
- Listing cards, details, and My Listings keep seller photos. Listings without an available photo show an offline title/category illustration, with no uploads or Firestore changes.

## Reference pass: white-first marketplace

- BookSwap opens in **Light** on a fresh installation, even when the phone uses dark mode. **Profile → Appearance** persists Light, Dark, or System on the device. The reference’s forest banner and selected accents remain, but the background, search, cards, and navigation are white in Light.
- The account screens have a distinct paper layout; authentication methods and the Firebase project are unchanged. The AI-generated 1024 × 1024 book-and-arrows master powers the adaptive Android launcher, native and Flutter splash, and in-app branding.
- Home and Explore share the same marketplace and separate transaction modes from categories. Search, condition, rupee range, sorting, reset, and saved-book controls use the same reading path.
- The six visible reference books are labeled samples. BookSwap uses the packaged set first, then merges the same stable IDs from Firestore and separately streams real listings. Examples can be saved but have no seller or transaction. Unseen authors/conditions/prices are not invented. See [starter catalog and seed instructions](scripts/STARTER_CATALOG.md).
- My Listings uses the signed-in user's UID and an owner-only query. It distinguishes a cache-empty event from a server-confirmed empty response, terminates a stalled initial wait with retry, and continues listening after a recoverable disconnect. No ownership check was relaxed.
- Messages retain the existing participant-private conversation schema. Inbox search, latest-message preview, local unread state, timestamps, and Firestore pending-write status are supported. This is not a read receipt and messages were not sent to existing users during testing.
- The optional AI assistant requires a verified account and deployed HTTPS Firebase function. The provider key is a server secret; without setup the app clearly says the assistant is unavailable. See [AI setup](BOOK_AI_SETUP.md). The default BookSwap run does not require a Gemini key or a paid deployment.
- Profile now includes a private profile image, editable name, member date, actual listing/saved counts, account and appearance controls, and a dedicated My Listings screen. No purchase history or sales totals are inferred. Google OAuth, account deletion and completed sales/donation histories are not implemented.

## Verification boundaries

The packaged screen images come from the Flutter engine with labeled sample data or screenshot-only account fixtures. Client analysis, scoped runtime checks, starter seed validation and AI request unit tests do not verify live Firebase deployment, Gemini provider responses, Android camera/photo upload, enrolled biometrics, or two physical devices exchanging live chat messages. The Android source retains the original application ID and Firebase project config. No Firebase rules or catalog documents were deployed by this update.
