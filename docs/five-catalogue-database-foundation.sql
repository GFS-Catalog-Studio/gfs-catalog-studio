-- GFS Catalog Studio: five included catalogues and per-catalogue product limits.
-- REVIEWED DEVELOPMENT DRAFT ONLY. Do not run on production until billing entitlement
-- and customer dashboard changes are completed and tested.
--
-- Existing products keep their current product_code values. New catalogues begin at
-- GFS-00001; existing catalogues continue above their highest previously issued code.

create table if not exists public.gfs_catalogue_product_counters (
  business_id uuid primary key references public.businesses(id) on delete cascade,
  last_number integer not null default 0 check (last_number between 0 and 1000),
  updated_at timestamptz not null default now()
);

alter table public.gfs_catalogue_product_counters enable row level security;
revoke all on public.gfs_catalogue_product_counters from anon, authenticated;

-- Seed counters from existing codes so deleting a product never makes its code reusable.
insert into public.gfs_catalogue_product_counters (business_id, last_number)
select b.id,
       least(1000, coalesce(max(nullif(regexp_replace(coalesce(p.product_code, ''), '[^0-9]', '', 'g'), '')::integer), 0))
from public.businesses b
left join public.products p on p.business_id = b.id
group by b.id
on conflict (business_id) do update
set last_number = greatest(public.gfs_catalogue_product_counters.last_number, excluded.last_number),
    updated_at = now();

create or replace function public.gfs_assign_product_code()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_count integer;
  v_next integer;
begin
  -- Serialize inserts for a single catalogue to enforce the 1,000-product cap
  -- even when two uploads happen at the same time.
  perform pg_advisory_xact_lock(hashtextextended(new.business_id::text, 0));

  select count(*) into v_count
  from public.products
  where business_id = new.business_id;

  if v_count >= 1000 then
    raise exception 'This catalogue has reached its limit of 1,000 products.';
  end if;

  insert into public.gfs_catalogue_product_counters (business_id, last_number)
  values (new.business_id, 1)
  on conflict (business_id) do update
    set last_number = public.gfs_catalogue_product_counters.last_number + 1,
        updated_at = now()
  returning last_number into v_next;

  if v_next > 1000 then
    raise exception 'This catalogue has used all 1,000 product codes.';
  end if;

  new.product_code := 'GFS-' || lpad(v_next::text, 5, '0');
  return new;
end;
$function$;

-- Limit each product to three product photos. Legacy single image_url remains supported.
alter table public.products
  add constraint products_image_urls_max_three
  check (coalesce(cardinality(image_urls), 0) <= 3);

-- Notes for the follow-up entitlement migration:
-- * A subscribed customer receives five included catalogue slots.
-- * Additional catalogue entitlements must be represented in a separate billing table.
-- * Extra slots must only be activated by the verified Paystack webhook/RPC path.
-- * The main subscription's active/past_due grace-period decision remains authoritative.
-- * Do not infer payment from client-side values or a successful redirect.
