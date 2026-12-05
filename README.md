# BuildSpace ERP

Club ERP and billing for BuildSpace Robotics Center (Akanksha Charitable Trust).
Flutter app for Android, iOS, Windows and macOS, backed by Firebase.

Status: **Phase 0 (foundation)**. Theme, responsive shell, role-based routing,
Google login on mobile, and the security-rules and Cloud Functions scaffold are
in. Inventory, projects, requests, billing and reports come in later phases.

## Run the app

```powershell
flutter pub get
flutter run -d windows
```

Without a Firebase project the app opens on the login screen with a setup
notice. Sign-in works once Firebase is connected (below).

## Firebase setup (one time)

1. Create a Firebase project and upgrade it to the **Blaze** plan (Cloud
   Functions need it).
2. Enable **Authentication, Google** as a provider. Add the Android SHA-1 and
   iOS bundle ID when you build for those platforms.
3. Create a **Firestore** database and a **Storage** bucket.
4. Install the tools, then link the app:
   ```powershell
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure
   ```
   `flutterfire configure` replaces `lib/firebase_options.dart`.
5. Copy `functions/.env.example` to `functions/.env`. The email in it becomes
   the first Admin on first sign-in. Everyone else starts as pending.
6. Deploy the backend:
   ```powershell
   npm --prefix functions install
   firebase deploy --only firestore,storage,functions
   ```

## Roles

| Role | Access |
|---|---|
| Admin | Everything, including approving users |
| Project lead | Projects, billing, approvals for their projects |
| Member | Assigned projects, requests, read-only inventory |
| Pending | Waiting screen only |

Roles are a Firebase Auth custom claim set by Cloud Functions. Clients cannot
write them. Routes are also guarded in the app, but the security rules are the
real gate.

## Checks

```powershell
flutter analyze
flutter test
npm --prefix rules-tests install
npm --prefix rules-tests test   # needs Firebase CLI and Java
```

## Known gaps in Phase 0

- Desktop (Windows and macOS) Google sign-in is not built. The
  `google_sign_in` plugin does not support them, so it needs a browser
  loopback flow.
- The Inter font is not bundled yet. The platform default font is used.
- The admin approval screen is not built. Until it is, approve users by
  calling the `setUserRole` function.
