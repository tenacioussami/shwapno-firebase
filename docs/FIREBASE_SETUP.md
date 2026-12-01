# Firebase setup and deployment

## A. Local emulators, no cloud deployment

Use the exact Git Bash steps in the root README. Firebase CLI is installed locally by `npm ci` inside `functions/`; `npx firebase` uses that CLI. Java 21 runs Firestore. Firestore uses port 8085 to avoid the previous 8080 collision. Flutter web uses 8081. Auth is on 9099, Functions on 5001 and Emulator UI on 4000. Stop another program if one of these ports is already occupied, or update both `firebase.json` and the relevant client config consistently.

The tracked `mobile/firebase_config.emulator.json` targets **demo-shwapno** and fake public identifiers, with Auth calls directed explicitly to the local emulator. It cannot access a live Firebase project. The seed script needs `GCLOUD_PROJECT` plus `FIRESTORE_EMULATOR_HOST`; the admin script additionally needs `FIREBASE_AUTH_EMULATOR_HOST`. Export these in the terminal where you run each script. Never set emulator environment variables in production.

Cloud Functions emulator reads `functions/.secret.local`. Copy `.secret.local.example`; optionally replace `not-configured` with your real Groq key locally. This file is ignored by Git. Emulated Auth users and Firestore data are temporary unless you use Firebase CLI emulator export/import. Local reset emails appear as action links in the Auth emulator output/UI rather than actual email delivery.

For a standard Android emulator, use `10.0.2.2` for the Auth and Functions host:

```bash
flutter run --dart-define-from-file=firebase_config.emulator.json --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 --dart-define=API_BASE_URL=http://10.0.2.2:5001/demo-shwapno/asia-south1/api
```

For a physical Android device, connect to the same Wi-Fi, change `FIREBASE_EMULATOR_HOST` and the host portion of `API_BASE_URL` in a copy of the emulator config to the computer's LAN IP, and allow the relevant ports through your firewall. Emulators bind to loopback by default: set their `host` to `0.0.0.0` in `firebase.json` for LAN testing only. Debug Android builds allow local HTTP; production must use HTTPS.

## B. Create the real Firebase project

1. Open <https://console.firebase.google.com/> and create/select a project.
2. Authentication → Sign-in method: enable **Email/Password**. In Authentication settings, configure a password policy with minimum eight characters and appropriate complexity, plus email enumeration protection. Add `localhost` as an authorized domain for local web testing if it is absent.
3. Create a **Cloud Firestore** database. Choose a location near your users; choose a Functions region intentionally. This package uses `asia-south1` consistently in `functions/src/index.js` and `firebase.json` Hosting rewrites. Deploy the included locked-down Firestore rules; do not use public test-mode rules for a live project.
4. Add a **Web app** and copy its Firebase config. For Android, add the Android app with package ID **com.shwapno.shwapno**, and copy its Android app ID. The web and Android app IDs differ.
5. Copy `mobile/firebase_config.example.json` to `mobile/firebase_config.json` and enter your actual project ID, API key, web app ID, Android app ID, messaging sender ID, auth domain and storage bucket name. Use the API key/config from the same project and check key restrictions for your target platform. `FirebaseOptions` is passed explicitly at startup; generated `firebase_options.dart` is not required by this implementation. Do not substitute a web app ID for the Android app ID.
6. Set `API_BASE_URL` to `https://YOUR_PROJECT_ID.web.app/api` and `USE_FIREBASE_EMULATORS` to `false`. Firebase web config contains public app identifiers, not privileged server credentials. Firestore rules and verified ID tokens enforce access. Admin SDK private keys and the Groq key must never go into this file.
7. Enable **Blaze billing** before deploying Cloud Functions. Costs depend on traffic and Firebase/GCP usage; set a budget alert. `maxInstances:5` limits this function's scaling, not every possible project charge. There is no guarantee of zero cost.

## C. Build and deploy

From root, use Git Bash:

```bash
cd functions
npm ci
npx firebase login
npx firebase use --add
```

Select your actual project and give it the alias `default`. The resulting root `.firebaserc` contains your project selection. Then set the secret (the CLI prompts for it; do not place it in a command argument/history):

```bash
npx firebase functions:secrets:set GROQ_API_KEY
```

Provide your real Groq API key. If you deliberately want to deploy shopping before AI is connected, `not-configured` is an explicit placeholder recognized by the server; AI then returns unavailable. All other features continue to work. The key is bound to the deployed function through Secret Manager. Optional `GROQ_MODEL` can be set through a Functions environment file; the default is `llama-3.3-70b-versatile`, which must be enabled for your Groq account.

From `mobile/`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --dart-define-from-file=firebase_config.json
```

From `functions/`:

```bash
npx firebase deploy --only firestore:rules,firestore:indexes,functions,hosting
```

Hosting serves `mobile/build/web` and rewrites `/api/**` to the `api` function. The Flutter Android app uses that same public HTTPS API URL; the APK itself is not hosted as a running application by Firebase Hosting.

For Android:

```bash
flutter run --dart-define-from-file=firebase_config.json
```

Use your own upload keystore/signing configuration before distributing an APK. Native Android build/device testing needs an Android SDK; the web build is not proof of a working APK.

## D. Seed products and grant the first admin

Firebase CLI login and Firebase Admin SDK credentials are different. The seed/admin scripts use **Google Application Default Credentials**. As the trusted project owner, install Google Cloud CLI and authenticate an account with access to this Firebase project:

```bash
gcloud auth application-default login
gcloud auth application-default set-quota-project YOUR_PROJECT_ID
```

From `functions/`, ensure emulator variables are unset:

```bash
unset FIRESTORE_EMULATOR_HOST FIREBASE_AUTH_EMULATOR_HOST
export GCLOUD_PROJECT=YOUR_PROJECT_ID
npm run seed
```

Register a customer account through the deployed app, or create the administrator's email/password account in Firebase Console → Authentication. Copy its Auth UID. Grant its admin role from your trusted local terminal:

```bash
npm run admin -- --uid FIREBASE_AUTH_UID --phone 01712345678
```

Use a unique actual phone number. This script sets the trusted `admin:true` custom claim, creates/updates the private profile and revokes old sessions. Sign out and sign in again. The app opens the Admin dashboard. There is **no public API for granting roles** and no hard-coded administrator password.

If using a service-account JSON instead of ADC, keep it outside the repository, grant only needed permissions, set `GOOGLE_APPLICATION_CREDENTIALS` locally, and never share or commit that file. No service-account credential is included here.

## E. What is not deployed automatically

This delivery is source code and local tests, not a live Firebase account. A project ID, Firebase permissions and billing setup are still needed for a real deployment. Groq output quality, real reset email delivery and actual Android behavior require your configured project/device. Existing Django users/orders are not imported by these scripts. Online payment gateways remain unconnected.

## Official references

- <https://firebase.google.com/docs/flutter/setup>
- <https://firebase.google.com/docs/auth/flutter/start>
- <https://firebase.google.com/docs/functions/get-started>
- <https://firebase.google.com/docs/functions/config-env>
- <https://firebase.google.com/docs/emulator-suite/connect_functions>
