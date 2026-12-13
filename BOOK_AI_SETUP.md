# BookSwap AI Assistant

The app uses real Gemini responses only after you configure a Firebase HTTPS function. No AI secrets live in Flutter. The assistant shows a clear unavailable state if the endpoint is missing.

## Connect it

1. In your existing BookSwap Firebase project, confirm Authentication and production-mode Firestore. Users need a verified email. Do not reset your Firebase project or enable unauthorized billing.
2. Cloud Functions generation 2 requires the Blaze plan. See [Firebase pricing](https://firebase.google.com/pricing) first. Gemini has separately managed quotas and pricing. Set Google Cloud budget alerts and review Gemini limits.
3. With Node 22 and the Firebase CLI, from the BookSwap folder:

    ```sh
    npm --prefix functions ci
    npm --prefix functions test
    firebase login
    firebase functions:secrets:set GEMINI_API_KEY --project YOUR_EXISTING_FIREBASE_PROJECT_ID
    firebase deploy --only functions:bookAssistant --project YOUR_EXISTING_FIREBASE_PROJECT_ID
    ```

    Never put an AI API key in Flutter or a Git-tracked dotenv file. The default is [Gemini 3.5 Flash-Lite](https://aistudio.google.com/docs/models/gemini-3.5-flash-lite). To override the default, set `BOOK_AI_MODEL` in an ignored `functions/.env.YOUR_EXISTING_FIREBASE_PROJECT_ID`, then redeploy. See [Firebase secret parameters](https://firebase.google.com/docs/functions/config-env).

4. Deploy the companion Firestore rules using the project owner’s standard release process. They authorize only the authenticated owner to read, update or delete one thread at `users/{uid}/assistant_threads/default`. The Functions runtime alone can write quota counters. Preserve your existing rules for marketplace functions.
5. Copy the HTTPS function URL printed by the deploy and launch:

    ```sh
    flutter run --dart-define=BOOK_AI_URL=https://us-central1-YOUR_EXISTING_FIREBASE_PROJECT_ID.cloudfunctions.net/bookAssistant
    ```

    Use the same Dart define when building a release APK. A URL is not a secret, but don't use a URL from a different Firebase project.

## What it does

- Verifies a Firebase ID token and email status on each request, then applies 15 questions per user and 250 per project per UTC day.
- Reads bounded subsets of the `books` and `starter_books` collections. It filters hidden, closed and invalid listings, scores title/author/category terms, applies an explicit rupee budget, and marks sample catalog results as samples.
- Sends only selected public book labels and prices and the conversation text needed to answer. It does not send document IDs, seller IDs, seller names, phone numbers, photos, exact locations, or listing descriptions to Gemini. If you type personal data in your question, that is sent too, so don't enter secrets or personal details.
- Saves the most recent 20 private turns. Clear History deletes the Firestore thread. Answers and availability are only guidance; confirm details in Explore.
- Unit tests cover payload limits, whitelisted fields, unavailable listings, INR budgets, and starter labels. Live Gemini and Android flows require the configured project.

For production, consider enabling Firebase App Check and adapting the endpoint to verify an App Check token in addition to Auth. A busy catalog should replace the bounded keyword-search subset with a dedicated indexed search rather than lifting protections without load testing.
