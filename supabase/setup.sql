create extension if not exists pgcrypto;

drop function if exists public.vault_sign_in(text, text);
drop function if exists public.vault_sign_up(text, text);
drop table if exists public.items;
drop table if exists public.containers;
drop table if exists public.app_users;

create table public.app_users (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  normalized_name text generated always as (lower(trim(name))) stored,
  password_hash text not null,
  created_at timestamptz not null default now(),
  constraint app_users_name_min_length check (char_length(trim(name)) >= 3),
  constraint app_users_password_hash_not_blank check (password_hash <> '')
);

create unique index app_users_normalized_name_idx
  on public.app_users (normalized_name);

create table public.containers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.app_users(id) on delete cascade,
  latitude double precision not null,
  longitude double precision not null,
  radius_meters double precision not null default 10,
  created_at timestamptz not null default now()
);

create table public.items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.app_users(id) on delete cascade,
  container_id uuid not null references public.containers(id) on delete cascade,
  title text not null default '',
  file_path text not null,
  file_name text not null,
  file_type text not null,
  mime_type text not null,
  file_size bigint not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz
);

create index containers_latitude_longitude_idx
  on public.containers (latitude, longitude);

create index items_container_id_created_at_idx
  on public.items (container_id, created_at desc);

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
