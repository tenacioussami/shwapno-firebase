# Three GitHub accounts, one shared project

## Responsibility map

| Developer | Branch | Owned UI | Owned backend |
|---|---|---|---|
| Member 1 | feature/admin | mobile/lib/screens/admin/ | functions/src/admin.js |
| Member 2 | feature/customer | mobile/lib/screens/auth/, home/, categories/, products/, cart/, checkout/, tracking/, wishlist/, profile/; auth_provider.dart, shop_provider.dart, catalog_provider.dart | functions/src/customer.js |
| Member 3 | feature/ai-integration | mobile/lib/screens/ai_assistant/, recipe/, budget/; ai_provider.dart; widgets/ai_result_card.dart | functions/src/ai.js |

Shared integration files need coordination: `main.dart`, app shell, Firebase bootstrap, API service, models, `functions/src/common.js`, `app.js`, `index.js`, `firebase.json`, Firestore rules, package manifests and lockfiles. Assign one member as integrator for shared files and ask another member to review permission/security changes. App Admin/Customer roles do not determine GitHub access.

## 1. Repository owner does this once

Create **one empty GitHub repository** (no initial README if uploading this existing code). Invite the other two real GitHub accounts through repository Settings → Collaborators, and have them accept. Do not share one password/token among three people.

Extract the delivered folder. From its root, after reviewing the files:

```bash
git init -b main
git config user.name "YOUR OWN NAME"
git config user.email "YOUR VERIFIED GITHUB EMAIL"
git add .
git commit -m "Add Shwapno Flutter Firebase baseline"
git remote add origin https://github.com/OWNER/REPOSITORY.git
git push -u origin main
```

Replace the name/email/repository placeholders. Use your own account and verified email (or the exact GitHub-provided no-reply email).

## 2. Each member uses their own computer/account

Example for Member 1:

```bash
git clone https://github.com/OWNER/REPOSITORY.git
cd REPOSITORY
git config user.name "MEMBER 1 REAL NAME"
git config user.email "MEMBER 1 VERIFIED EMAIL"
git switch -c feature/admin
```

Member 2 uses `feature/customer`; Member 3 uses `feature/ai-integration`. Authenticate push access as your own GitHub account through HTTPS credential manager/SSH. `git config user.name/email` only sets commit attribution; it does not authenticate you or create a GitHub account.

Make genuine changes or tests in your assigned module. Then stage only your own changed files. For example Member 1:

```bash
git status
git add mobile/lib/screens/admin functions/src/admin.js
git commit -m "Improve administrator inventory and account controls"
git push -u origin feature/admin
```

Use a commit message that accurately describes the changes you actually made. If no code changed, there is nothing new to commit. Each member commits their own changes from their own account.

For Member 2, stage changed customer UI/provider files plus `functions/src/customer.js`. For Member 3, stage changed AI UI/provider/widget files plus `functions/src/ai.js`. Agree before touching shared files or changing an API contract.

## 3. Review and merge

Open a GitHub Pull Request from your feature branch into `main`. Another member reviews and approves; merge after checks pass. Prefer ordinary merge commits when preserving the individual feature commit history is useful. Contribution graph attribution depends on the correct author email and commits reaching the repository's default branch.

Before continuing work:

```bash
git fetch origin
git switch YOUR_FEATURE_BRANCH
git merge origin/main
```

Resolve conflicts together in shared files, run tests, commit the resolution, then push. Do not use force push to overwrite teammates' changes. Where your repository plan supports it, protect `main` and require pull-request reviews and CI checks.

## 4. Optional local branch scaffold

After at least one baseline commit, run:

```bash
bash scripts/create-team-branches.sh
```

This creates three local branches from the current commit without adding commits. Each member still needs their own clone, real work and authenticated push. The script does not create GitHub users, send invitations or push any branch.

## 5. CODEOWNERS and CI

Copy `.github/CODEOWNERS.example` to `.github/CODEOWNERS` only after replacing `@MEMBER_ADMIN`, `@MEMBER_CUSTOMER` and `@MEMBER_AI` with the three actual GitHub usernames who have repository access. An example file alone does not activate automatic review requests. Configure branch protection separately.

The included GitHub Actions workflow runs Flutter analysis/tests, backend unit tests and emulator permission/API tests. It does **not deploy** or use shared Firebase credentials. Deployments should be performed by the authorized project owner/release maintainer, not every member on every push.

## Files never to push

Groq keys, `.secret.local`, real service-account JSON, ADC credentials, private signing keystores and `.env` secrets. `mobile/firebase_config.json` is ignored to keep per-developer project selection out of normal commits; Firebase public app config is not an Admin SDK secret. Emulator config with fake demo identifiers is safe and tracked.

## References

- <https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository>
- <https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address>
