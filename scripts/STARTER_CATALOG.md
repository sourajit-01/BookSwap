# Shared Campus Shelf

The six sample books are shown from the bundled catalog first. BookSwap then reads the authenticated, read-only Firestore collection `starter_books`; stable IDs ensure the server and bundle cannot create duplicate cards. Regular member listings stay in `books`. Samples don't have owners and can't be bought, exchanged, donated, or messaged through the app. Signed-in members can save them.

The bundled original-style artwork reconstructs the reference's title, colors, and arc motif without cropping listing badges or claiming the images are photographs. Ordering and visible authors, cover titles, listed prices and discount labels follow the supplied screenshots. The screenshot crops out the authors, condition and offer terms for Stories After Sunset and Everyday Economics; those samples therefore show no price or invented author. The screenshot shows ₹425 and 46% off for Calculus Made Clear but not the original price. Book categories not visible in the image are inferred subject groupings.

## Preview the seed

Run this in the project directory. It does not connect to Firebase or perform any writes:

```sh
node scripts/seed-starter-books.cjs
```

## Apply once to an authorised Firebase project

1. Confirm the Firebase project ID and deploy the reviewed Firestore rules for this repository. Those rules permit authenticated starter reads but deny client writes.
2. Install the separate Admin SDK used by the seed: `npm install --prefix scripts`.
3. Sign in via your own [Application Default Credentials](https://cloud.google.com/docs/authentication/provide-credentials-adc) or use an already authorised environment. Do not save credentials inside the repo.
4. Run `node scripts/seed-starter-books.cjs --apply --project YOUR_PROJECT_ID`. The script only tries to create missing stable IDs in `starter_books` and never alters member data or replaces an existing document.
5. Re-run the same command to confirm 0 added and 6 existing. For a local test, use the Firestore Emulator and set `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080` before passing an emulator project ID.

No shared seed is added by the mobile application. A fresh account can still preview and save these reference titles before the Admin seed runs.
