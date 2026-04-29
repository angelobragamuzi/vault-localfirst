create extension if not exists pgcrypto;

create table if not exists public.app_users (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  normalized_name text generated always as (lower(trim(name))) stored,
  password_hash text not null,
  created_at timestamptz not null default now(),
  constraint app_users_name_min_length check (char_length(trim(name)) >= 3),
  constraint app_users_password_hash_not_blank check (password_hash <> '')
);

create unique index if not exists app_users_normalized_name_idx
  on public.app_users (normalized_name);

alter table public.containers
  add column if not exists user_id uuid references public.app_users(id) on delete cascade;

alter table public.items
  add column if not exists user_id uuid references public.app_users(id) on delete cascade;

create index if not exists containers_user_location_idx
  on public.containers (user_id, latitude, longitude);

create index if not exists containers_location_idx
  on public.containers (latitude, longitude);

create index if not exists items_user_container_created_at_idx
  on public.items (user_id, container_id, created_at desc);

create index if not exists items_container_created_at_idx
  on public.items (container_id, created_at desc);

drop function if exists public.vault_sign_in(text, text);
drop function if exists public.vault_sign_up(text, text);

create or replace function public.vault_sign_up(
  input_name text,
  input_password text
)
returns table(id uuid, name text, created_at timestamptz)
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  trimmed_name text := trim(input_name);
  created_user public.app_users%rowtype;
begin
  if char_length(trimmed_name) < 3 then
    raise exception 'Use um nome com pelo menos 3 caracteres.';
  end if;

  if char_length(input_password) < 6 then
    raise exception 'Use uma senha com pelo menos 6 caracteres.';
  end if;

  insert into public.app_users (name, password_hash)
  values (trimmed_name, crypt(input_password, gen_salt('bf')))
  returning * into created_user;

  id := created_user.id;
  name := created_user.name;
  created_at := created_user.created_at;
  return next;
exception
  when unique_violation then
    raise exception 'Esse nome já está em uso.';
end;
$$;

create or replace function public.vault_sign_in(
  input_name text,
  input_password text
)
returns table(id uuid, name text, created_at timestamptz)
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  found_user public.app_users%rowtype;
begin
  select *
    into found_user
    from public.app_users
    where normalized_name = lower(trim(input_name))
      and password_hash = crypt(input_password, password_hash);

  if found_user.id is null then
    raise exception 'Nome ou senha inválidos.';
  end if;

  id := found_user.id;
  name := found_user.name;
  created_at := found_user.created_at;
  return next;
end;
$$;

grant execute on function public.vault_sign_up(text, text) to anon;
grant execute on function public.vault_sign_in(text, text) to anon;

alter table public.app_users enable row level security;
alter table public.containers enable row level security;
alter table public.items enable row level security;

drop policy if exists "anon can read containers" on public.containers;
drop policy if exists "anon can create containers" on public.containers;
drop policy if exists "anon can read items" on public.items;
drop policy if exists "anon can create items" on public.items;

create policy "anon can read containers"
  on public.containers
  for select
  to anon
  using (true);

create policy "anon can create containers"
  on public.containers
  for insert
  to anon
  with check (true);

create policy "anon can read items"
  on public.items
  for select
  to anon
  using (true);

create policy "anon can create items"
  on public.items
  for insert
  to anon
  with check (true);

drop policy if exists "anon can read vault objects" on storage.objects;
drop policy if exists "anon can upload vault objects" on storage.objects;

create policy "anon can read vault objects"
  on storage.objects
  for select
  to anon
  using (bucket_id = 'vault-items');

create policy "anon can upload vault objects"
  on storage.objects
  for insert
  to anon
  with check (bucket_id = 'vault-items');
