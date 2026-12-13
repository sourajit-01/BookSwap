<div align="center">

<img src="assets/images/bookswap-mark-master.png" alt="BookSwap logo" width="120">

# 📚 BookSwap

### Give books a second life.

*Keep stories alive.*

[![Download APK](https://img.shields.io/badge/Download-APK-15803D?style=for-the-badge&logo=android&logoColor=white)](https://github.com/sourajit-01/BookSwap/releases/download/v1.0.0/BookSwap.apk)
[![Version](https://img.shields.io/badge/Version-v1.0.0-2563EB?style=for-the-badge)](https://github.com/sourajit-01/BookSwap/releases)
[![License](https://img.shields.io/badge/License-MIT-F59E0B?style=for-the-badge)](LICENSE)

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Java](https://img.shields.io/badge/Java-ED8B00?style=flat-square)
![Android](https://img.shields.io/badge/Android-3DDC84?style=flat-square&logo=android&logoColor=white)

</div>

---

## 📖 About

**BookSwap** is a Flutter-powered campus book marketplace where students can buy, sell, exchange and donate used books. It makes discovering affordable textbooks easier while encouraging reuse and a stronger reading community.

## ✨ Features

| Feature | Description |
| --- | --- |
| 📚 Marketplace | Browse live listings and a starter catalog |
| 💸 Buy & sell | List books with cover photos and INR prices |
| 🔄 Book exchange | Send, accept or decline swap offers and confirm handover |
| 🎁 Donate | Give away books to other readers |
| 🔍 Smart discovery | Search by title, author, city, category or ISBN; filter and sort listings |
| 📖 ISBN lookup | Validate ISBN-10/13 and retrieve book details from Open Library |
| 💬 Messaging | Participant-only text conversations for listings |
| 🔖 Saved books | Bookmark favourite books and revisit them |
| 👤 Profile | Manage your account, photos and listings |
| 🤖 AI assistant | Optional server-backed book guidance with local catalog matching |
| 🔐 Authentication | Email/password login, verification and password recovery |
| 🛡️ Biometrics | Optional strong biometric app lock on supported Android 11+ devices |
| 🌗 Appearance | Light and dark themes, custom logo and coordinated startup screens |

## 📲 Download & install

<div align="center">

[![Download BookSwap APK](https://img.shields.io/badge/Download_BookSwap-APK-146B50?style=for-the-badge&logo=android&logoColor=white)](https://github.com/sourajit-01/BookSwap/releases/download/v1.0.0/BookSwap.apk)

[View all releases](https://github.com/sourajit-01/BookSwap/releases)

</div>

1. Download `BookSwap.apk` from the release once published.
2. Open the APK on your Android device and allow installation from that source if prompted.
3. Install BookSwap and sign in or create an account.

The marketplace depends on its configured Firebase services. The optional AI assistant requires additional server configuration.

## 🛠️ Tech stack

| Technology | Purpose |
| --- | --- |
| Flutter & Dart | Mobile application and UI |
| Material UI | Theming and interface components |
| Java | Native Android integration, biometrics and splash coordination |
| Firebase Authentication | Account authentication |
| Cloud Firestore | Listings, messages, offers and saved data |
| Firebase Storage | Book and profile images |
| Supabase Edge Functions | Optional AI assistant endpoint |
| Open Library | ISBN metadata lookup |

## 🚀 Run locally

```bash
git clone https://github.com/sourajit-01/BookSwap.git
cd BookSwap
flutter pub get
```

Configure your own Firebase project for the Android app before building, including the local `android/app/google-services.json` and matching FlutterFire options. Keep private credentials out of Git.

```bash
flutter run
```

For an optional configured AI assistant:

```bash
flutter run --dart-define=BOOK_AI_SUPABASE_ORIGIN=https://<project-ref>.supabase.co
```

Use the same define when building a release that needs the assistant. A plain release build without the setting leaves the assistant unconfigured.

### Build an Android APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

## 🔧 Backend setup & notes

- Review the Firestore and Storage rules before deploying to your own project. Test participant access, listing ownership and exchange permissions with separate accounts.
- Never use open security rules or place AI service keys in client code.
- See [AI setup](SUPABASE_AI.md), [setup guide](SETUP_GUIDE.txt), [UI redesign](UI_REDESIGN.md) and [verification notes](VERIFICATION.md).
- Android is the supported build target. Other platform scaffolds are retained.
- BookSwap does not collect in-app payments; the donation and exchange features are marketplace listing and handover flows.

## 📦 Release

| Item | Details |
| --- | --- |
| Version | v1.0.0 |
| Platform | Android |
| Package | APK |
| Release | Initial Android release |

## 🌱 Our vision

Make books accessible, reduce unnecessary waste and keep knowledge moving from one reader to the next.

## 👨‍💻 Developer

**Sourajit Mukherjee**

[![GitHub](https://img.shields.io/badge/GitHub-sourajit--01-181717?style=for-the-badge&logo=github)](https://github.com/sourajit-01)

## 📄 License

Distributed under the [MIT License](LICENSE).

---

<div align="center">

**📚 Keep stories alive.**

⭐ Star the repository if you find BookSwap useful!

</div>
