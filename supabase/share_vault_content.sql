create index if not exists containers_location_idx
  on public.containers (latitude, longitude);

create index if not exists items_container_created_at_idx
  on public.items (container_id, created_at desc);

alter table public.containers enable row level security;
alter table public.items enable row level security;

drop policy if exists "anon can read containers" on public.containers;
drop policy if exists "anon can read items" on public.items;

create policy "anon can read containers"
  on public.containers
  for select
  to anon
  using (true);

create policy "anon can read items"
  on public.items
  for select
  to anon
  using (true);

drop policy if exists "anon can read vault objects" on storage.objects;

create policy "anon can read vault objects"
  on storage.objects
  for select
  to anon
  using (bucket_id = 'vault-items');
