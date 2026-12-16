# Stage D · Cloud Firestore

The production target is `ceylon-odyssey-mobile-app`, database `(default)`. Firebase Core and Auth keep their existing Android client configuration. The emulator review build uses a separate named Firebase app for both the catalogue and Authentication. Ordinary builds use the existing default Firebase app for both.

### Stage D.2 production verification · 16 December 2026

After the reviewed rules deployment and import, a read-only production query for published, active packages returned seven documents with 71 itinerary days. Each package's day count matched its duration. Earlier empty-database observations predate the import.

At commit `58ba3a6`, running `flutter run -d emulator-5554` without an emulator define showed tours on Home and Tours with no offline notice. “Illustrative demo only” describes the published content. “Offline preview” identifies bundled data and can appear when the Firebase emulator build cannot reach its local services.

All 29 tests passed across `firestore_catalogue_test.dart`, `tour_catalog_widget_test.dart` and `tour_package_repository_test.dart`, including offline fallback and server recovery.

## Data contracts

| Path | Fields and policy |
| --- | --- |
| `tourPackages/{id}` | The path ID must match the existing stable `id`. Schema 2 contains `title`, `summary`, `description`, `categoryIds`, integer `durationDays`, `nights`, `version`, optional `displayOrder`, `coverImageReference`, `transportation`, `inclusions`, `exclusions`, `days`, `departures`, `pricing`, `status`, `archiveStatus`, `contentProvenance`, and Firestore timestamps `createdAt`, `updatedAt`, `publishedAt`. Only public-safe fields belong on a published document. |
| `users/{uid}` | Full profile with `fullName`, Auth-bound `email`, `countryOfResidence`, `nationality`, `phoneNumber` (empty or international digits with +), `preferredCurrency`, `preferredLanguage`, immutable `createdAt` and server `updatedAt`. Owner-only single-document reads, creates and updates. No list, deletion, roles or client-controlled ownership. |
| `companySettings/public` | Optional public information, limited to displayName, website, publicEmail and publicPhone. Only verified administrators write. No sample contact details are seeded. |
| `companySettings/private` | Verified administrator reads only. Provision through a trusted environment. Never store credentials here. |
| `tourApplications/{id}` | Reserved and denied. Proposed fields are ownerUid, packageId, packageVersion, arrivalDate, departureDate, travellerCount, pricingSnapshot, status, createdAt, updatedAt and schemaVersion. The snapshot records original USD cents, unit and total minor amounts, currency, provenance, scaled rate, rate date, scale and rounding. |
| `customTourRequests/{id}` | Reserved and denied. Proposed fields are ownerUid, arrivalDate, departureDate, adults, children, destinations, interests, accommodationPreference, budget (minorUnits and currency), specialRequirements, contact (name, email and international phone), status, createdAt, updatedAt and schemaVersion. |

Calendar dates are YYYY-MM-DD. Future application ownership, initial status and timestamps must be validated before any submission path is enabled. Both request forms remain local drafts.

The ordered days contain dayNumber, title, description, stops and optional overnightAccommodation. Stops preserve sequence, type, stable ID, optional destinationId, imageReference, coordinates (latitude and longitude), time and externalMapUrl. Accommodation has name, address, confirmation and optional map, coordinates and image. The import keeps existing map links and uses local area photos. It does not infer coordinates or claim hotel reservations. Prices preserve integer samplePricePerTravellerCents, currencyCode USD, provenance and optional LKR pricing metadata. The ten local display rates remain demonstration rates.

## Runtime and trust boundaries

Home, Tours, details and Saved share one Riverpod listener filtered by `status == published` and `archiveStatus == active`. Search, sorting, facets and price conversion run locally. The indexed equality fields use automatic indexes. Large unqueried fields have index exemptions. Firestore bills document reads, including applicable reconnects. No scheduled polling, paid services, Functions or Storage are required.

The SDK persists public documents on Android. Cache snapshots get a three-second grace period for server confirmation. While waiting for sync, Android network validation distinguishes an offline device from an unconfirmed Firebase connection. The app checks again every five seconds while displaying fallback data. Cached tours take priority over labelled bundled examples. A marker scoped to app, project and database preserves an intentionally empty server catalogue until the next nonempty server result. Server snapshots automatically clear the connection notice. Temporary unavailable and deadline errors retry after the listener closes. Permission errors surface to the user. Cached prices and availability require confirmation.

The original local traveller profile stays in the device guest slot. Signed-in local profiles use separate UID keys. There is no automatic migration or upload. The optional cloud adapter checks the current UID, requires explicit consent for writes and uses server reads and transactions. No cloud profile screen or background sync is enabled. Local journeys, favourite lists, theme and currency remain device preferences. Only a verified Firebase token with boolean admin=true authorizes tour management. Archive tours instead of deleting them. Rules do not filter individual fields from readable documents.

## Review locally

From the project root, use Flutter, Dart, Node, Java and Firebase CLI. On Windows use npm.cmd and firebase.cmd if PowerShell blocks scripts.

```sh
flutter pub get
npm ci --prefix tool/firestore --ignore-scripts
node tool/firestore/seed.mjs
firebase emulators:start --only firestore,auth --project demo-odyssey
```

In another terminal run `node --test tool/firestore/rules.test.mjs`. Tests clear only the isolated demo-odyssey-rules namespace at loopback port 8181. For an Android review, start with a fresh emulator and no reverse mapping. For isolated sign-in tests, map `adb reverse tcp:9099 tcp:9099`. Run `flutter run --dart-define=ODYSSEY_EMULATOR=true`. Verify the fallback, then connect using `adb reverse tcp:8181 tcp:8181`. Verify the empty catalogue before seeding.

```powershell
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8181'
node tool/firestore/seed.mjs --emulator
node tool/firestore/seed.mjs --emulator
```

The repeat should skip all existing IDs. Remove the mapping with `adb reverse --remove tcp:8181`, force-stop and reopen the app without clearing its data, then inspect cached details. Restore the mapping to check refresh. An ordinary build uses the configured Firebase project and may receive permission errors until the reviewed rules are deployed.

## Production handoff

Review the rules, index exemptions and preview before any live action. Deploy the reviewed rules and indexes to the explicit production target separately. The default seed mode has no Firebase connection. The optional production mode requires the exact arguments `--apply-reviewed ceylon-odyssey-mobile-app`, no emulator environment variable, and authorized Application Default Credentials outside the repository. Admin SDK calls bypass client rules. Use a least-privilege create-only operator. The utility uses atomic document create, skips ALREADY_EXISTS and stops on other failures. Rerun after a partial failure. It never updates, replaces or deletes an existing document. Review and publish real company content separately.
