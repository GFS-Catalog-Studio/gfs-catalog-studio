-- GFS Catalog Studio: five included catalogues and product caps.
-- DEVELOPMENT MIGRATION DRAFT ONLY. Do not apply to production.
--
-- IMPORTANT DISCOVERY (15 Dec 2026):
-- Production already has public.gfs_product_code_seq and the
-- gfs_products_assign_code trigger. public.gfs_assign_product_code() uses that
-- single sequence, so product codes are already GLOBAL across all catalogues.
-- Do not replace it with a per-catalogue counter and do not reset the sequence.

-- CONFIRMED OWNER RULE (15 Dec 2026): up to 1,000 product records per catalogue,
-- with up to 3 photos per product (up to 3,000 product photos per catalogue).
-- Logo and cover images are not included in the product-photo count.
-- This draft enforces the per-catalogue 1,000-product cap and three-photo cap.
-- The separate paid-slot trigger must wait until billing prices, entitlements,
-- checkout, webhook and RPC have been approved and tested.

create or replace function private.gfs_enforce_product_limits()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_count integer;
begin
  if coalesce(pg_catalog.cardinality(new.image_urls), 0) > 3 then
    raise exception 'A product can have no more than three photos.';
  end if;

  if tg_op = 'INSERT' or new.business_id is distinct from old.business_id then
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(new.business_id::text, 0)
    );

    select count(*)::integer
      into v_count
      from public.products p
     where p.business_id = new.business_id
       and (tg_op = 'INSERT' or p.id <> new.id);

    if v_count >= 1000 then
      raise exception 'This catalogue has reached its limit of 1,000 products.';
    end if;
  end if;

  return new;
end;
$function$;

revoke all on function private.gfs_enforce_product_limits() from public, anon, authenticated;

drop trigger if exists gfs_products_enforce_limits on public.products;
create trigger gfs_products_enforce_limits
before insert or update of business_id, image_urls on public.products
for each row execute function private.gfs_enforce_product_limits();

do $block$
begin
  if not exists (
    select 1 from pg_catalog.pg_constraint
     where conname = 'products_image_urls_max_three'
       and conrelid = 'public.products'::regclass
  ) then
    alter table public.products
      add constraint products_image_urls_max_three
      check (coalesce(cardinality(image_urls), 0) <= 3);
  end if;
end;
$block$;

-- Five included catalogue slots:
-- A server-side BEFORE INSERT trigger must enforce allowed_slots = 5 plus
-- active paid extra-slot quantity. Existing rows are grandfathered and never
-- deleted or hidden. Concurrent creates must be serialized by owner_id.
-- Do not add that trigger until the extra-slot entitlement table and verified
-- Paystack extra-catalogue payment flow exist.

-- Global code allocation stays on the existing sequence/trigger:
-- gfs_products_assign_code -> public.gfs_assign_product_code()
-- public.gfs_assign_product_code() -> nextval(public.gfs_product_code_seq)
-- Never reset or decrement the sequence after product deletion.