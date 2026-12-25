-- Version history: every cloud save keeps a copy of the whole dashboard, so a wrong save can be undone.
-- Only the latest 30 copies are kept.
create table if not exists public.dashboard_versions (
  id        bigserial primary key,
  saved_at  timestamptz not null default now(),
  by_user   text,
  bundle    jsonb not null
);
alter table public.dashboard_versions enable row level security;

drop policy if exists "versions read" on public.dashboard_versions;
drop policy if exists "versions add"  on public.dashboard_versions;
create policy "versions read" on public.dashboard_versions for select to authenticated using (true);
create policy "versions add"  on public.dashboard_versions for insert to authenticated with check (not public.dashboard_is_viewer());

grant select, insert on public.dashboard_versions to authenticated;
grant usage, select on sequence public.dashboard_versions_id_seq to authenticated;
revoke all on public.dashboard_versions from anon;

create or replace function public.dashboard_versions_trim() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  delete from public.dashboard_versions
   where id not in (select id from public.dashboard_versions order by saved_at desc, id desc limit 30);
  return null;
end $$;
drop trigger if exists dashboard_versions_trim on public.dashboard_versions;
create trigger dashboard_versions_trim after insert on public.dashboard_versions
  for each statement execute function public.dashboard_versions_trim();
