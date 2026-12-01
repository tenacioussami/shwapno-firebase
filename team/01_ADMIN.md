# Member 1 — Admin

Branch: `feature/admin`.

Own `mobile/lib/screens/admin/admin_screen.dart` and `functions/src/admin.js`. Responsibilities: monitoring metrics, customer search/block/restore, stock/price/discount management, delivery stages and recorded COD collection. Add administrator UI tests in a new clearly named file and API cases alongside the shared integration suite after coordinating.

Acceptance checks: a customer receives 403 for every admin endpoint; a blocked account cannot make authenticated requests; admin/self accounts cannot be blocked through this screen; money fields cannot be overwritten through order-status endpoints; collections require delivered COD orders. Do not create a public role-granting endpoint.

Suggested genuine follow-up task: add paginated admin lists and date filters with corresponding tests. Coordinate the response shape with Member 2/3 if it changes shared models.
