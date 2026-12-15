-- GFS Catalog Studio isolated free test database foundation.
-- TEST PROJECT ONLY: xyjwghdzbslukmmipzfg
-- This is a focused test harness, NOT a full copy of production schema.
-- Never apply this file to the live project.

create schema if not exists private;

create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null,
  name text not null,
  slug text not null unique,
  logo_url text,
  cover_url text,
  whatsapp_number text,
  description text,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  name text not null,
  price numeric check (price is null or price >= 0),
  product_code text unique,
  image_url text,
  image_urls text[] not null default '{}',
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint products_image_urls_max_three
    check (coalesce(cardinality(image_urls), 0) <= 3)
);

create sequence public.gfs_product_code_seq start with 1 increment by 1;

create or replace function private.gfs_test_assign_product_code()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.product_code is null or btrim(new.product_code) = '' then
    new.product_code := 'GFS-' || pg_catalog.lpad(
      pg_catalog.nextval('public.gfs_product_code_seq'::regclass)::text, 5, '0'
    );
  end if;
  return new;
end;
$$;
revoke all on function private.gfs_test_assign_product_code() from public, anon, authenticated;
create trigger gfs_products_assign_code before insert on public.products
for each row execute function private.gfs_test_assign_product_code();

create or replace function private.gfs_test_enforce_five_catalogues()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare v_count integer;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.owner_id::text, 0));
  select count(*)::integer into v_count from public.businesses b where b.owner_id = new.owner_id;
  if v_count >= 5 then
    raise exception 'You have used all five included catalogue slots.';
  end if;
  return new;
end;
$$;
revoke all on function private.gfs_test_enforce_five_catalogues() from public, anon, authenticated;
create trigger gfs_businesses_enforce_five_catalogues before insert on public.businesses
for each row execute function private.gfs_test_enforce_five_catalogues();

create or replace function private.gfs_test_enforce_product_limits()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare v_count integer;
begin
  if coalesce(pg_catalog.cardinality(new.image_urls), 0) > 3 then
    raise exception 'A product can have no more than three photos.';
  end if;
  if tg_op = 'INSERT' or new.business_id is distinct from old.business_id then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.business_id::text, 0));
    select count(*)::integer into v_count
    from public.products p
    where p.business_id = new.business_id
      and (tg_op = 'INSERT' or p.id <> new.id);
    if v_count >= 1000 then
      raise exception 'This catalogue has reached its limit of 1,000 products.';
    end if;
  end if;
  return new;
end;
$$;
revoke all on function private.gfs_test_enforce_product_limits() from public, anon, authenticated;
create trigger gfs_products_enforce_limits
before insert or update of business_id, image_urls on public.products
for each row execute function private.gfs_test_enforce_product_limits();

alter table public.businesses enable row level security;
alter table public.products enable row level security;
revoke all on public.businesses, public.products from anon, authenticated;
