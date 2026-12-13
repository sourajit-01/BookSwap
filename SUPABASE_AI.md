# BookSwap AI on Supabase

BookSwap's sign-in, listings, and saved chat history still use Firebase. The app does not need a Gemini key, a Supabase service key, or a debug App Check token for this assistant route.

Configure only a public Supabase project origin:

```sh
flutter run --dart-define=BOOK_AI_SUPABASE_ORIGIN=https://<project-ref>.supabase.co
```

Release builds use the same flag and route. An empty setting leaves the assistant unconfigured. The older Firebase Functions source in this archive is retained for history; do not deploy it for this setup.

The app posts only a fixed topic ID to `/functions/v1/bookswap`. The server verifies the signed-in Firebase user's ID token (project `book-swap-3bd95`) and verified email before generation. Gemini never receives the Firebase token, raw question, chat history, or catalog. The app matches visible listings and starter books separately and keeps the existing owner's saved chat thread in Firestore.

Supported general topics: engineering textbook budgets, beginner programming books, donating textbooks, writing used-book descriptions, and how to use BookSwap. Responses are general guidance, not live listings; catalog cards below replies are matched separately in the app.
