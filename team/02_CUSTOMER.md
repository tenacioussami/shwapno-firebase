# Member 2 — Customer

Branch: `feature/customer`.

Own auth, Home, categories, product search/details, cart, checkout, tracking, wishlist, profile and addresses; `auth_provider.dart`, `shop_provider.dart`, catalog repository/provider and `functions/src/customer.js`.

Acceptance checks: Firebase email/password registration creates an active profile; only complete registered accounts access shopping; phones are unique; customer A cannot read customer B's addresses/orders; duplicate retries do not create extra orders; stock, totals and first-order coupons are validated in transactions. Never accept customer-supplied admin flags or authoritative prices.

Suggested genuine follow-up task: add address field validation tests and a better checkout stock-refresh flow. Coordinate any shared bootstrap/API changes before pushing.
