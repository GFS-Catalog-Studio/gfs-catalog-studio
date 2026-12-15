# GFS Catalog Studio — Extra Catalogue Billing Design

Status: development design; not deployed.

## Customer entitlement rules

- The standard active GFS subscription includes five catalogue slots.
- A customer may buy additional slots at NGN 1,000 per slot per month or NGN 12,000 per slot per year.
- Extra slots are separate from the main subscription payment and must never be granted from a browser redirect or client-side flag.
- Each extra slot is attached to the customer's authenticated user ID and has its own paid-through date.
- A slot is usable only while the main subscription access helper allows access AND the extra-slot entitlement is within its paid period.
- If the main subscription enters its existing seven-day grace period, the customer's catalogue access follows that same main-subscription rule. Extra-slot expiry does not silently extend.
- When an extra slot expires, keep its catalogue and products in storage but make the public catalogue unavailable until renewal; do not delete customer content.

## Proposed records

Create a private entitlement table with:
- id (uuid primary key)
- user_id (auth user)
- payment_transaction_id (unique FK to payment_transactions)
- quantity (positive integer)
- billing_interval (month or year)
- unit_amount_kobo (100000 monthly or 1200000 yearly)
- starts_at, ends_at
- status (pending, active, expired, refunded)
- created_at, updated_at

Add a transaction type dedicated to extra catalogue purchases. Store the quantity and interval in trusted transaction columns, and validate the total amount on the server as quantity multiplied by unit amount.

The entitlement table must not be writable by anon/authenticated clients. Only the service-role webhook/RPC path can activate it.

## Payment lifecycle

1. Authenticated customer chooses quantity and monthly/yearly billing.
2. Edge Function calculates amount from fixed server-side prices and inserts a pending transaction with a unique provider reference.
3. Paystack checkout is initialized using that stored amount/reference.
4. Webhook validates HMAC signature, retrieves the stored transaction, then independently verifies the reference, amount, currency and success status with Paystack's verify endpoint.
5. A single database RPC locks the pending transaction, checks idempotency, validates amount/quantity/interval, marks payment successful and creates entitlement records atomically.
6. Replayed webhook events return already-applied without granting another entitlement.
7. Failed payments do not grant access. Refund handling must revoke or adjust the matching entitlement.

## Catalogue slot assignment

- First five catalogue records for a user consume included slots.
- Further catalogues require an active extra-slot entitlement.
- Slot allocation must be server-side and concurrency-safe; simultaneous create requests cannot claim the same slot.
- Existing catalogue rows must be grandfathered during rollout so no customer's current catalogue is unexpectedly hidden.
- The current businesses table uses owner_id as the customer owner and each business row as one catalogue.

## Product constraints

- Up to 1,000 product records per catalogue.
- Up to three entries in products.image_urls per product; logo and cover assets are outside that count.
- Product codes are per catalogue, start at GFS-00001, and are never reused after deletion.
- Existing product_code values must remain unchanged during migration.
- The database, not only the dashboard, enforces the 1,000 product maximum.

## Required tests before rollout

- Existing subscribers with 0–5 catalogues.
- Existing customer with more than five catalogues (grandfathering).
- Two simultaneous create-catalogue requests.
- Monthly and yearly extra-slot purchases.
- Incorrect amount/currency/reference and failed payment.
- Duplicate webhook delivery.
- Main subscription expired, within grace, and grace ended.
- Extra-slot expired, renewed, and refunded.
- Product insert at 999, 1,000, and attempted 1,001.
- Product image arrays with 0, 1, 3, and attempted 4 images.
- Deleting a product does not reuse its code.

## Rollout guardrails

Do not apply the draft SQL or deploy new Edge Functions to production until the current customer dashboard, checkout initializer, verification endpoint, webhook, RLS policies, and public catalogue access query have all been inspected together and the test cases above pass.
