# Ceylon Odyssey

Ceylon Odyssey is a Flutter travel application for exploring Sri Lanka, planning
personal journeys, and enquiring about ready-made or tailor-made tours.

## Features

- Browse and filter published tour packages as a guest.
- View itineraries, package photography, accommodation details, and estimates
  in the selected display currency.
- Save travel details and submit ready-made tour applications for manual review.
- Submit tailor-made travel requests and view or withdraw the customer's own
  enquiries.
- Keep incomplete enquiry drafts in encrypted, account-scoped local storage.
- Manage packages and review enquiries through a verified-email administrator
  account with a trusted Firebase custom claim.
- Plan personal journeys and manage saved tours and traveller profile details.

Applications and requests are enquiries, not payments, confirmed reservations,
availability checks, or final quotations. Prices are estimates; see
[`docs/stage-e1.md`](docs/stage-e1.md) and
[`docs/stage-e2.md`](docs/stage-e2.md) for the data and workflow contracts.

## Run locally

Install Flutter and the project dependencies:

```sh
flutter pub get
```

For emulator-backed development, start only the local Firebase Auth and
Firestore emulators:

```sh
firebase emulators:start --only auth,firestore --project demo-odyssey
```

Seed the demonstration catalogue in another terminal:

```powershell
$env:FIRESTORE_EMULATOR_HOST = "127.0.0.1:8181"
$env:FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099"
$env:GCLOUD_PROJECT = "demo-odyssey"
node tool/firestore/seed.mjs --emulator
```

Run the app with the emulator flag only when those local emulators are running:

```sh
flutter run -d emulator-5554 --dart-define=ODYSSEY_EMULATOR=true
```

On Android, the emulator needs reverse mappings for ports `8181` and `9099`.
Never use synthetic emulator identities with production Firebase.

## Validation and release

```sh
flutter analyze
flutter test
firebase emulators:exec --only firestore --project demo-odyssey-rules "node --test tool/firestore/rules.test.mjs"
flutter build apk --debug
flutter build apk --release
```

The latest verified release APK is
`build/app/outputs/flutter-apk/app-release.apk`. Emulator journey instructions
are in `docs/stage-e2.md`; test screenshots and verification evidence are in
[`docs/evidence.html`](docs/evidence.html) and
[`docs/release-verification.md`](docs/release-verification.md).

## Firebase deployment status

The Firestore security rules were deployed to
`ceylon-odyssey-mobile-app` after the isolated 22-test emulator rules suite
passed. The existing Firestore index configuration was unchanged. No production
customer accounts, enquiry records, or tour-package records were created or
modified during verification. A production administrator claim has not been
assigned; it requires the designated administrator's confirmed email address.
