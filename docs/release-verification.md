# Release verification

## Automated checks

| Check | Result |
| --- | --- |
| `flutter analyze` | Passed; no issues found |
| `flutter test` | Passed; 101 tests |
| Firestore emulator security tests | Passed; 22 tests |
| `flutter build apk --release` | Passed; APK at `build/app/outputs/flutter-apk/app-release.apk` |
| `flutter build web` | Passed during the web compatibility fix |
| `git diff --check` | Passed |

The Android emulator journeys for ready-made applications, tailor-made
requests/history, and administrator package/enquiry management passed against
the isolated `demo-odyssey` Auth and Firestore emulators. The web administrator
route was also checked in a browser: an unauthenticated account was denied,
the synthetic verified administrator could sign in, and package, tour
application, and tailor-made request panels loaded. A test enquiry status
transition was confirmed in the emulator.

All emulator-backed records and identities are synthetic test data. They are
not production submissions.

## Production boundaries

- Firestore security rules were deployed to `ceylon-odyssey-mobile-app` only
  after the isolated rules suite passed.
- Firestore indexes were not changed or redeployed.
- Production tour documents, customer accounts, and enquiry records were not
  created or modified.
- No production administrator claim has been assigned. Confirm the
  administrator's intended email before enabling that account.
- The release does not provide payments, confirmed bookings, automatic
  availability, email notifications, or promised response times.

## Screenshot evidence

The [Stage E.2 screenshot gallery](evidence.html) contains the Android emulator
screenshots for package details, guest continuation, sign-in, travel and
customer details, offline draft, review, confirmation, and normal production
mode catalogue browsing. The test submission screens are emulator evidence.
