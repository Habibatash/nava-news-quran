-- NAVA account identity and administrator roles.
-- Apply this after supabase/schema.sql. It is compatible with the chat migration.

alter table public.user_profiles
  add column if not exists username text;

alter table public.user_profiles
  add column if not exists allow_chat_requests boolean not null default false;

-- Give existing users a stable, unique username if they do not already have one.
update public.user_profiles
set username = 'nava_' || substr(replace(user_id::text, '-', ''), 1, 10)
where username is null or trim(username) = '';

create unique index if not exists user_profiles_username_lower_uidx
  on public.user_profiles (lower(username))
  where username is not null;

-- New Auth users receive a profile and an automatically generated username.
-- Their role is always reader; user metadata cannot grant administrator access.
create or replace function public.handle_new_user_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
  v_username text;
begin
  v_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), '')
  );
  v_username := 'nava_' || substr(replace(new.id::text, '-', ''), 1, 10);

  insert into public.user_profiles (
    user_id, display_name, username, allow_chat_requests, role
  )
  values (new.id, v_name, v_username, false, 'reader')
  on conflict (user_id) do nothing;

  return new;
end;
$$;

-- Backfill any existing Auth users who do not yet have a profile.
insert into public.user_profiles (
  user_id, display_name, username, allow_chat_requests, role
)
select
  u.id,
  coalesce(
    nullif(trim(u.raw_user_meta_data ->> 'name'), ''),
    nullif(trim(u.raw_user_meta_data ->> 'full_name'), '')
  ),
  'nava_' || substr(replace(u.id::text, '-', ''), 1, 10),
  false,
  'reader'
from auth.users u
where not exists (
  select 1
  from public.user_profiles p
  where p.user_id = u.id
)
on conflict (user_id) do nothing;

-- Reinstate the RLS rule: only an existing administrator may manage profiles/roles.
drop policy if exists "NAVA admins manage profiles" on public.user_profiles;
create policy "NAVA admins manage profiles"
on public.user_profiles
for all to authenticated
using (public.is_nava_admin())
with check (public.is_nava_admin());

grant select, update on public.user_profiles to authenticated;

-- FIRST ADMIN BOOTSTRAP:
-- After the owner's account exists in Supabase Authentication -> Users,
-- run this once in Supabase SQL Editor with the exact login email:
--
-- update public.user_profiles p
-- set role = 'admin'
-- from auth.users u
-- where p.user_id = u.id
--   and lower(u.email) = lower('YOUR_LOGIN_EMAIL');
--
-- Afterwards, the existing admin can add editors/admins inside NAVA.
