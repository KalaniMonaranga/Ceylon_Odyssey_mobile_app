# Stage D.1 production readiness review

15 December 2026 · Ceylon Odyssey · Base commit `488d16873255713094163c649fc6bdced66751b9`

**Decision — ready for approval of the reviewed seven-package release. Hold deployment and import until explicitly approved.** No production changes, test accounts, billing changes, commits or pushes were made. The code is uncommitted. This report includes the complete proposed rules and indexes at the end.

## Production baseline

| Check | Evidence |
| --- | --- |
| Project | `ceylon-odyssey-mobile-app` in firebase.json, the Android client configuration, Dart options and seed target. Firebase CLI 15.40.0 returned the same project in the live database name. |
| Database | `(default)`, Standard, Firestore Native, `asia-south1` ([Mumbai](https://firebase.google.com/docs/firestore/locations)). Realtime updates enabled. |
| Billing | Database freeTier true and Cloud Billing billingEnabled false, consistent with Spark. No paid infrastructure needed. |
| Current production security | Deny all. Active ruleset `projects/ceylon-odyssey-mobile-app/rulesets/77af39e1-74f3-423d-a6e2-67bf8350ac48`. Live source SHA-256 `ecf30f940747dcc3c5ba4993093e9a11ac9fc5df7e14b2a1512d2446923d84eb`. |
| Data | Read-only collection checks found zero tourPackages and zero companySettings documents, no additional pages. No customer profiles were inspected. |
| Indexes | Live custom indexes and field overrides were both empty. Proposed exemptions remove automatic indexing of days, departures and description for tourPackages. Status and archiveStatus retain automatic indexing. No custom composite index is proposed. Verify the exact guest query after deployment. |
| Emulator separation | Both emulator connections require kDebugMode and ODYSSEY_EMULATOR=true, plus a named demo-odyssey Firebase app. Release and profile builds cannot select this branch. A normal debug build targets production. The seed utility separately checks its target and refuses live mode with FIRESTORE_EMULATOR_HOST set. |
| Credential review | Filename and content scans of tracked and nonignored workspace files and targeted patterns across nine reachable commits found no private keys, service accounts, signing passwords or private access tokens. Matches were Firebase client identifiers and synthetic auth tests. This is a pattern-based check, not a guarantee against every possible secret. [Firebase client key guidance](https://firebase.google.com/docs/projects/api-keys). |

## Security findings

- Guest and customer reads of tours require both published status and active archive status. The repository supplies both predicates. Unfiltered and partially constrained queries fail. Guests, customers and unverified or invalid admins cannot create, update or delete packages. Even verified administrators cannot delete. Use archive status.
- Tour management requires a signed-in Firebase identity with email_verified and admin both boolean true. Neither a profile field nor a string claim grants this role. Only a trusted backend or authorized operator may provision claims.
- Users may get, create and update only their UID document. Lists, deletion, foreign UID access and role or ownership fields are denied. The rules bind email to the token, enforce server time and preserve createdAt. Ordinary customers do not need admin privileges or email verification to edit their own permitted fields. Profile upload remains dormant and requires explicit consent.
- Public company settings permit single-document reads and restricted admin writes. Private settings permit verified admin gets only. All request collections and unmatched paths, including nested subcollections, deny reads and writes.
- **Fixed locally.** The old rules accepted a verified admin writing customerEmail into a published document. The negative test reproduced the problem before the patch. The candidate restricts top-level tour keys and both pricing maps. It preserves the existing fields and the seven exported documents passed authenticated admin writes and guest reads in the emulator.
- **Residual publication risk.** [Firestore returns entire documents](https://firebase.google.com/docs/firestore/security/rules-fields). The allowlist cannot establish that text, array elements, URLs or approvalSource strings are safe. The rule is not a comprehensive nested schema validator. Never store supplier margins, customer details, private notes, staff identities or confidential approval references on a publishable tour. Keep those in separate restricted documents. Review all future content before publication. The Admin SDK bypasses these rules. Do not authorize unreviewed administrative writers.
- Offline clients can retain previously public data after archival or rollback. Rules prevent new server reads, not access to already downloaded copies. No confidential information belongs in the public catalogue.
- Public reads can consume the Spark quota. Monitor usage and rejected requests. Do not treat client keys or UI filtering as authorization.

## Seed review

The default preview ran locally without Firebase. The offline check pins the existing ordered IDs, amounts, document shapes, day sequence, local image references, map URLs, illustrative status, price provenance, exchange-rate label and unconfirmed lodging. No private fields or contact data were found in the reviewed payload. Dates come from the fixtures and are converted to Firestore timestamps. No live exchange rates or bookings are implied.

| Stable ID | Days | Sample USD cents | Estimated upper bound in bytes |
| --- | ---: | ---: | ---: |
| demo-buddhist-heritage-pilgrimage | 10 | 129000 | 12,240 |
| demo-grand-sri-lanka-discovery | 14 | 218000 | 16,962 |
| demo-ancient-kingdoms-cultural-triangle | 7 | 96500 | 8,963 |
| demo-hill-country-escape | 5 | 72500 | 6,678 |
| demo-wildlife-adventure-expedition | 8 | 148000 | 9,753 |
| demo-tropical-beaches-sri-lanka | 7 | 89500 | 8,783 |
| demo-complete-sri-lanka-experience | 20 | 319000 | 23,514 |

Seven unique records, 71 itinerary days. The [size estimate](https://firebase.google.com/docs/firestore/storage-size) includes document path, UTF-8 field names and values, map overhead and ISO strings in place of shorter timestamps. The largest is under 2.3% of the [1 MiB document limit](https://firebase.google.com/docs/firestore/quotas). The preview also checks nesting depth.

Admin SDK document create is atomic per ID. ALREADY_EXISTS is skipped, regardless of provenance or edit history. No update, merge, overwrite or delete is used. The seven operations are not one transaction. A failure can leave a partial catalogue. After a failure inspect IDs and retry only the same approved payload. A skipped ID is not proof of matching content. Stop for review on unexpected existing documents.

## Validation and review files

- Flutter analysis clean. Complete expanded suite passed 87/87.
- Original rules passed 6/6 groups. Expanded regression run before hardening passed 10/11 and reproduced the customerEmail exposure. Final local Firestore emulator suite passed 13/13, including incomplete queries, owner forgery, invalid claims, private writes, existing locked documents, nested paths, the seven real fixture payloads and deny-all rollback. No production accounts were required.
- Git diff whitespace check passed. Git does not include untracked files in its normal diff. Include the untracked rules, indexes, tools and tests when reviewing the change.
- D.1 files are [candidate rules](../firestore.rules), [authorization tests](../tool/firestore/rules.test.mjs), [offline verification](../tool/firestore/preview-check.mjs), [rollback configuration](../tool/firestore/rollback/firebase.json), [rollback rules](../tool/firestore/rollback/firestore.rules) and this document. The seed writer, application, Firebase client files and indexes were left unchanged in D.1.
- Reviewed SHA-256 for the candidate rules is `630ffa27ddbf8c7959ae6bc305df3edc402ac1c11947676473559af4ecd6dde2`. Indexes `8c89f4158ac41cc03d0abcd5b9cc4eb2ec891d84ad7738f5e1187a3ce182941d`. Seed writer `332f288ef5119b6ec1ec763a42635e7f5a8ef3d2b82683a4d9f9aa3740e3bc50`. File hashes include line endings.
- The expected SHA-256 of the normalized seed payload is `3069513ca5c5bd0ba9a804b926110d577dd13d1a4b77fadd3311db92218cc4af`.

## Proposed commands — approval required for production writes

Run in PowerShell from a trusted workstation. Use the reviewed workspace and lockfiles. Do not run the live import on an emulator workstation with emulator routing variables set. The following preflight is read-only against production.

```powershell
Set-Location C:\src\Ceylon_Odyssey_mobile_app
firebase.cmd firestore:databases:get "(default)" --project ceylon-odyssey-mobile-app --json
firebase.cmd firestore:indexes --database "(default)" --project ceylon-odyssey-mobile-app --json
Get-FileHash firestore.rules,firestore.indexes.json,tool/firestore/seed.mjs
node tool/firestore/seed.mjs
node tool/firestore/preview-check.mjs
if ($LASTEXITCODE -ne 0) { throw "Seed validation failed" }
```

Compare all hashes, confirm the active ruleset still matches the captured baseline, and confirm no new live documents or indexes need reconciliation. A fresh environment needs Flutter dependencies and `npm.cmd ci --prefix tool/firestore --ignore-scripts`. To reproduce tests, start `firebase.cmd emulators:start --only firestore --project demo-odyssey` and run `node --test tool/firestore/rules.test.mjs` from a second terminal. These tests use loopback port 8181 and isolated demo namespaces.

**After deployment approval only**, use a Firebase CLI identity authorized to deploy rules and indexes. The explicit project ID selects the project and firebase.json selects only (default). No force flag is needed. Stop if prompted to remove unexpected resources. [Firebase CLI deployment scope](https://firebase.google.com/docs/cli#partial_deploys).

```powershell
firebase.cmd deploy --project ceylon-odyssey-mobile-app --config firebase.json --only "firestore:rules,firestore:indexes"
```

Check the active source, index state and guest query before importing. An empty authorized result is correct before seeding.

**After separate import approval only**, use [Application Default Credentials](https://cloud.google.com/docs/authentication/set-up-adc-local-dev-environment) from an authorized operator or workload. Firebase CLI login alone does not configure ADC. Prefer short-lived credentials. The [create precondition requires datastore.entities.create](https://firebase.google.com/docs/firestore/security/iam). Do not grant update or delete just to seed. Production ADC authorization was not exercised. Google Cloud CLI was not on this shell's PATH. A trusted operator already running with ADC does not need the interactive login below.

```powershell
# Only if the authorized local operator needs to establish ADC
gcloud.cmd auth application-default login
```

```powershell
Set-Location C:\src\Ceylon_Odyssey_mobile_app
if ($env:FIRESTORE_EMULATOR_HOST -or $env:FIREBASE_AUTH_EMULATOR_HOST) { throw "Use a clean production shell" }
node tool/firestore/preview-check.mjs
if ($LASTEXITCODE -ne 0) { throw "Seed validation failed" }
# Compare the printed payload hash above with the approved hash before continuing.
node tool/firestore/seed.mjs --apply-reviewed ceylon-odyssey-mobile-app
```

## Rules rollback

The current baseline blocks every client read and write. The rollback copy matches the live source after removing its single terminal newline. Before deployment, save the latest live source and release ID again. If another release has replaced the captured one, use that newly verified previous source instead. On unexpected disclosure or failed authorization checks, stop the import and use the approved rollback from the repository root.

```powershell
Set-Location C:\src\Ceylon_Odyssey_mobile_app
Push-Location tool\firestore\rollback
try {
  firebase.cmd deploy --project ceylon-odyssey-mobile-app --config firebase.json --only "firestore:rules"
  if ($LASTEXITCODE -ne 0) { throw "Rules rollback failed" }
} finally {
  Pop-Location
}
```

Confirm the active rules in Firebase Console and test a fresh guest query and an authenticated profile read. Both must be denied after propagation. This [rules-only deployment](https://firebase.google.com/docs/rules/manage-deploy) leaves indexes, imported documents, Admin SDK access and cached copies unchanged. Review any partial import separately. Do not bulk-delete documents.

## Verification checklist after approval

- [ ] Confirm the live app uses the intended project, database and no demo routing. Check the active rules and index exemptions. Verify billing remains Spark.
- [ ] In a clean client session, verify a guest can run the two-filter catalogue query. Check a published active tour opens without login. An unfiltered query and a single-filter query must fail.
- [ ] Use approved non-sensitive fixtures to confirm draft, unpublished and archived IDs cannot be fetched by guests or customers. Do not modify a real itinerary to manufacture a test.
- [ ] Only after separate account approval, register a test customer, sign out and back in, verify the email link and refresh the token. Confirm session persistence across restart and absence of administrator access.
- [ ] With a client SDK, verify guest and ordinary-customer package writes, foreign profile reads and writes, self-assigned roles, private settings and both Stage E paths are denied. Use a designated disposable canary ID and keep production tests separately authorized. Never use Admin SDK results as client authorization evidence.
- [ ] Compare all seven IDs and 71 ordered days against the manifest. Check nightly lodging, maps, price cents, demo labels, search and currency conversion. Reconcile all create and skip messages.
- [ ] After a successful server fetch disconnect, force-stop, reopen without clearing storage and inspect cached tour details. Reconnect and verify the indicator clears automatically. A fresh offline device must label local demos. A confirmed empty catalogue must stay empty.
- [ ] Verify logout and account switching hide account-scoped profile information. Confirm no device profile was automatically uploaded. Monitor reads and permission errors before wider rollout.

## Complete candidate firestore.rules

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function admin() {
      return request.auth != null &&
        request.auth.token.email_verified == true &&
        request.auth.token.admin == true;
    }
    function owner(uid) {
      return request.auth != null && request.auth.uid == uid;
    }
    match /tourPackages/{id} {
      // Published documents are returned in full. Keep private data elsewhere.
      function publicFields(d) {
        let price = d.get('pricing', {});
        return d.keys().hasOnly([
          'id','title','summary','description','categoryIds','days','nights',
          'coverImageReference','transportation','inclusions','exclusions',
          'durationDays','displayOrder','pricing','exchangeRateLabel','departures',
          'schemaVersion','version','status','archiveStatus','contentProvenance',
          'createdAt','updatedAt','publishedAt','whatsAppEnquiryContext'
        ]) && price is map && price.keys().hasOnly([
          'currencyCode','samplePricePerTravellerCents','provenance','note',
          'approvalSource','lkrPricing'
        ]) && price.get('lkrPricing', {}).keys().hasOnly([
          'currencyCode','amountMinorUnits','basis','approvalSource','sourceUsdCents',
          'exchangeRateLkrPerUsdScaled','exchangeRateScale','rateDate','roundingBasis'
        ]);
      }
      allow read: if (resource.data.status == 'published' &&
                      resource.data.archiveStatus == 'active') || admin();
      allow create, update: if admin() &&
        publicFields(request.resource.data) &&
        request.resource.data.id == id &&
        request.resource.data.schemaVersion == 2 &&
        request.resource.data.status in ['draft','published','unpublished'] &&
        request.resource.data.archiveStatus in ['active','archived'] &&
        request.resource.data.contentProvenance in ['illustrativeDemo','companyApproved'] &&
        request.resource.data.title is string &&
        request.resource.data.title.size() > 0 &&
        request.resource.data.days is list &&
        request.resource.data.days.size() > 0 &&
        request.resource.data.durationDays == request.resource.data.days.size() &&
        request.resource.data.createdAt is timestamp &&
        request.resource.data.updatedAt is timestamp &&
        (resource == null || request.resource.data.createdAt == resource.data.createdAt);
      // Archive instead of deleting.
    }
    match /users/{uid} {
      function valid(d) {
        return d.keys().hasOnly(['fullName','email','countryOfResidence','nationality',
          'phoneNumber','preferredCurrency','preferredLanguage','createdAt','updatedAt']) &&
          d.fullName is string && d.fullName.size() >= 2 && d.fullName.size() <= 120 &&
          d.email is string && d.email == request.auth.token.email &&
          d.countryOfResidence is string && d.countryOfResidence.size() <= 120 &&
          d.nationality is string && d.nationality.size() <= 120 &&
          d.phoneNumber is string && (d.phoneNumber == '' ||
            d.phoneNumber.matches('^[+][1-9][0-9]{6,14}$')) &&
          d.preferredCurrency in ['USD','LKR','EUR','GBP','AUD','CAD','INR','SGD','AED','CHF'] &&
          d.preferredLanguage is string && d.preferredLanguage.size() <= 80 &&
          d.createdAt is timestamp && d.updatedAt == request.time;
      }
      allow get: if owner(uid);
      allow create: if owner(uid) && valid(request.resource.data) &&
        request.resource.data.createdAt == request.time;
      allow update: if owner(uid) && valid(request.resource.data) &&
        request.resource.data.createdAt == resource.data.createdAt;
    }
    match /companySettings/public {
      allow get: if true;
      allow create, update: if admin() &&
        request.resource.data.keys().hasOnly(['displayName','website','publicEmail','publicPhone']) &&
        request.resource.data.displayName is string &&
        request.resource.data.get('website','') is string &&
        request.resource.data.get('publicEmail','') is string &&
        request.resource.data.get('publicPhone','') is string;
    }
    match /companySettings/private {
      allow get: if admin();
    }
    match /tourApplications/{id} { allow read, write: if false; }
    match /customTourRequests/{id} { allow read, write: if false; }
    match /{path=**} { allow read, write: if false; }
  }
}
```

## Complete candidate firestore.indexes.json

```json
{
  "indexes": [],
  "fieldOverrides": [
    {
      "collectionGroup": "tourPackages",
      "fieldPath": "days",
      "indexes": []
    },
    {
      "collectionGroup": "tourPackages",
      "fieldPath": "departures",
      "indexes": []
    },
    {
      "collectionGroup": "tourPackages",
      "fieldPath": "description",
      "indexes": []
    }
  ]
}
```
