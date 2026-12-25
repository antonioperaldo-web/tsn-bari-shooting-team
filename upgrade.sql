-- Migrazione TSN Bari Shooting Team: aggiunge categorie atleta, gare e risultati.
-- Da eseguire una sola volta (o in sicurezza più volte) su un database già esistente.
alter table public.profiles add column if not exists gender text;
alter table public.profiles add column if not exists birth_year integer;
alter table public.profiles add column if not exists category text;
alter table public.events add column if not exists event_type text not null default 'training';
alter table public.events enable row level security;

create table if not exists public.results (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  specialty_code text not null,
  specialty_name text not null,
  discipline text not null check (discipline in ('pistol','rifle','moving')),
  category text,
  gender text,
  series_count integer not null,
  series jsonb not null default '[]'::jsonb,
  total numeric(8,2) not null default 0,
  is_decimal boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(athlete_id,event_id,specialty_code)
);
alter table public.results add column if not exists series_count integer not null default 1;
alter table public.results add column if not exists updated_at timestamptz not null default now();
alter table public.results enable row level security;
create or replace function public.is_coach()
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.profiles where id=auth.uid() and role='coach');
$$;
grant execute on function public.is_coach() to authenticated;
grant usage on schema public to authenticated;
drop policy if exists events_coach_update on public.events;
create policy events_coach_update on public.events for update to authenticated using (
 public.is_coach()
) with check (public.is_coach());
grant select, insert, update on public.results to authenticated;
grant update on public.events to authenticated;
drop policy if exists results_read on public.results;
drop policy if exists results_athlete_insert on public.results;
drop policy if exists results_athlete_update on public.results;
create policy results_read on public.results for select to authenticated using (
 athlete_id=auth.uid()
 or public.is_coach()
 or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=results.athlete_id)
);
create policy results_athlete_insert on public.results for insert to authenticated with check (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
);
create policy results_athlete_update on public.results for update to authenticated using (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
) with check (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
);
create index if not exists results_athlete_idx on public.results(athlete_id,created_at desc);
create index if not exists results_event_idx on public.results(event_id);
create unique index if not exists results_unique_entry_idx on public.results(athlete_id,event_id,specialty_code);
create index if not exists events_type_date_idx on public.events(event_type,starts_at);


-- TSN Bari: correzione permessi profili e gestione ruoli (eseguire una sola volta o più volte in sicurezza)
-- Da eseguire in Supabase > SQL Editor con l'account proprietario del progetto.

alter table public.profiles enable row level security;

create or replace function public.is_coach()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'coach'
  );
$$;

grant execute on function public.is_coach() to authenticated;
grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;

drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles
for select to authenticated
using (
  id = auth.uid()
  or public.is_coach()
  or exists (
    select 1 from public.parent_links pl
    where pl.parent_id = auth.uid() and pl.athlete_id = profiles.id
  )
);

drop policy if exists profiles_update_coach on public.profiles;
create policy profiles_update_coach on public.profiles
for update to authenticated
using (public.is_coach())
with check (public.is_coach());

-- I genitori possono leggere solo i collegamenti a loro intestati; il tecnico li gestisce.
alter table public.parent_links enable row level security;
grant select, insert, delete on public.parent_links to authenticated;
drop policy if exists parent_links_read on public.parent_links;
create policy parent_links_read on public.parent_links
for select to authenticated
using (parent_id = auth.uid() or public.is_coach());
drop policy if exists parent_links_coach_insert on public.parent_links;
create policy parent_links_coach_insert on public.parent_links
for insert to authenticated
with check (public.is_coach());
drop policy if exists parent_links_coach_delete on public.parent_links;
create policy parent_links_coach_delete on public.parent_links
for delete to authenticated
using (public.is_coach());
