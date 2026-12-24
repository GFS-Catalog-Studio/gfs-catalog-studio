alter table public.businesses
  add column if not exists contact_channels jsonb not null default '{}'::jsonb;

alter table public.businesses
  add constraint businesses_contact_channels_object_check
  check (jsonb_typeof(contact_channels) = 'object');

update public.businesses
set contact_channels = jsonb_build_object(
  'instagram', jsonb_build_object('enabled', true, 'value', instagram_url)
)
where instagram_url is not null
  and btrim(instagram_url) <> ''
  and contact_channels = '{}'::jsonb;
