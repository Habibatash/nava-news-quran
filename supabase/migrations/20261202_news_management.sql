-- NAVA News Management: privacy-preserving view counts.
-- One app installation contributes at most one view per published story per UTC day.
-- No IP address, email address, or personal identity is collected for this counter.
create table if not exists public.article_view_events (
  article_id bigint not null references public.articles(id) on delete cascade,
  viewer_key uuid not null,
  viewed_on date not null default (now() at time zone 'utc')::date,
  created_at timestamptz not null default now(),
  primary key (article_id, viewer_key, viewed_on)
);
create index if not exists article_view_events_date_idx on public.article_view_events(viewed_on desc);
alter table public.article_view_events enable row level security;
-- Deliberately no direct client policies. View counting is available only via the RPC.

create or replace function public.record_article_view(p_article_id bigint, p_viewer_key uuid)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_inserted integer := 0;
  v_count bigint;
begin
  if p_article_id is null or p_article_id < 1 or p_viewer_key is null then
    raise exception 'Invalid article view request';
  end if;
  if not exists (select 1 from public.articles where id = p_article_id and status = 'published') then
    return null;
  end if;
  insert into public.article_view_events(article_id, viewer_key, viewed_on)
  values (p_article_id, p_viewer_key, (now() at time zone 'utc')::date)
  on conflict (article_id, viewer_key, viewed_on) do nothing;
  get diagnostics v_inserted = row_count;
  if v_inserted = 1 then
    update public.articles set view_count = view_count + 1
      where id = p_article_id and status = 'published'
      returning view_count into v_count;
  else
    select view_count into v_count from public.articles
      where id = p_article_id and status = 'published';
  end if;
  return v_count;
end;
$$;
revoke all on function public.record_article_view(bigint, uuid) from public;
grant execute on function public.record_article_view(bigint, uuid) to anon, authenticated;
