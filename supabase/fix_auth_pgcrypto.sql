create extension if not exists pgcrypto;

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
