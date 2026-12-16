# GameZone

GameZone is a Flutter gaming discovery and community app. It uses Firebase Authentication, Cloud Firestore, Provider, and the RAWG games API.

## Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`.
- A Firebase project with Email/Password Authentication and Cloud Firestore enabled.
- A RAWG API key from https://rawg.io/apidocs.

## Local setup

1. Install Flutter and run `flutter pub get`.
2. Create a `.env` file in the project root (the file is already listed as a Flutter asset):

   ```dotenv
   RAWG_API_KEY=your_rawg_api_key_here
   ```

3. Keep the `.env` file private. Do not commit a real API key to a public repository. `.env.example` is a template only.
4. Confirm `lib/firebase_options.dart` and `android/app/google-services.json` belong to the Firebase project you intend to use.
5. In Firebase Console, enable **Authentication → Sign-in method → Email/Password** and create a **Cloud Firestore** database.
6. From the project root, deploy the included Firestore rules and indexes with the Firebase CLI:

   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```

7. Run the app:

   ```bash
   flutter run
   ```

The app reports a clear RAWG API-key error when `RAWG_API_KEY` is missing or blank.

## Main features

- Email/password registration, login, password reset, and logout.
- Game discovery through RAWG: popular, trending, upcoming, search, filters, and pagination.
- Per-account game favorites stored under `users/{uid}/favorites`.
- Community posts, likes, and comments stored in Firestore.
- One-to-one chats with unread counts and read receipts.
- Editable username and profile image URL.

## Suggested verification checklist

1. Register two different accounts and confirm each receives a `users/{uid}` document.
2. Sign out and sign in as the second account; confirm the profile and favorites are account-specific.
3. Add and remove a favorite, then verify it remains after restarting and signing in again as the same user.
4. Create a community post, like/unlike it from both accounts, and add a comment.
5. Start a chat between the two accounts; send messages in both directions and verify unread/read indicators.
6. Test the app with the RAWG key removed to confirm the missing-key error state, then restore the key and test loading, empty, and network-error states.

## Android build

For a local debug APK:

```bash
flutter build apk --debug
```

For a signed release APK, configure a private Android upload/release keystore and signing configuration first. The checked-in Gradle configuration currently uses the debug signing key for release builds and is not suitable for store distribution.

## Firebase security

`firestore.rules` limits user profile writes to the owning account, scopes favorites to their owner, restricts chat access to participants, and validates the post/like/comment/message operations used by the app. Review these rules against any future schema changes before deploying them to a production Firebase project.
