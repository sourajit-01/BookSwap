# BookSwap 📚

A student marketplace to **buy, sell and exchange used academic books**.
Flutter + Dart · Firebase Auth · Cloud Firestore · Firebase Storage · Material 3.

## Folder structure

```
bookswap/
├── pubspec.yaml
├── firestore.rules            # Firestore security rules (paste into console)
├── storage.rules              # Storage security rules (paste into console)
├── assets/
│   └── images/
│       └── logo.png           # App logo, shown on the splash screen
└── lib/
    ├── main.dart              # Firebase init + MaterialApp
    ├── firebase_options.dart  # placeholder, overwritten by `flutterfire configure`
    ├── core/
    │   ├── app_theme.dart         # Material 3 light/dark themes (one seed colour)
    │   ├── constants.dart         # categories, conditions, collection names
    │   ├── validators.dart        # form validators
    │   ├── formatters.dart        # date / price formatting
    │   └── app_exception.dart     # friendly error messages
    ├── models/
    │   ├── app_user.dart          # users/{uid}
    │   └── book.dart              # books/{bookId} (+ BookDraft for the form)
    ├── services/
    │   ├── auth_service.dart      # sign up / log in / log out
    │   ├── user_service.dart      # users collection
    │   ├── book_service.dart      # books collection (add/edit/delete/watch)
    │   ├── favorite_service.dart  # favorites collection
    │   └── storage_service.dart   # book photo upload/delete
    ├── screens/
    │   ├── splash_screen.dart
    │   ├── auth_gate.dart         # logged in? -> MainScreen : LoginScreen
    │   ├── login_screen.dart
    │   ├── signup_screen.dart
    │   ├── main_screen.dart       # bottom nav: Home | Sell | Saved | Profile
    │   ├── home_screen.dart       # search + categories + recent books
    │   ├── book_details_screen.dart
    │   ├── add_edit_book_screen.dart   # Sell tab AND edit screen
    │   ├── saved_screen.dart
    │   └── profile_screen.dart    # user info, My Listings, logout
    └── widgets/                   # reusable UI pieces
```

## Setup

### 1. Create the Flutter project and copy the code in

```bash
flutter create bookswap
cd bookswap
```

Then copy from this package into that folder, replacing what's there:
`lib/` (whole folder), `pubspec.yaml`, `firestore.rules`, `storage.rules`.
Delete the generated `test/widget_test.dart` (it references the default counter app).

```bash
flutter pub get
```

### 2. Create the Firebase project

1. Go to <https://console.firebase.google.com> → **Add project**.
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable.**
3. **Build → Firestore Database → Create database** (production mode), then open the
   **Rules** tab, paste the contents of `firestore.rules`, **Publish**.
4. **Build → Storage → Get started**, then the **Rules** tab, paste the contents of
   `storage.rules`, **Publish**.
   (New projects may need the pay-as-you-go *Blaze* plan to enable Storage; the free
   monthly quota is more than enough for development.)

### 3. Connect the app to Firebase

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Pick your project and the platforms you want (Android / iOS). This **overwrites
`lib/firebase_options.dart`** with your real keys and wires up the Android Gradle plugin.

### 4. Platform tweaks

**Android** – Firebase needs `minSdk` 23 or higher. In `android/app/build.gradle`
(or `build.gradle.kts`) set:

```gradle
minSdk = 23        // or: minSdkVersion 23  in older Groovy templates
```

**iOS** – add to `ios/Runner/Info.plist` (inside `<dict>`), needed by the image picker:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>BookSwap needs your photos so you can add a picture of your book.</string>
<key>NSCameraUsageDescription</key>
<string>BookSwap needs the camera so you can take a picture of your book.</string>
```

### 5. Run

```bash
flutter run
```

## Firestore data model

| Collection  | Document id            | Fields |
|-------------|------------------------|--------|
| `users`     | Firebase Auth `uid`    | uid, name, email, createdAt |
| `books`     | auto id (= `bookId`)   | bookId, sellerId, title, author, category, price, condition, type (`Sell`/`Exchange`), location, description, imageUrl, createdAt |
| `favorites` | `<userId>_<bookId>`    | userId, bookId, createdAt |

Photos are stored in Storage at `book_images/<userId>/<timestamp>.jpg`.

## How "users cannot edit/delete others' books" is enforced

1. **UI** – Edit/Delete only appear in *My Listings*, which only queries `sellerId == my uid`.
2. **Service layer** – `BookService.updateBook/deleteBook` refuse if `sellerId != currentUser.uid`.
3. **Firestore + Storage rules** – the server rejects writes from anyone but the seller,
   even if someone bypasses the app. **Don't skip publishing the rules.**

## Notes

- Search and category filtering run on the client over the newest 200 listings, so no
  Firestore composite indexes are required.
- Photos are optional; make one mandatory by adding a check at the top of `_save()` in
  `add_edit_book_screen.dart`.
- If a seller deletes a book that others saved, that favorite disappears from their
  Saved tab automatically.
- Change the currency symbol in `lib/core/constants.dart` and the colour scheme by
  editing `AppTheme.seed`.
