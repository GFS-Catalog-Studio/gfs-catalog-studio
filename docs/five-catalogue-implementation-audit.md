# Five-Catalogue System — Implementation Audit

Status: verified technical audit for the development branch. No production database, Edge Function, Cloudflare deployment, or live dashboard was changed during this audit.

## Confirmed current architecture

- A row in `public.businesses` represents one customer catalogue; `owner_id` identifies the customer.
- The customer dashboard currently loads all businesses for the signed-in owner.
- The current dashboard has a single-catalogue creation flow. In `loadCustomerDashboard()`, it derives `hasCatalogue = businesses.length > 0` and hides the create-business form whenever at least one catalogue exists. The main action changes to “Continue Building My Catalogue”. This must change to support five separate catalogue slots.
- The product form already exposes three optional photo inputs. The product payload stores the first photo in legacy `image_url` and all selected photos in `image_urls`.
- The public product-detail route reads `image_urls` and falls back to `image_url`.
- The customer dashboard currently loads the main subscription and uses the existing main-subscription access helper in business/product RLS and public catalogue visibility.
- Current billing is implemented through `gfs-initialize-subscription`, `gfs-verify-subscription-payment`, `gfs-paystack-webhook`, and the database RPC `apply_gfs_paystack_payment`.
- The active payment transaction schema currently has `payment_type` values `subscription` and `setup_fee`; it does not yet have an extra-catalogue purchase type or quantity/interval fields.

## Important live-data compatibility finding

The live database currently contains six catalogue rows distributed across two customer owners: one owner has five catalogues and another has one. This makes grandfathering mandatory. The rollout must not hide, delete, or require repurchasing any existing catalogue. The five-catalogue allowance should count existing catalogues toward the included five; customers already above the included allowance must retain existing catalogues and only need an extra-slot entitlement for additional new catalogues.

## Required customer dashboard behaviour

1. Replace the current boolean `hasCatalogue` rule with an entitlement-aware catalogue-slot model.
2. Show five included slots for an eligible active subscriber. Each slot should show its catalogue name/status and actions to create or manage that catalogue.
3. Permit creation in an empty included slot until all five are occupied. Do not hide the create flow merely because the customer already has one catalogue.
4. When all five included slots are used, show the extra-catalogue purchase flow; never silently create a sixth catalogue.
5. Keep subscription billing/renewal controls in the Billing section. Keep the small subscription status/expiry indicator visible on the dashboard.
6. Keep each catalogue independently editable and preserve its permanent public slug/link.
7. Enforce the maximum of 1,000 products per catalogue in the database, not only in browser code. Keep up to three photos per product; logo and cover images do not count toward product photos.

## Required secure extra-catalogue payment lifecycle

1. An authenticated customer selects a quantity and monthly/yearly interval.
2. A server-side Edge Function calculates the amount from fixed server-side prices, validates the customer's account, and inserts a pending transaction with a unique Paystack reference.
3. Extra-catalogue payments must use a distinct transaction type, separate from main subscription and setup-fee payments.
4. The Paystack webhook validates the signature, loads the stored transaction, and independently verifies reference, amount, currency, and successful status with Paystack.
5. A single idempotent database RPC locks the transaction and creates/extends the matching extra-slot entitlement atomically.
6. The browser success redirect must never activate entitlements. Duplicate webhook/verification calls must not grant slots twice.
7. Refunds must revoke or adjust only the matching extra-slot entitlement.
8. An extra slot is usable only while its paid-through date is valid AND the main subscription access rule permits access. Expiry hides the extra catalogue from the public view without deleting its content.

## Database and security work required before implementation

- Add a private entitlement table keyed to the authenticated customer, with a unique payment transaction reference, quantity, interval, unit amount, start/end timestamps, and status.
- Add trusted transaction fields for extra-catalogue quantity and billing interval, or a dedicated transaction detail table. Do not accept a client-supplied amount as authoritative.
- Make slot allocation concurrency-safe. Two simultaneous create requests must not claim the same included or paid slot.
- Update the private main-subscription access helper and the public catalogue visibility query so an extra catalogue remains public only when its matching entitlement and main subscription are valid.
- Review all relevant RLS policies for both customer writes and public reads.
- The current draft SQL creates `gfs_assign_product_code()` as a `SECURITY DEFINER` function in the exposed `public` schema. Before use, move privileged helper functions into a non-exposed schema, restrict execution grants, and confirm the trigger's required privileges. Do not add a publicly callable security-definer endpoint accidentally.
- Product codes are global, not per-catalogue: preserve the existing `public.gfs_product_code_seq` and `gfs_products_assign_code` trigger. Never rewrite existing codes, reset the sequence, or reuse a deleted code.
- The live `apply_gfs_paystack_payment` RPC has an older two-argument overload that only accepts a single ₦2,000 payment, alongside a newer four-argument overload that supports the current 1–12-month subscription and setup fee. Future extra-catalogue processing must use a separate RPC path and must not weaken or accidentally call the old overload.

## Verified implementation blockers

- The five-slot customer dashboard is not implemented yet: current code hides catalogue creation after the first catalogue.
- Extra-catalogue payment initialization, verification, webhook activation, refund handling, and entitlement storage are not implemented yet.
- Existing main-subscription payment and renewal functions must remain unchanged while the separate extra-catalogue path is built.
- The database foundation SQL remains a draft. It has not been applied to production.
- The feature branch has not been deployed to Cloudflare Pages.

## Safe next sequence

1. Build and test the entitlement schema/RPC design in an isolated development database or migration review environment.
2. Implement the separate extra-catalogue payment Edge Function and webhook/RPC path.
3. Update the customer dashboard to show five included slots plus paid extra slots.
4. Update product-limit and image-limit enforcement, including safe handling of legacy product data.
5. Test grandfathering, concurrent slot creation, duplicate webhooks, failed/incorrect payments, expiry, renewal, refunds, and public catalogue visibility.
6. Review RLS and Supabase security/performance findings.
7. Prepare a draft pull request for review. Do not merge or deploy to production until the tests pass and the owner explicitly approves rollout.

## Additional production security review finding

A read-only Supabase security review reports existing warnings for publicly executable or authenticated-callable `SECURITY DEFINER` functions, including the owner manual-payment and owner-subscription-overview RPCs. This is separate from the five-catalogue feature, but it matters because the new entitlement RPCs must not repeat this exposure. Before rollout, restrict privileged RPC execution to the intended trusted role/path and move internal helpers out of the exposed `public` schema where appropriate. The current production functions were not modified as part of this review.


## 15 December 2026 — implementation progress

The development branch now contains a first customer-dashboard implementation pass:

- Customer navigation now puts **My Catalogues** before **Add Products**.
- The create-catalogue form is placed inside **My Catalogues**, not mixed into the product-entry page.
- The dashboard shows use of the five included catalogue slots and allows creation while fewer than five catalogues exist.
- Existing catalogues remain listed; the client-side limit does not delete or unpublish existing data.
- Each catalogue card opens its own owner-only preview route. In that preview, all products (including hidden products) are shown with Edit, Hide/Show, and Delete actions.
- The customer product list now displays the saved product photo thumbnails, and the delete confirmation shows a product image, product name, product code, and catalogue name.
- The frontend JavaScript passed a syntax parse check, and the edited HTML has no duplicate static IDs.

Important limitations still outstanding:

- The five-slot limit is currently a dashboard guard only. It is not yet enforced by a database trigger/RPC, so it must not be treated as production-secure until the database work is tested.
- Extra-catalogue checkout, transaction type, entitlement records, webhook handling, and verified payment RPC are not implemented.
- The suggested extra-slot prices in the earlier design (₦1,000/month or ₦12,000/year) remain proposals and require owner approval.
- The product-cap SQL is still a reviewed draft, not applied. Production already uses a global product-code sequence; preserve it. The previous per-catalogue counter draft was corrected and must not be used.
- No Supabase production schema, Edge Function, Paystack mode, or Cloudflare production deployment was changed.

Next safe step: create a temporary Supabase development branch, apply the reviewed migration there, implement and test the extra-slot billing lifecycle, then deploy the complete customer experience to a preview URL before production rollout.


## 15 December 2026 — free-path verification

The latest development-branch `index.html` was checked again after the dashboard pass:

- The embedded JavaScript passes a syntax parse check.
- No duplicate static HTML IDs were found.
- The catalogue creation form, catalogue list, product form, three product-photo inputs, five-slot display, and owner-preview edit/hide/delete controls are present.
- Extra-catalogue billing UI is not present yet.
- These are static code checks only. No browser session, authenticated customer workflow, database enforcement, or payment transaction has been tested.

A phone-friendly manual QA checklist has been added at `docs/five-catalogue-manual-test-checklist.md`. It separates checks that can be performed in a test account from database/payment release blockers.

The next free-path work remains frontend review and refinement on this feature branch. Do not merge or deploy this branch as a finished five-catalogue/payment release. The product-cap definition has since been confirmed by the owner: 1,000 product records per catalogue, with up to three photos per product. The five-slot guard still needs trusted database-side enforcement.


## 15 December 2026 — read-only production schema and security verification

A read-only inspection of the connected Supabase production project was completed. No SQL changes, Edge Function deployments, or payment settings were changed.

### Confirmed production schema facts

- `public.businesses` has 6 rows; `public.products` has 36 rows.
- `public.businesses.owner_id` is the customer ownership key.
- `public.products.business_id` references `public.businesses.id`.
- `public.products.image_urls` is a text array; `image_url` remains as a legacy single-image field.
- `public.payment_transactions.payment_type` currently allows only `subscription` and `setup_fee`.
- Payment transaction rows have a unique provider reference, stored amount in kobo, currency, status, and subscription/setup-fee details. There are no extra-catalogue quantity or interval columns yet.
- The main subscription access helper is `private.gfs_subscription_access_valid(uuid)`. It allows access for an active subscription whose paid period has not ended, or a past-due subscription whose grace period has not ended.
- The existing Paystack payment RPC has two overloads. The newer four-argument overload handles the current 1–12 month subscription and setup-fee calculation. The older two-argument overload remains restricted to a single NGN 2,000 payment. Extra-catalogue billing must use a separate path and must not call either overload accidentally.
- Product codes are assigned by the existing global sequence trigger `gfs_products_assign_code` → `public.gfs_assign_product_code()` → `public.gfs_product_code_seq`. Preserve it unchanged.

### RLS and security review

- Customer business writes are restricted to the signed-in customer's own business rows, active customer profile, and valid main subscription access.
- Customer product writes are checked through ownership of the related business, active customer profile, and valid main subscription access.
- Public business reads require publication and, for customer-owned catalogues, valid main subscription access.
- Public product reads require an active product, a published business, and valid main subscription access for customer-owned businesses.
- The database security advisor currently reports callable SECURITY DEFINER warnings for `public.gfs_owner_record_manual_payment`, `public.gfs_owner_subscription_overview`, `public.gfs_is_owner`, and `public.gfs_worker_has_business`. It also reports that `public.gfs_payment_authorizations` has RLS enabled with no policies, and leaked-password protection is disabled.
- These findings were observed only. No grants, functions, policies, or Auth settings were changed. They need a deliberate security review before production rollout.

### Implementation consequences

1. The extra-catalogue transaction type is not yet permitted by the current payment table constraint. A reviewed migration must add the new type and trusted metadata without weakening existing payment validation.
2. Extra-slot entitlements must remain inaccessible to direct client writes. Only a trusted, verified payment path may activate them.
3. The existing public catalogue visibility policies must be extended carefully so paid extra catalogues are visible only while both the main subscription and the corresponding extra-slot entitlement are valid.
4. The five-slot limit needs a concurrency-safe server-side check on catalogue creation. The dashboard's JavaScript check is not a security boundary.
5. The owner confirmed on 15 December 2026: **1,000 product records per catalogue**, with up to **three photos per product** (up to 3,000 product photos per catalogue). Logo and cover assets are excluded. The development SQL draft reflects this rule but remains unapplied.
6. Do not run any DDL or change production security settings during this development pass. Use a separate test database/branch or a fully reviewed migration process before rollout.


## 15 December 2026 — owner confirmation of product capacity

The owner selected option 1 for the product-cap definition:

- Each catalogue may contain up to 1,000 product records.
- Each product may contain up to three product photos.
- Maximum product-photo capacity is therefore 3,000 photos per catalogue and 15,000 photos across the five included catalogues, assuming all slots are used to capacity.
- Logo and cover images are not counted as product photos.
- This is a confirmed product requirement, not a claim that the limits are already enforced in the live database.

The development-only SQL draft, extra-catalogue billing design, and phone-friendly manual test checklist have been updated to use this confirmed definition. No production SQL, payment flow, or deployment was changed. The draft still requires review for legacy image data, concurrency, privileges, and isolated testing before any rollout.

The free development path remains in use. No paid Supabase branch will be created. Continue with GitHub feature-branch review and safe static validation; production remains untouched.


## 15 December 2026 — customer product-capacity interface

The customer dashboard product manager now displays the selected catalogue's product count against the 1,000-product allowance. Before uploading new photos, the customer product form performs an exact count query and blocks the add action when the catalogue already contains 1,000 product records. The message explains that a product must be deleted before another can be added. The existing edit flow still allows customers to edit an existing product and replace its photos, with a maximum of three selected replacement photos.

This is a frontend convenience check only. It is not concurrency-safe and can be bypassed; the database trigger in the development SQL draft remains required to enforce the limit for every insert path. No live database or deployment was changed. The frontend change has not yet been browser-tested with an authenticated customer.
