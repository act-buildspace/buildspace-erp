<p align="center">
  <img src="assets/brand/buildspace_logo.png" alt="BuildSpace Robotics Center" height="96">
</p>

# BuildSpace ERP

Inventory, projects, component requests, reports and billing for the
BuildSpace Robotics Center, run by Akanksha Charitable Trust.

One app for 20 to 50 club members on **Android** and **Windows**, built with
Flutter and Firebase, designed to run on the free Firebase Spark plan.

## Status

| Area | State |
|---|---|
| Sign-in (Google, Android and Windows), approval gate, roles | Done |
| Responsive shell, command palette, keyboard shortcuts, notifications | Done |
| People and access management (admin) | Done |
| Role-based Home | Done, stat cards fill in as modules land |
| **Billing** | In progress |
| Inventory and stock ledger | Planned |
| Projects (Kanban) | Planned |
| Component requests | Planned |
| Reports | Planned |

Read [PRODUCT.md](PRODUCT.md) for what the app is for and
[DESIGN.md](DESIGN.md) for how it should look and feel.

## Roles

| Role | Can do |
|---|---|
| Admin | Everything, including approving people, issuing bills and marking them paid |
| Project lead | Projects, approving requests, drafting bills |
| Member | Browse inventory, raise requests, work on assigned projects, write reports |
| Pending | Sees a waiting screen until an admin approves them |

Who may do what is defined in one place, `lib/core/access/access.dart`, and
mirrored in `access-matrix.json`, which the security rules tests also read.

## Tech

- Flutter 3.44 and Dart 3.12, Riverpod for state, go_router for navigation
- Firebase Authentication (Google) and Cloud Firestore, region `asia-south1`
- No Cloud Functions, Storage or push messaging. Firestore security rules are
  the real gate; the app writes with transactions and batches.
- Files go to Google Drive. Bill PDFs are archived locally and on Drive.

```
lib/
  app/         theme, router, responsive shell, navigation
  core/        access rules, authentication
  features/    <feature>/{domain,data,application,presentation}
  shared/      widgets used by more than one feature
rules-tests/   Firestore security rules tests (Node, emulator)
```

## Getting started

**Prerequisites:** Flutter 3.44 or newer, and for Android builds JDK 21. The
rules tests need Node.js, the Firebase CLI and Java 21.

```powershell
flutter pub get
```

### Configure sign-in

The app is wired to the project's Firebase configuration in
`lib/firebase_options.dart`. Windows sign-in uses a Google **Desktop** OAuth
client. Copy the example file and fill in your own values:

```powershell
Copy-Item dart_defines.example.json dart_defines.local.json
```

`dart_defines.local.json` is gitignored. Never commit it.

### Google Drive copy of bills

Every issued bill is also uploaded to the Drive of the trust account
`actbuildspace@gmail.com`, whoever issues it, as
`Bills/<year>/<month>/<BillNo>_<Name>.pdf`. The app only uses the `drive.file`
scope, so it can see only files it created.

One-time Google Cloud setup (project number `225189646759`):

1. **APIs & Services, Library**: enable **Google Drive API**.
2. **OAuth consent screen, Data access**: add the scope
   `.../auth/drive.file` (non-sensitive). While the app is in Testing, add
   `actbuildspace@gmail.com` as a **test user**. In Testing mode Google expires
   refresh tokens after 7 days, so **publish the app** (In production) to keep
   the connection.
3. Uses the Desktop OAuth client already in `dart_defines.local.json`. Build
   **Android with the same defines** (`--dart-define-from-file`), because the
   app refreshes the Drive token with that client on every platform.

One-time connection: on Windows, an admin opens **Billing, Bill settings,
Google Drive**, chooses **Connect actbuildspace@gmail.com** and signs in with
that account. The refresh token is saved in Firestore at `settings/drive`
(admin read and write only). After that, any admin on Android or Windows
uploads to that Drive with no sign-in.

### Run

Android (phone connected or emulator running):

```powershell
flutter run -d <device-id>
```

Windows:

```powershell
flutter run -d windows --dart-define-from-file=dart_defines.local.json
```

The first sign-in from an address listed as a bootstrap admin in
`firestore.rules` becomes an admin. Everyone else starts as pending until an
admin approves them under **Admin**.

## Checks

```powershell
flutter analyze
flutter test
```

Security rules tests (start the emulator and run the suite):

```powershell
cd rules-tests
npm install
npm test
```

## Contributing

Branch from `master`, use Conventional Commits, and run the checks above
before committing. Details are in [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

Internal software of Akanksha Charitable Trust. All rights reserved.
