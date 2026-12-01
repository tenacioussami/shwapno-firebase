# Validation — Firebase edition, 1 December 2026

This record covers the new Firebase implementation, not the earlier Django test suite.

| Check | Result |
|---|---|
| JavaScript syntax checks | Passed for functions entry point and modules |
| Backend unit tests | 3 passed: integer money/coupons/delivery, phone normalization, validated AI catalog/budget list |
| Auth + Firestore emulator integration | 10 passed: API permissions and direct Firestore rules |
| Flutter analysis | Passed with no issues |
| Flutter widget/provider tests | 10 passed |
| Flutter web build | Passed with emulator configuration; production Firebase identifiers were not supplied |

## Emulator coverage

Integration tests use actual Firebase Auth emulator users and ID tokens plus Firestore emulator data. They verify anonymous rejection, incomplete profile rejection, customer/admin access separation, role escalation rejection, phone uniqueness, address/order ownership, canonical price totals, stock changes, first-order coupon eligibility, idempotent retries, online-payment rejection, admin inventory validation, delivery progression, recorded COD collection, missing AI configuration, user blocking/restoring, session rejection and preservation of order history.

Firestore SDK rule tests prove anonymous/blocked read rejection, own-order reads, cross-account read denial, admin reads and denial of direct client writes to profiles/roles/products/orders even for an admin token. Privileged writes go through validated Functions using Admin SDK.

Pure API tests exercise the Express app with actual emulator Auth/Firestore, not a mocked database. The separate exported Functions runtime loaded its function definition, but its HTTP smoke test could not complete because this execution environment denies the emulator's local Unix IPC socket. Accordingly, exported Functions HTTP runtime behavior is **not marked as passed** here. The normal local setup instructions target a standard developer machine without that restriction.

## Remaining verification

- No live Firebase project, billing setup or deployment was provided/performed. Hosted identity/configuration, IAM, real reset email delivery and production environment behavior must be verified in your project.
- No Groq key was supplied: provider responses were not tested against the live service. Missing-key behavior and canonical suggestion validation were tested.
- No Android SDK/device was available: no APK was built or run. The supplied Android project needs native device testing.
- Emulator integration ran on Node 24.22.3 and Java 21. Functions deployment and CI are configured for Node 22; full production container behavior has not been exercised locally.
- Old Django accounts, passwords and orders have not been imported. Sample prices/reviews/stock are illustrative; no real payment was attempted.
- GitHub Actions/CODEOWNERS are configuration files prepared for your repository; no remote workflow, invitation or push has been executed.

## Reproduce

From `mobile/`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --dart-define-from-file=firebase_config.emulator.json
```

From `functions/`:

```bash
npm ci
npm test
npx firebase emulators:exec --project demo-shwapno --only auth,firestore 'node --test test/api.integration.js test/rules.integration.js'
```
