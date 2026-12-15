# Free test environment — 15 December 2026

- Separate Supabase project: `gfs-catalog-studio-test` (`xyjwghdzbslukmmipzfg`).
- Project status: `ACTIVE_HEALTHY`.
- The project was created after Supabase returned a $0 project cost quote. No paid development branch was created.
- The live project `afqouvmzzmvtpnowvlbr` was not modified.
- The test database began empty. No production customer rows, payment records, secrets, or authentication users were copied.

## First isolated database test

Applied `docs/free-test-foundation.sql` to the test project only. This focused harness creates test-only `businesses` and `products` tables and database triggers for:
- Five included catalogue slots per test owner.
- A maximum of 1,000 product rows per catalogue.
- A maximum of three product image URLs per product.
- A global sequential GFS product code for test products.

Automated SQL assertions passed:
- Five catalogues accepted for one test owner.
- Sixth catalogue rejected.
- 1,000 products accepted in one catalogue.
- 1,001st product rejected.
- Three product photos accepted.
- Fourth product photo rejected.
- 1,000 unique product codes generated.

The test database currently contains only disposable synthetic test data: five catalogues and 1,000 products.

## Not yet tested / release blockers

This is not yet a full app test environment. The live app still hardcodes the production Supabase URL and publishable key. The new test project does not yet contain the full production schema, auth profile flow, storage bucket, RLS policies, subscription/payment tables, or Edge Functions. Therefore no login/dashboard/browser/payment workflow has been run against the test project.

Next work:
1. Recreate the required non-secret schema and storage setup in the test project.
2. Create a disposable test customer and active test subscription (no Paystack call).
3. Configure a separate preview build to use only the test project.
4. Browser-test the customer dashboard and catalogue editing.
5. Implement and test extra-catalogue entitlements/payment lifecycle separately; do not use real payments.
6. Keep production untouched until all checks pass and the owner approves release.

Do not merge or deploy this harness to production.