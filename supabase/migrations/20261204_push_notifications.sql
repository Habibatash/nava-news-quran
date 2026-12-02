-- Idempotent server-side push delivery log for NAVA published news.
create table if not exists public.push_notification_log (
  article_id bigint primary key references public.articles(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'sent', 'failed')),
  attempt_count integer not null default 1 check (attempt_count > 0),
  last_error text,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.push_notification_log enable row level security;
revoke all on public.push_notification_log from anon, authenticated;
grant all on public.push_notification_log to service_role;

-- Atomically prevent duplicate notifications for the same published article.
-- A failed delivery can be retried; pending/sent rows cannot be claimed twice.
create or replace function public.claim_nava_news_push(p_article_id bigint)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_claimed boolean := false;
begin
  insert into public.push_notification_log (article_id, status, attempt_count)
  values (p_article_id, 'pending', 1)
  on conflict (article_id) do update
    set status = 'pending',
        attempt_count = public.push_notification_log.attempt_count + 1,
        last_error = null,
        updated_at = now()
    where public.push_notification_log.status = 'failed'
  returning true into v_claimed;

  return coalesce(v_claimed, false);
end;
$$;

revoke all on function public.claim_nava_news_push(bigint) from public, anon, authenticated;
grant execute on function public.claim_nava_news_push(bigint) to service_role;
