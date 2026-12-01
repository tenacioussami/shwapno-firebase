# Firebase API contract

The Flutter client uses REST endpoints behind the Firebase `api` HTTPS Function. The Hosting base URL is `https://YOUR_PROJECT_ID.web.app/api`. Every data request needs `Authorization: Bearer FIREBASE_ID_TOKEN`. The Flutter API service obtains a current token from Firebase Auth; no Django token is accepted.

Firebase Auth SDK handles email/password sign-in and creates the Auth account. The registration endpoint below completes its private Firestore profile. Firebase Auth SDK sends password reset emails; there is no custom public password-reset endpoint. A profile must exist and be active to access shopping.

| Method | Path | Access / behavior |
|---|---|---|
| POST | auth/register/ | Signed-in Auth account; validated name/phone → private customer profile |
| GET, PATCH | auth/me/ | Registered user; name/phone/preferences; role/email fields cannot be changed |
| POST | auth/logout/ | Revoke refresh tokens; app also signs out locally |
| GET | products/ | Active registered user; catalog |
| GET, POST, DELETE | wishlist/ | Own wishlist; product_id for add/remove |
| GET, POST | addresses/ | Own addresses |
| PATCH, DELETE | addresses/:id/ | Own saved address |
| GET, POST | orders/ | Own history or server-validated COD checkout |
| GET | orders/:id/ | Own order only |
| GET | monitor/ | Admin metrics |
| GET | monitor/users/?q= | Admin account search |
| PATCH | monitor/users/:uid/ | Admin block/restore using is_active boolean |
| GET | monitor/products/?q= | Admin inventory |
| PATCH | monitor/products/:id/ | Admin price, stock and discount only |
| GET | monitor/orders/ | Admin all orders with customer contact data |
| PATCH | monitor/orders/:id/ | Admin delivery stage / collected COD |
| POST | ai/assistant/ | Active user, message + optional history |
| POST | ai/recipe/ | Active user, ingredients string |
| POST | ai/budget/ | Active user, budget, days, household |

Firebase UIDs, address document IDs and order IDs are strings. `is_staff`/`is_superuser` in the profile response are compatibility fields derived exclusively from the trusted Auth `admin:true` custom claim, never customer profile input.

Orders require request_id (UUID), address_id, items [{product_id,quantity}], delivery_option, payment_method='cod', and optional coupon. Product IDs must be unique; quantities are integers 1–99. The request ID hashes with the account UID to create an idempotent order document. Firestore transactions enforce inventory changes, order counts, first-order coupons and canonical totals. Monetary responses are two-decimal BDT strings; calculations use integer paisa.

AI returns reply, validated items, optional recipe, canonical quote and optional budget. Secret access and provider calls stay in Cloud Functions. Rate limits use private Firestore counters. Periodically clean `_limits` or configure a TTL policy on its `expiresAt` timestamp to avoid retaining old hourly counters indefinitely.
