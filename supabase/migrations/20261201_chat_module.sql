-- NAVA Messaging module migration
-- Run after supabase/schema.sql. All chats are private and request/accept based.
-- Public user search is exact-username only and requires the recipient to opt in.

alter table public.user_profiles
  add column if not exists username text,
  add column if not exists allow_chat_requests boolean not null default false;

create unique index if not exists user_profiles_username_lower_uidx
  on public.user_profiles (lower(username))
  where username is not null;

create table if not exists public.chat_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create table if not exists public.chat_conversations (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

create table if not exists public.chat_members (
  conversation_id uuid not null references public.chat_conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table if not exists public.chat_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  conversation_id uuid references public.chat_conversations(id) on delete set null,
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  check (sender_id <> recipient_id)
);

create unique index if not exists chat_requests_pending_pair_uidx
  on public.chat_requests(sender_id, recipient_id)
  where status = 'pending';

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chat_conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('text', 'voice')),
  body text,
  audio_path text,
  duration_seconds integer,
  created_at timestamptz not null default now(),
  check (
    (kind = 'text' and body is not null and char_length(trim(body)) between 1 and 4000 and audio_path is null)
    or
    (kind = 'voice' and body is null and audio_path is not null and duration_seconds between 1 and 90)
  )
);

create index if not exists chat_messages_conversation_created_idx
  on public.chat_messages(conversation_id, created_at desc);

create table if not exists public.chat_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  reported_user_id uuid not null references auth.users(id) on delete cascade,
  reason text not null check (char_length(trim(reason)) between 8 and 1000),
  status text not null default 'open' check (status in ('open', 'reviewing', 'resolved', 'dismissed')),
  created_at timestamptz not null default now(),
  check (reporter_id <> reported_user_id)
);

create index if not exists chat_reports_open_idx
  on public.chat_reports(created_at desc) where status = 'open';

create or replace function public.can_access_chat_conversation(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.chat_members mine
    join public.chat_members peer
      on peer.conversation_id = mine.conversation_id
     and peer.user_id <> mine.user_id
    where mine.conversation_id = p_conversation_id
      and mine.user_id = auth.uid()
      and not exists (
        select 1 from public.chat_blocks b
        where (b.blocker_id = mine.user_id and b.blocked_id = peer.user_id)
           or (b.blocker_id = peer.user_id and b.blocked_id = mine.user_id)
      )
  );
$$;

create or replace function public.set_my_chat_profile(
  p_username text,
  p_display_name text,
  p_allow_chat_requests boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_username text := lower(trim(coalesce(p_username, '')));
  v_display_name text := trim(coalesce(p_display_name, ''));
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;
  if v_username !~ '^[a-z0-9_]{3,24}$' then
    raise exception 'Username must be 3-24 characters using letters, numbers, or underscore';
  end if;
  if char_length(v_display_name) < 1 or char_length(v_display_name) > 48 then
    raise exception 'Display name must be 1-48 characters';
  end if;

  insert into public.user_profiles(user_id, username, display_name, allow_chat_requests)
  values(auth.uid(), v_username, v_display_name, coalesce(p_allow_chat_requests, false))
  on conflict (user_id) do update
    set username = excluded.username,
        display_name = excluded.display_name,
        allow_chat_requests = excluded.allow_chat_requests,
        updated_at = now();
end;
$$;

create or replace function public.lookup_chat_user(p_username text)
returns table(user_id uuid, username text, display_name text)
language sql
stable
security definer
set search_path = public
as $$
  select p.user_id, p.username, coalesce(nullif(p.display_name, ''), p.username)
  from public.user_profiles p
  where auth.uid() is not null
    and p.username = lower(trim(coalesce(p_username, '')))
    and p.user_id <> auth.uid()
    and p.allow_chat_requests = true
    and not exists (
      select 1 from public.chat_blocks b
      where (b.blocker_id = auth.uid() and b.blocked_id = p.user_id)
         or (b.blocker_id = p.user_id and b.blocked_id = auth.uid())
    )
  limit 1;
$$;

create or replace function public.send_chat_request(p_target_username text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target uuid;
  v_request uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  select p.user_id into v_target
  from public.user_profiles p
  where p.username = lower(trim(coalesce(p_target_username, '')))
    and p.allow_chat_requests = true
    and p.user_id <> auth.uid();

  if v_target is null then
    raise exception 'User not found or not accepting chat requests';
  end if;

  if exists (
    select 1 from public.chat_blocks b
    where (b.blocker_id = auth.uid() and b.blocked_id = v_target)
       or (b.blocker_id = v_target and b.blocked_id = auth.uid())
  ) then
    raise exception 'This contact is unavailable';
  end if;

  if exists (
    select 1 from public.chat_members mine
    join public.chat_members peer on peer.conversation_id = mine.conversation_id
    where mine.user_id = auth.uid() and peer.user_id = v_target
  ) then
    raise exception 'A conversation with this user already exists';
  end if;

  insert into public.chat_requests(sender_id, recipient_id)
  values(auth.uid(), v_target)
  on conflict (sender_id, recipient_id) where status = 'pending'
  do update set created_at = now()
  returning id into v_request;

  return v_request;
end;
$$;

create or replace function public.my_incoming_chat_requests()
returns table(
  request_id uuid,
  sender_id uuid,
  sender_username text,
  sender_display_name text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select r.id, r.sender_id, p.username,
         coalesce(nullif(p.display_name, ''), p.username), r.created_at
  from public.chat_requests r
  join public.user_profiles p on p.user_id = r.sender_id
  where r.recipient_id = auth.uid() and r.status = 'pending'
  order by r.created_at desc;
$$;

create or replace function public.respond_to_chat_request(
  p_request_id uuid,
  p_accept boolean
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_request public.chat_requests%rowtype;
  v_conversation uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  select * into v_request
  from public.chat_requests
  where id = p_request_id
  for update;

  if not found or v_request.recipient_id <> auth.uid() or v_request.status <> 'pending' then
    raise exception 'Chat request is unavailable';
  end if;

  if exists (
    select 1 from public.chat_blocks b
    where (b.blocker_id = v_request.sender_id and b.blocked_id = v_request.recipient_id)
       or (b.blocker_id = v_request.recipient_id and b.blocked_id = v_request.sender_id)
  ) then
    update public.chat_requests
      set status = 'declined', responded_at = now()
      where id = p_request_id;
    return null;
  end if;

  if not p_accept then
    update public.chat_requests
      set status = 'declined', responded_at = now()
      where id = p_request_id;
    return null;
  end if;

  insert into public.chat_conversations default values returning id into v_conversation;
  insert into public.chat_members(conversation_id, user_id)
    values (v_conversation, v_request.sender_id), (v_conversation, v_request.recipient_id);

  update public.chat_requests
    set status = 'accepted', conversation_id = v_conversation, responded_at = now()
    where id = p_request_id;

  return v_conversation;
end;
$$;

create or replace function public.my_chat_conversations()
returns table(
  conversation_id uuid,
  peer_user_id uuid,
  peer_username text,
  peer_display_name text,
  last_message text,
  last_message_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select c.id, peer.user_id, peer.username,
         coalesce(nullif(peer.display_name, ''), peer.username),
         recent.last_body,
         coalesce(recent.last_at, c.created_at)
  from public.chat_conversations c
  join public.chat_members mine
    on mine.conversation_id = c.id and mine.user_id = auth.uid()
  join public.chat_members other
    on other.conversation_id = c.id and other.user_id <> auth.uid()
  join public.user_profiles peer on peer.user_id = other.user_id
  left join lateral (
    select case when m.kind = 'voice' then 'Voice message' else m.body end as last_body,
           m.created_at as last_at
    from public.chat_messages m
    where m.conversation_id = c.id
    order by m.created_at desc
    limit 1
  ) recent on true
  where not exists (
    select 1 from public.chat_blocks b
    where (b.blocker_id = auth.uid() and b.blocked_id = other.user_id)
       or (b.blocker_id = other.user_id and b.blocked_id = auth.uid())
  )
  order by coalesce(recent.last_at, c.created_at) desc;
$$;

create or replace function public.block_chat_user(p_target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or p_target_user_id is null or p_target_user_id = auth.uid() then
    raise exception 'Invalid block request';
  end if;
  insert into public.chat_blocks(blocker_id, blocked_id)
  values(auth.uid(), p_target_user_id)
  on conflict do nothing;
  update public.chat_requests
    set status = 'declined', responded_at = now()
    where status = 'pending'
      and ((sender_id = auth.uid() and recipient_id = p_target_user_id)
        or (sender_id = p_target_user_id and recipient_id = auth.uid()));
end;
$$;

create or replace function public.report_chat_user(
  p_target_user_id uuid,
  p_reason text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_report_id uuid;
begin
  if auth.uid() is null or p_target_user_id is null or p_target_user_id = auth.uid() then
    raise exception 'Invalid report request';
  end if;
  if char_length(trim(coalesce(p_reason, ''))) < 8
     or char_length(trim(p_reason)) > 1000 then
    raise exception 'Report reason must be 8-1000 characters';
  end if;
  if not exists (
    select 1 from public.chat_members a
    join public.chat_members b on b.conversation_id = a.conversation_id
    where a.user_id = auth.uid() and b.user_id = p_target_user_id
  ) then
    raise exception 'You can report only a user you have chatted with';
  end if;
  insert into public.chat_reports(reporter_id, reported_user_id, reason)
  values(auth.uid(), p_target_user_id, trim(p_reason))
  returning id into v_report_id;
  return v_report_id;
end;
$$;

alter table public.chat_blocks enable row level security;
alter table public.chat_requests enable row level security;
alter table public.chat_conversations enable row level security;
alter table public.chat_members enable row level security;
alter table public.chat_messages enable row level security;
alter table public.chat_reports enable row level security;

drop policy if exists "NAVA users see their own blocks" on public.chat_blocks;
create policy "NAVA users see their own blocks" on public.chat_blocks
for select to authenticated using (blocker_id = auth.uid());

drop policy if exists "NAVA users create their own blocks" on public.chat_blocks;
create policy "NAVA users create their own blocks" on public.chat_blocks
for insert to authenticated with check (blocker_id = auth.uid() and blocked_id <> auth.uid());

drop policy if exists "NAVA users see their chat requests" on public.chat_requests;
create policy "NAVA users see their chat requests" on public.chat_requests
for select to authenticated using (sender_id = auth.uid() or recipient_id = auth.uid());

drop policy if exists "NAVA members see their conversations" on public.chat_conversations;
create policy "NAVA members see their conversations" on public.chat_conversations
for select to authenticated using (public.can_access_chat_conversation(id));

drop policy if exists "NAVA members see participants" on public.chat_members;
create policy "NAVA members see participants" on public.chat_members
for select to authenticated using (public.can_access_chat_conversation(conversation_id));

drop policy if exists "NAVA members read chat messages" on public.chat_messages;
create policy "NAVA members read chat messages" on public.chat_messages
for select to authenticated using (public.can_access_chat_conversation(conversation_id));

drop policy if exists "NAVA members send chat messages" on public.chat_messages;
create policy "NAVA members send chat messages" on public.chat_messages
for insert to authenticated
with check (
  sender_id = auth.uid()
  and public.can_access_chat_conversation(conversation_id)
);

drop policy if exists "NAVA reporters read their own reports" on public.chat_reports;
create policy "NAVA reporters read their own reports" on public.chat_reports
for select to authenticated using (reporter_id = auth.uid() or public.is_nava_admin());

drop policy if exists "NAVA users submit their own reports" on public.chat_reports;
create policy "NAVA users submit their own reports" on public.chat_reports
for insert to authenticated with check (reporter_id = auth.uid() and reported_user_id <> auth.uid());

-- Private voice-note storage. Paths must be conversation UUID / uploader UUID / file.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('nava-chat-audio', 'nava-chat-audio', false, 3145728,
        array['audio/mp4', 'audio/aac', 'audio/ogg', 'audio/webm'])
on conflict (id) do update set
  public = false,
  file_size_limit = 3145728,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "NAVA chat members read voice notes" on storage.objects;
create policy "NAVA chat members read voice notes" on storage.objects
for select to authenticated
using (
  bucket_id = 'nava-chat-audio'
  and array_length(storage.foldername(name), 1) >= 2
  and exists (
    select 1 from public.chat_members mine
    where mine.conversation_id::text = (storage.foldername(name))[1]
      and mine.user_id = auth.uid()
      and public.can_access_chat_conversation(mine.conversation_id)
  )
);

drop policy if exists "NAVA chat members upload voice notes" on storage.objects;
create policy "NAVA chat members upload voice notes" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'nava-chat-audio'
  and array_length(storage.foldername(name), 1) >= 2
  and (storage.foldername(name))[2] = auth.uid()::text
  and exists (
    select 1 from public.chat_members mine
    where mine.conversation_id::text = (storage.foldername(name))[1]
      and mine.user_id = auth.uid()
      and public.can_access_chat_conversation(mine.conversation_id)
  )
);

drop policy if exists "NAVA chat members delete own voice notes" on storage.objects;
create policy "NAVA chat members delete own voice notes" on storage.objects
for delete to authenticated
using (
  bucket_id = 'nava-chat-audio'
  and (storage.foldername(name))[2] = auth.uid()::text
  and exists (
    select 1 from public.chat_members mine
    where mine.conversation_id::text = (storage.foldername(name))[1]
      and mine.user_id = auth.uid()
      and public.can_access_chat_conversation(mine.conversation_id)
  )
);

-- Private Realtime topics for chat changes and call signaling.
drop policy if exists "NAVA chat members receive private chat events" on realtime.messages;
create policy "NAVA chat members receive private chat events"
on realtime.messages for select to authenticated
using (
  exists (
    select 1 from public.chat_members cm
    where cm.user_id = auth.uid()
      and public.can_access_chat_conversation(cm.conversation_id)
      and (
        realtime.topic() = 'nava-chat:' || cm.conversation_id::text
        or realtime.topic() = 'nava-call:' || cm.conversation_id::text
      )
  )
);

drop policy if exists "NAVA chat members send private chat events" on realtime.messages;
create policy "NAVA chat members send private chat events"
on realtime.messages for insert to authenticated
with check (
  extension = 'broadcast'
  and exists (
    select 1 from public.chat_members cm
    where cm.user_id = auth.uid()
      and public.can_access_chat_conversation(cm.conversation_id)
      and realtime.topic() = 'nava-call:' || cm.conversation_id::text
      and realtime.messages.payload ->> 'fromUserId' = auth.uid()::text
      and realtime.messages.payload ->> 'toUserId' = (
        select peer.user_id::text
        from public.chat_members peer
        where peer.conversation_id = cm.conversation_id
          and peer.user_id <> auth.uid()
        limit 1
      )
  )
);

-- Add message table to Realtime publication exactly once.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'chat_messages'
  ) then
    alter publication supabase_realtime add table public.chat_messages;
  end if;
end;
$$;

grant execute on function public.set_my_chat_profile(text, text, boolean) to authenticated;
grant execute on function public.lookup_chat_user(text) to authenticated;
grant execute on function public.send_chat_request(text) to authenticated;
grant execute on function public.my_incoming_chat_requests() to authenticated;
grant execute on function public.respond_to_chat_request(uuid, boolean) to authenticated;
grant execute on function public.my_chat_conversations() to authenticated;
grant execute on function public.block_chat_user(uuid) to authenticated;
grant execute on function public.report_chat_user(uuid, text) to authenticated;


-- Keep security-definer RPCs callable only by signed-in members.
revoke all on function public.can_access_chat_conversation(uuid) from public, anon;
revoke all on function public.set_my_chat_profile(text, text, boolean) from public, anon;
revoke all on function public.lookup_chat_user(text) from public, anon;
revoke all on function public.send_chat_request(text) from public, anon;
revoke all on function public.my_incoming_chat_requests() from public, anon;
revoke all on function public.respond_to_chat_request(uuid, boolean) from public, anon;
revoke all on function public.my_chat_conversations() from public, anon;
revoke all on function public.block_chat_user(uuid) from public, anon;
revoke all on function public.report_chat_user(uuid, text) from public, anon;

grant execute on function public.can_access_chat_conversation(uuid) to authenticated;
grant execute on function public.set_my_chat_profile(text, text, boolean) to authenticated;
grant execute on function public.lookup_chat_user(text) to authenticated;
grant execute on function public.send_chat_request(text) to authenticated;
grant execute on function public.my_incoming_chat_requests() to authenticated;
grant execute on function public.respond_to_chat_request(uuid, boolean) to authenticated;
grant execute on function public.my_chat_conversations() to authenticated;
grant execute on function public.block_chat_user(uuid) to authenticated;
grant execute on function public.report_chat_user(uuid, text) to authenticated;
