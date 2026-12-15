# GFS Catalog Studio — Extra Catalogue Billing Design

Status: development design only. Not deployed. Unit prices are still awaiting the owner's final approval.

## Customer entitlement rules

- The standard active GFS subscription includes five catalogue slots.
- Additional slots are separate from the main subscription and are granted only after a verified Paystack payment.
- The earlier draft suggested ₦1,000 per extra slot per month or ₦12,000 per extra slot per year. These amounts are proposals only and must not be shown as final prices or charged until approved.
- Each extra slot is attached to the authenticated user ID and has its own paid-through date.
- A slot is usable only while the main subscription access helper allows access AND the extra-slot entitlement is within its paid period.
- If the main subscription enters its existing seven-day grace period, catalogue access follows the same main-subscription rule.
- When an extra slot expires, keep its catalogue and products in storage but make the public catalogue unavailable until renewal; do not delete customer content.
- Existing catalogues are grandfathered. Existing catalogues and their products are never deleted or hidden merely because the five-slot rule is introduced.

## Proposed records

Create a private entitlement table with:
- id (uuid primary key)
- user_id (auth user)
- payment_transaction_id (unique FK to payment_transactions)
- quantity (positive integer)
- billing_interval (month or year)
- unit_amount_kobo (server-approved amount)
- starts_at, ends_at
- status (pending, active, expired, refunded)
- created_at, updated_at

Add a dedicated extra_catalogue payment type and trusted transaction columns for quantity, interval, and server-calculated total. Do not reuse subscription or setup_fee payment handling.

The entitlement table must not be writable by anon/authenticated clients. Only the verified webhook/RPC path can activate entitlements.

## Payment lifecycle

1. Authenticated customer chooses quantity and monthly/yearly billing.
2. Edge Function calculates amount from fixed server-side approved prices and inserts a pending transaction with a unique provider reference.
3. Paystack checkout is initialized using that stored amount/reference.
4. Webhook validates HMAC signature, retrieves the stored transaction, then independently verifies reference, amount, currency and success status with Paystack.
5. A single database RPC locks the pending transaction, checks idempotency, validates amount/quantity/interval, marks payment successful and creates entitlements atomically.
6. Replayed webhook events return already-applied without granting another entitlement.
7. Failed payments grant no slots. Refund handling revokes or adjusts the matching entitlement.

## Catalogue slot assignment

- First five catalogue records for a user consume included slots.
- Further catalogues require active extra-slot entitlements.
- Slot allocation must be server-side and concurrency-safe; simultaneous create requests cannot claim the same slot.
- Existing catalogue rows are grandfathered; do not delete, unpublish, or migrate customer content out of their current catalogues.
- businesses.owner_id is the customer owner and each business row represents one catalogue.
- The customer dashboard is only a convenience layer. The database must enforce the final allowed slot count.

## Product constraints — owner confirmed 15 Dec 2026

- Up to **1,000 product records per catalogue**.
- Up to **three product photos per product** (up to 3,000 product photos per catalogue).
- Logo and cover assets are outside the product-photo count.
- Enforce both limits in the database, not only in the dashboard.
- Product codes are already globally assigned by public.gfs_product_code_seq through public.gfs_assign_product_code(). Preserve this existing sequence and trigger; never reset or reuse a code after deletion.
- The database, not only the dashboard, enforces the 1,000-product maximum and three-photo limit.

## Required tests before rollout

- Existing subscribers with 0–5 catalogues.
- Existing customer with more than five catalogues (grandfathering).
- Two simultaneous create-catalogue requests.
- Monthly and yearly extra-slot purchases after price approval.
- Incorrect amount/currency/reference and failed payment.
- Duplicate webhook delivery.
- Main subscription expired, within grace, and grace ended.
- Extra-slot expired, renewed, and refunded.
- Product insert at 999, 1,000, and attempted 1,001.
- Product image arrays with 0, 1, 3, and attempted 4 images.
- Deleting a product does not reuse its global code.

## Rollout guardrails

Do not apply SQL or deploy new Edge Functions to production until the development branch tests pass and the current customer dashboard, checkout initializer, verification endpoint, webhook, RLS policies, and public catalogue access query have been inspected together.