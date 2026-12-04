# 📚 BookSwap

### 📱 A Smart & Simple Book Exchange App

BookSwap is a modern **book marketplace application built with Flutter and Firebase**.
It helps students discover, buy, sell, and exchange pre-owned academic books within their community.

By connecting readers with book owners, BookSwap makes it easier to find affordable study materials and give unused books a new purpose.

---
## 🚀 Why BookSwap?

Academic books can be expensive, and many remain unused after a semester ends. BookSwap brings students together to make second-hand books easier to discover and exchange.

From textbooks to reference materials, students can browse available listings and connect directly with sellers.

---

## ✨ Key Features

### 📚 Buy, Sell & Exchange Books
Discover second-hand books or create listings for books you want to sell or exchange.

### 🔍 Book Search & Filtering
Find books by title or author and browse listings by category.

### 📷 Book Listings
Create listings with book details, condition, price, location, and optional photos from the camera or gallery.

### ❤️ Saved Books
Save interesting listings to your favorites and revisit them later.

### 👤 User Authentication
Register and sign in using email and password with Firebase Authentication.

### 📧 Contact Seller
Reach out to book owners directly through email to discuss purchases or exchanges.

### 🎨 Modern UI
Enjoy a Material 3 interface with light and dark theme support.

### ⚡ Firebase Powered
Keep book listings and saved books synchronized using Cloud Firestore, with book photos stored in Firebase Storage.

---
## 🧩 Core Modules

| Module | Description |
|--------|-------------|
| 🏠 Home | Explore recent listings, search for books, and filter by category |
| 📖 Book Details | View book information and contact the seller |
| ➕ Sell | Publish new listings for sale or exchange |
| ❤️ Saved | Access your favorite book listings |
| 👤 Profile | View account details and edit or delete your own listings |
| 🔐 Authentication | Create an account, sign in, and sign out |

---
## 🛠️ Technology Stack

- **Flutter** — UI & Application Framework
- **Dart** — Programming Language
- **Firebase Authentication** — User Account Management
- **Cloud Firestore** — Cloud Database
- **Firebase Storage** — Book Image Storage
- **Material 3** — UI Design System
- **Android Studio** — Development Environment
- **Git** — Version Control
- **GitHub** — Source Code Management

---

## 📱 Screens

### Login & Sign Up
Create an account or sign in to access the marketplace.

### Home
Browse recent book listings and discover books using search and categories.

### Book Details
View listing information, save a book, and contact its owner through email.

### Sell Books
Add a book for sale or exchange, with an optional photo and relevant details.

### Saved Books
Revisit your favorite listings from a dedicated screen.

### Profile
View account information and manage your own book listings.

## 🚀 Getting Started

### Prerequisites

Make sure you have the following installed:

- [Flutter](https://flutter.dev/)
- [Android Studio](https://developer.android.com/studio)
- [Firebase CLI](https://firebase.google.com/docs/cli)
- Android Emulator or a physical Android device
- A Firebase project

### Installation

Clone the repository:

```bash
git clone https://github.com/sourajit-01/BookSwap.git
cd BookSwap
flutter pub get
```

### Firebase Configuration

- Create a project in the [Firebase Console](https://console.firebase.google.com/).
- Enable Email/Password authentication, Cloud Firestore, and Firebase Storage (a Blaze billing plan may be required for Storage).
- Publish the included `firestore.rules` and `storage.rules` in their respective Firebase Rules tabs.
- Sign in to Firebase and configure the application for your own project:

```bash
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

### Run the Application

Connect an Android device or start an emulator, then run:

```bash
flutter run
```
