# Shwapno — Flutter + Firebase edition

**Django has been removed.** The Android/web UI remains Flutter + Dart. Firebase Authentication manages email/password accounts, Cloud Firestore stores profiles/catalog/orders, and Cloud Functions (Node.js 22) validate privileged operations and proxy Groq AI. Firebase Hosting serves the optional Flutter web app and `/api` routes. No Python, Django server, CORS `.env` or local port 8000 is needed.

Start with **[docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md)**. For three-person collaboration, use **[team/TEAM_WORKFLOW.md](team/TEAM_WORKFLOW.md)**. Test evidence and limits are in `docs/VALIDATION.md`.

## Three development responsibilities

| Member | Branch | Flutter ownership | Firebase ownership |
|---|---|---|---|
| Member 1 — Admin | `feature/admin` | `mobile/lib/screens/admin/` | `functions/src/admin.js`, admin tests |
| Member 2 — Customer | `feature/customer` | Auth, Home, catalog, cart, checkout, orders, wishlist, profile | `functions/src/customer.js`, profile/address/order tests |
| Member 3 — AI integration | `feature/ai-integration` | `ai_assistant/`, `recipe/`, `budget/`, `ai_provider.dart`, `ai_result_card.dart` | `functions/src/ai.js`, AI validation tests |

These are **developer assignments**, not app login roles. The app has Customer and Admin access. Each developer uses their own GitHub account, clone and branch. Repository collaborator invitations are required; changing `git config user.name` alone does not sign in to GitHub. No accounts, invitations, repository pushes or cloud deployments have been performed on your behalf.

## Fast local start in VS Code (Windows Git Bash)

Prerequisites: Flutter 3.50+, Node.js **22**, Java **21**, and Firebase CLI. From this root:

```bash
cd functions
npm ci
cp .secret.local.example .secret.local
npx firebase emulators:start --project demo-shwapno --only auth,firestore,functions
```

Keep this terminal open. In a second Git Bash terminal, from the root:

```bash
cd functions
export GCLOUD_PROJECT=demo-shwapno
export FIRESTORE_EMULATOR_HOST=127.0.0.1:8085
npm run seed
```

In a third terminal:

```bash
cd mobile
flutter pub get
flutter run -d chrome --web-port=8081 --dart-define-from-file=firebase_config.emulator.json
```

Register a new email/password account. For local testing, add an administrator in Emulator UI → Authentication at <http://localhost:4000>, copy its UID, then use the trusted CLI from a terminal with emulator variables:

```bash
cd functions
export GCLOUD_PROJECT=demo-shwapno
export FIRESTORE_EMULATOR_HOST=127.0.0.1:8085
export FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
npm run admin -- --uid YOUR_EMULATOR_AUTH_UID --phone 01712345678
```

Sign in with that account's email/password to open the Admin dashboard. No default users/passwords are bundled. The phone must be unique. For local AI, put your Groq key in `functions/.secret.local`; `not-configured` intentionally shows AI unavailable while shopping still works.

## What works

- Firebase email/password registration, sign-in, sign-out, remembered sessions and password-reset links.
- Registered-only shopping; Firebase UID-based private profiles, addresses, wishlists, local per-account carts and server-backed orders.
- Admin monitoring, customer block/restore, inventory updates, delivery progression and recorded COD collection. Blocking disables Firebase Auth, revokes sessions and turns off Firestore access.
- Search/filter/sort, product details, recent views, recommendations by preferred categories, BDT totals, first-order coupon and delivery charges.
- Groq assistant, recipe generation and budget planning through a secret-backed Cloud Function. Canonical product IDs, prices, stock and budget are validated server-side.
- Cash on Delivery. bKash/Nagad/card gateways remain unconnected and cannot create a paid transaction.

### Important migration details

- Sign-in now uses **email + password**. Phone remains a validated unique profile/contact field; SMS/phone-password authentication is not implemented.
- Firebase IDs are strings; the UI and local account scopes were migrated accordingly.
- Existing Django accounts, passwords and orders are **not automatically imported**. No copy of your PC's database was supplied. Register fresh Firebase accounts, or plan an authorized data import separately. The bundled sample catalog can be seeded without overwriting existing products.
- Users cannot grant themselves admin rights. Only a trusted project owner uses the Admin SDK script to set an Auth custom claim. Firestore profile edits cannot elevate privileges.
- Direct client writes to Firestore are denied, including from admin clients. Validated Cloud Functions use the Admin SDK for writes. Firestore read rules still protect direct SDK access.
- Email ownership verification is not enforced. Enable an appropriate Firebase password policy (minimum eight characters) and email enumeration protection before public use.
- Cloud Functions deployment requires a Firebase **Blaze billing plan**. Emulator testing is local; this package has not been deployed or charged to a real project.

## Layout

```text
Shwapno_Firebase/
  mobile/                 # Flutter + Dart app
  functions/
    src/customer.js       # Member 2
    src/admin.js          # Member 1
    src/ai.js             # Member 3
    src/common.js         # Shared auth, money, validation
    src/app.js            # Shared routing
    src/index.js          # Firebase function export / secret binding
    scripts/              # Trusted seed/admin CLI
    test/                 # Unit and emulator integration tests
  data/catalog.json
  firestore.rules
  firestore.indexes.json
  firebase.json
  docs/FIREBASE_SETUP.md
  team/TEAM_WORKFLOW.md
  team/01_ADMIN.md
  team/02_CUSTOMER.md
  team/03_AI.md
  .github/CODEOWNERS.example
  .github/workflows/checks.yml
```

No cloud project ID, GitHub repository URL or member usernames were provided, so the setup uses explicit placeholders. Configure these with your own project/account values; do not use fabricated credentials.
