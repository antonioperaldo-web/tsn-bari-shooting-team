-- TSN Bari Shooting Team - migrazione risultati e consultazione coach
-- Eseguire in Supabase > SQL Editor. Idempotente.
alter table public.results enable row level security;
grant select, insert, update on public.results to authenticated;
grant select on public.events to authenticated;
create or replace function public.is_coach()
returns boolean language sql stable security definer set search_path=public as $$
 select exists (select 1 from public.profiles where id=auth.uid() and role='coach');
$$;
grant execute on function public.is_coach() to authenticated;
drop policy if exists results_read on public.results;
create policy results_read on public.results for select to authenticated using (
 athlete_id=auth.uid() or public.is_coach() or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=results.athlete_id)
);
drop policy if exists results_athlete_insert on public.results;
create policy results_athlete_insert on public.results for insert to authenticated with check (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
);
drop policy if exists results_athlete_update on public.results;
create policy results_athlete_update on public.results for update to authenticated using (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
) with check (athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete'));
create unique index if not exists results_unique_entry_idx on public.results(athlete_id,event_id,specialty_code);
create index if not exists results_athlete_idx on public.results(athlete_id,created_at desc);
create index if not exists results_event_idx on public.results(event_id);
