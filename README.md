# SmartWaybill (Flutter + Firebase)

SmartWaybill is a logistics mobile app with real Firebase authentication, Firestore-backed data, and functional navigation across Home, Reports, Deliveries, Notifications, and Profile.

## Implemented in this version

- Firebase Auth:
  - Email/password sign up + sign in
  - Google sign in (`Continue with Google`)
  - Automatic verification email on registration
  - Sign out + auth session persistence across app restart
- Firestore as main database:
  - User profile document in `users/{uid}`
  - Fields include `uid`, `name`, `email`, `avatar`, `phone`, `email_verified`, `additional_data`
- Functional app flow:
  - Auth gate in `lib/main.dart` routes logged-in users to app shell
  - Bottom navigation tabs: Home, Reports, Deliveries, Notifications, Profile
  - Profile updates (name/email/password/phone) write to Firebase
  - Deliveries status updates write back to Firestore
- Error handling:
  - Common Firebase auth errors mapped to user-friendly messages
  - Network/auth failures handled without app crash
- AI modules:
  - Stub services for OCR, matching, translation, delay prediction, behavior analytics, data unification

## Project structure (main app)

```text
lib/
  main.dart
  firebase_options.dart
  app/
    bloc/
    data/repositories/
    data/services/
    models/
    view/
```

## Firebase setup

1. Create Firebase project.
2. Add Android app (`applicationId` must match `android/app/build.gradle.kts`).
3. Download `google-services.json` and place it in:
   - `android/app/google-services.json`
4. Add iOS app in Firebase and include `GoogleService-Info.plist` in Xcode if you build for iOS.
5. Ensure `lib/firebase_options.dart` is generated and valid for your project:
   - `flutterfire configure`

## Firestore data model (minimum)

```text
users/{uid}
  uid: string
  name: string
  email: string
  avatar: string?
  phone: string?
  email_verified: bool
  additional_data: map
  created_at: timestamp
  updated_at: timestamp

users/{uid}/shipments/{shipmentId}
users/{uid}/notifications/{notificationId}
```

## Firestore security rules (starter)

```txt
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

Deploy rules:

```bash
firebase deploy --only firestore:rules
```

## Run locally

```bash
flutter clean
flutter pub get
flutter run
```

## Run without billing (Firebase Emulator)

```bash
firebase emulators:start --only auth,firestore
```

In another terminal:

```bash
flutter run --dart-define=USE_FIREBASE_EMULATOR=true
```

For a real Android device (USB), also pass your Mac IP:

```bash
flutter run --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=<YOUR_LOCAL_IP>
```

## Build APK for real Android device

```bash
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Notes

- Firebase keeps auth session by default on mobile; users remain logged in after restart.
- This app version does not store user profile data in custom local storage.
- If Google sign-in fails, verify:
  - SHA-1/SHA-256 fingerprints are added in Firebase project settings
  - Google sign-in is enabled in Firebase Authentication providers
  - `google-services.json` matches your package name

## End-to-end checklist (pitch criteria)

- Authentication:
  - Email/password sign-up + sign-in
  - Google sign-in
  - Verification email sent on registration
  - Sign-out and persistent session after restart
- Firestore-backed data:
  - User profile stored in `users/{uid}` (no custom local profile storage)
  - Shipments CRUD in `users/{uid}/shipments`
  - Notifications read/update in `users/{uid}/notifications`
- Main flow:
  - Login → Home (Dashboard) → Reports/Deliveries/Notifications/Profile all accessible via bottom nav
  - Create shipment in Reports, update status in Deliveries, delete shipment in details
  - No mock-only flow for primary logistics task

## Custom app icon (Android/iOS)

1. Put your icon file at `assets/app_icon.png` (1024x1024 recommended).
2. Replace Android launcher icons in:
   - `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
3. For iOS, replace AppIcon set in Xcode (`ios/Runner/Assets.xcassets/AppIcon.appiconset`).

## Publish to GitHub

```bash
git init
git add .
git commit -m "SmartWaybill Firebase auth and end-to-end flow"
git branch -M main
git remote add origin <your-repo-url>
git push -u origin main
```
