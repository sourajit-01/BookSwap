<p align="center"><img src="assets/images/logo.png" width="96" alt="BookSwap logo"></p>

# BookSwap 📚

A Flutter marketplace for finding, selling, swapping, and donating used books. This update builds on the existing BookSwap app and keeps its Firebase project, Android app identity, listings, and favorites.

## Redesigned marketplace

The refreshed app uses a custom open-book exchange mark, an adaptive Android launcher icon, and emerald, parchment, and warm amber in light and dark mode. The signed-in navigation is **Home · Explore · Sell · Messages · Profile**. Saved books stay available from Home, Explore, and Profile.

INR formatting uses Indian digit grouping without exchange-rate conversion. Existing numeric prices are still read unchanged. For listings sold for money, an optional original price can show a discount when the selling price is lower. Old records without an original price or handover preferences still work.

The listing form supports one cover through the existing Firebase Storage path: take a photo or pick one, preview, replace, or remove it, then publish. During upload the app displays progress. The separate preview does not create a listing. See [redesign notes](UI_REDESIGN.md).

## What’s included

| Area | Features |
| --- | --- |
| Marketplace | Live Firestore listings, photos through Firebase Storage, saved books, and owner-managed listings |
| Discovery | Buy, Swap, and Donate filters; title, author, city, category, and ISBN search; sort by newest or price |
| ISBN | Optional ISBN-10/13 with checksum validation and Open Library lookup; title and author entries remain editable |
| Conversations | Live, participant-only text chat for each listing, alongside the existing email option |
| Exchange offers | Choose a swap listing, send an offer, accept/decline or cancel it, and confirm handover |
| Account | Firebase email/password login, password recovery and email verification; optional Android 11+ strong biometric app lock |
| Design | Custom open-book exchange mark, emerald and parchment UI, adaptive launcher icon, and system light/dark themes |

## Start on Android

1. Open the extracted **BookSwap** folder in Android Studio (it contains `pubspec.yaml`).
2. Start a phone from **Tools → Device Manager** or connect an Android device.
3. In the Android Studio terminal:

   ```powershell
   flutter pub get
   flutter run
   ```

The existing registered app ID is **`com.example.book_swap`**, linked to Firebase project **`book-swap-3bd95`**. Do not change the package name while using that registration. The supported build path in this handoff is Android; other platform scaffolds are retained from the original repo.

## Firebase changes

Existing client configuration is unchanged. **The new chat and exchange features need the updated Firestore rules**; this package does not publish them to your live project. Test the rules on an emulator or a staging project, review existing production rules, then publish only the reviewed Firestore rules. The new inbox uses ordinary single-field Firestore queries; no new composite index is needed. Do not deploy an empty index file over an existing index setup. Never use test/open security rules to make the app work.

For an end-to-end check, use two accounts and a public test listing. Check the buyer can start a conversation, the seller can reply, a third account cannot view it, and only the correct participant can advance an exchange. Storage must already be available for photo uploads. Core text chat does not depend on Storage.

## Scope

There is no in-app payment collection. Free donation is a listing type, not an institutional campaign or receipt system. A single proposal per buyer and listing is supported; counteroffers and multi-party exchanges are not included. Camera ISBN scanning, FCM, Google Sign-In, reviews/community, maps, and a reading tracker are not included in this update. Biometric hardware and live Firebase access must be verified on a configured Android device.

See [tech stack](TECH_STACK.txt), [workflow](WORKFLOW.txt), and [setup](SETUP_GUIDE.txt). The original MIT license is unchanged.

See [BookSwap AI setup](SUPABASE_AI.md) for the optional server-backed assistant.
