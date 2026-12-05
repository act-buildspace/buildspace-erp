# Contributing

BuildSpace ERP is a Flutter app (Android and Windows only) on Firebase's free Spark plan. Read `PRODUCT.md` for what it is for and `DESIGN.md` for how it should look before changing anything.

## Branches

- `master` always builds and passes its tests.
- Work on a short-lived branch named `<type>/<short-topic>`, for example `feat/billing` or `fix/splash-redirect`.
- Merge into `master` when the checks below pass. Do not commit directly to `master` except for small docs changes.

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org): `type(scope): summary`.

- **Types:** `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `style`.
- **Scope** is the feature or layer, for example `billing`, `auth`, `shell`, `firebase`.
- Summary in the imperative, lower case, no full stop, under about 72 characters.
- One meaningful change per commit. A feature is usually several commits: domain, data, UI, tests.
- Do not add `Co-Authored-By` lines.
- Add a body only when the reason is not obvious from the diff.

## Before you commit

```powershell
flutter analyze
flutter test
```

If you changed `firestore.rules` or anything that writes to Firestore, also run the rules tests (needs Java 21 and the Firebase CLI):

```powershell
cd rules-tests
npm test
```

UI changes: check them on a phone-sized window and a wide Windows window, in light and dark on Android and light on Windows. Text must stay readable at larger system font sizes.

## Code layout

Feature-first, one folder per feature:

```
lib/features/<name>/{domain,data,application,presentation}
```

- `domain` is plain Dart with no Flutter or Firebase imports.
- `data` holds the real Firebase adapters. Each has an in-memory fake used by tests.
- `application` holds Riverpod providers.
- `presentation` holds screens and widgets.
- Who may do what lives only in `lib/core/access/access.dart` and `access-matrix.json`. Do not check roles anywhere else.

## Firebase and secrets

- Spark plan only: Auth and Firestore. No Cloud Functions, Storage or push messaging.
- Firestore rules are the real gate. A client-side check is never enough on its own.
- Never commit secrets. Local OAuth values live in `dart_defines.local.json` (gitignored); copy `dart_defines.example.json` to start.
- Keep reads narrow to stay inside the daily quota: paginate, avoid listening to whole collections.

## Style

- Professional, soft, flat and monochrome with the amber accent. No gradients, no decorative styling.
- Plain sentence-case wording in the UI. Say what happened and what to do next.
- Remove narrating comments and unnecessary defensive code before committing.
- Local tooling (`.agents/`, `brand assets/`, `.vscode/`) is not versioned.
