# Free test environment — 15 December 2026

- Separate Supabase project: `gfs-catalog-studio-test` (`xyjwghdzbslukmmipzfg`).
- Project status: `ACTIVE_HEALTHY`.
- Supabase returned a $0 project cost quote. No paid development branch was created.
- The live project `afqouvmzzmvtpnowvlbr` was not modified.
- No production customer rows, payment records, secrets, or authentication users were copied.

## Test database setup completed

Applied isolated test-only migrations:
- `five_catalogue_test_foundation`
- `test_app_schema_and_customer_access`
- `test_catalogue_storage_bucket`

The test project now has a focused customer-app schema for profiles, subscriptions, businesses, products, setup orders, payment records, catalogue jobs and payment authorization records; a private subscription-access helper; customer registration profile trigger; basic customer/public RLS policies; and a public image bucket for the test app.

This is a purpose-built test schema, not a full production clone. Billing Edge Functions and the complete owner/worker RPC surface have not been recreated.

## Automated database limit checks — PASS

Disposable synthetic data in the test project verified:
- Five catalogues accepted for one test owner.
- Sixth catalogue rejected.
- 1,000 products accepted in one catalogue.
- 1,001st product rejected.
- Three product photos accepted.
- Fourth product photo rejected.
- 1,000 unique product codes generated.

The test database currently contains five synthetic catalogues and 1,000 synthetic products. These are test records only.

## Feature branch preview configuration

The `feature/five-catalogue-system` branch's `index.html` now points to the isolated test Supabase project and its publishable key. The main branch and live site configuration were not changed.

The anticipated Cloudflare Pages branch preview URL was checked and returned 404. This indicates that a preview deployment is not currently available at that address; Cloudflare Pages project settings/branch preview status must be checked before a browser test can start. Cloudflare account connection is being set up for that check.

## Not yet tested / release blockers

- No test customer has signed in through a deployed feature preview yet.
- Customer dashboard/browser flows, uploads, public catalogue pages, and editing are not yet browser-verified.
- The test project has no Paystack Edge Functions or test billing RPCs. Do not use real payments.
- Extra-catalogue entitlement checkout, webhook activation, renewal, refund, and expiry flows remain unimplemented.
- The focused test schema's simplified five-slot trigger does not yet implement grandfathered existing catalogues or paid extra slots. It is for isolated limit testing only.

Next work:
1. Verify Cloudflare Pages branch-preview settings and make the feature branch preview available.
2. Create a disposable test customer and set a synthetic active subscription in the test project.
3. Browser-test catalogue creation, five slots, product edits, three-image uploads, public catalogue display and WhatsApp links.
4. Complete the separate paid extra-catalogue entitlement/payment lifecycle, then test it with mocked payment responses only.
5. Keep production untouched until all checks pass and the owner approves release.

Do not merge or deploy this test configuration to production.
