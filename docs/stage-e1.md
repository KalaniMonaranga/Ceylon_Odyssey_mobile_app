# Stage E.1 customer enquiries

This defines local schema version 1 for Stage E.1. Stage E.2 adds ready-made tour applications; the follow-on enquiry workflow adds tailor-made requests, customer enquiry history, and protected administrator review. A company decision only records the outcome of manual review. It carries no guarantee of accommodation, payment, or reservation.

## Data contract

Each collection uses a random 20-character Firestore document ID. All listed keys must be present. Optional text uses an empty string. Optional amounts, dates and estimates use null.

| Scope | Fields |
| --- | --- |
| Both collections | `id` (matches path), `ownerUid`, `schemaVersion`, `contact`, `arrivalDate`, `departureDate`, `durationDays`, `adults`, `children`, `specialRequirements`, `status`, `createdAt`, `updatedAt` |
| contact | `fullName`, `email`, `phone` (international format), `callingCode` (prefix including +), `countryOfResidence` |
| tourApplications | `packageId`, `packageVersion`, `packageTitle`, `displayCurrency`, `pricingSnapshot` |
| pricingSnapshot | `usdUnitCents`, `totalUsdCents`, `provenance`, `currency`, `unitMinor`, `totalMinor`, `rateSource`, `rateScaled`, `scale`, `rounding` |
| customTourRequests | `flexibleDates`, `destinations`, `interests`, `activities`, `accommodationPreference`, `transportationPreference`, `budgetMinor`, `budgetCurrency` |

Travel dates are future Firestore timestamps at UTC midnight. Use `calendarDay` on picker dates to preserve calendar components. Fixed dates include both endpoints and must match the duration (1–366 days). Flexible requests may omit either or both dates. The horizon is under 4,020 days. Allow 1–20 adults and 0–20 children. Customer contact details are self-reported. Ownership comes exclusively from Firebase Auth.

Package ID, version, title, duration, USD unit cents and provenance must match an active published package at creation. An unpriced package requires a null snapshot. Illustrative and company-approved base prices both produce estimates. The static app table has no live rate date. Its version is `demo-v1`, with 100 as scale and half-up rounding on the USD unit and total independently. Retain this table for historical decoding if introducing new rates. Reprice independently for a company quotation.

## Access and retries

- Use the account-scoped Riverpod providers after sign-in. A new enquiry gets one `newId()`. The action providers save the completed typed draft with that ID before sending. Sensitive drafts use encrypted platform-backed storage, scoped by Firebase project, service and customer UID. Legacy SharedPreferences drafts are migrated only after secure write/read verification and are retained if migration fails or conflicts. SharedPreferences remains available for non-sensitive preferences. Clear the draft explicitly after confirmation.
- Submit the same draft on retry. A transaction reads the ID, creates only if absent and checks identical content on replay. A fresh ID denotes a new request. An authenticated get of a missing random ID is permitted for the transaction. Existing records require ownership or verified admin access. Customer list queries must filter by `ownerUid`.
- Treat an exception, timeout or interrupted acknowledgement as unconfirmed. Preserve the draft and reconcile by ID. Only a server read without pending writes can return success. The read models use one-shot server queries. The action providers invalidate the matching owner query after a confirmed mutation.
- Customers can withdraw submitted or under-review records. Verified email plus a trusted boolean admin claim permits review of someone else's submitted enquiry, then approval or rejection from under review. Decisions and withdrawals are terminal. Updates only change status and server update time. Deletes are denied.

## Local verification

Run from the project root with the tool dependencies installed. The optional Android smoke test needs an existing single debug APK on emulator-5554, Android SDK tools and unused reverse ports 9099 and 8181. It temporarily replaces the app binary, restores it without clearing app data and removes its port mappings. Only use the test target with the demo emulators.

```sh
firebase emulators:exec --only firestore --project demo-odyssey-rules "node --test tool/firestore/rules.test.mjs"
flutter build apk --debug -t tool/enquiry_smoke.dart --dart-define=ODYSSEY_EMULATOR=true
firebase emulators:exec --only firestore,auth --project demo-odyssey "node tool/firestore/enquiry-smoke.mjs build/app/outputs/flutter-apk/app-debug.apk"
flutter build apk --debug
```
