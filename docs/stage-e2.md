# Stage E.2 ready-made tour applications

Stage E.2 connects the tour details screen to a three-step application flow: travel details, customer information, and review/consent. Guests can browse packages; applying resumes the selected package after authentication. Submission uses the authenticated customer's account-scoped repository and reports success only after a server-confirmed read. This is a manual-review enquiry, not a reservation or payment.

Drafts use encrypted platform-backed storage scoped by Firebase project, service, and customer UID. Legacy SharedPreferences drafts are migrated after secure write/read verification and removed only after successful migration. Storage errors preserve the legacy copy and are surfaced to the customer. Incomplete and failed submissions remain local drafts; offline work is not described as submitted. Retrying uses the same application ID, and the repository transaction rejects changed-content replays rather than creating a duplicate.

Prices are estimates in integer minor units, based on the displayed package price and selected display currency. The departure date is calculated from the package duration. No child discount, availability, accommodation, final quotation, payment, or confirmed booking is implied. Local traveller-profile details are not uploaded without customer consent.

## Emulator journey

Use only Firebase emulators and an Android debug emulator. The setup seeds a synthetic verified account in the Auth emulator; the journey submits to the Firestore emulator and checks for one server-confirmed application. It labels the confirmation as test evidence. No production accounts or records are created.

1. Start the Firestore and Auth emulators using the `demo-odyssey` project and ports in `firebase.json`:

   ```text
   firebase emulators:start --only firestore,auth --project demo-odyssey
   ```

2. In another PowerShell terminal, seed the local tour fixtures:

   ```powershell
   $env:FIRESTORE_EMULATOR_HOST = "127.0.0.1:8181"
   $env:FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099"
   $env:GCLOUD_PROJECT = "demo-odyssey"
   node tool/firestore/seed.mjs --emulator
   ```

3. Create a unique synthetic Auth-emulator identity. The password is read from the test-only constant without printing it:

   ```powershell
   $source = Get-Content "integration_test/tour_application_journey_test.dart" -Raw
   $env:STAGE_E2_TEST_PASSWORD = [regex]::Match($source, "const _testPassword = '([^']+)'").Groups[1].Value
   $env:STAGE_E2_TEST_EMAIL = "stage-e2-$([guid]::NewGuid().ToString('N'))@example.invalid"
   node tool/firestore/seed-e2-account.mjs
   ```

4. Configure `adb reverse tcp:8181 tcp:8181` and `adb reverse tcp:9099 tcp:9099`.
5. Run, passing the synthetic email as a Dart define:

   ```text
   flutter drive --driver=test_driver/integration_test.dart --target=integration_test/tour_application_journey_test.dart -d emulator-5554 --dart-define=ODYSSEY_EMULATOR=true --dart-define=STAGE_E2_TEST_EMAIL=<the-email-created-above>
   ```

Screenshots are written to `artifacts/stage-e2/screenshots/`. Do not run this journey against production Firebase or while another test is using the same emulator/device. Remove mappings with `adb reverse --remove tcp:8181` and `adb reverse --remove tcp:9099` after the run.
