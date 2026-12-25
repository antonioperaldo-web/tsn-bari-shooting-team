-- TSN Bari Shooting Team - schema completo e aggiornamento ISSF 2026
-- Eseguire in Supabase > SQL Editor con l'account proprietario del progetto.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'athlete' check (role in ('coach','athlete','parent')),
  discipline text not null default 'other',
  gender text,
  birth_year integer,
  category text,
  created_at timestamptz not null default now()
);
alter table public.profiles add column if not exists gender text;
alter table public.profiles add column if not exists birth_year integer;
alter table public.profiles add column if not exists category text;

create table if not exists public.parent_links (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.profiles(id) on delete cascade,
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  unique(parent_id, athlete_id)
);
create table if not exists public.challenges (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  xp_reward integer not null default 0,
  discipline text not null default 'all',
  due_at date,
  is_active boolean not null default true,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create table if not exists public.challenge_submissions (
  id uuid primary key default gen_random_uuid(),
  challenge_id uuid not null references public.challenges(id) on delete cascade,
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'submitted' check (status in ('submitted','approved','rejected')),
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles(id),
  unique(challenge_id, athlete_id)
);
create table if not exists public.achievements (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  description text,
  xp_reward integer not null default 0,
  awarded_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create table if not exists public.xp_ledger (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  points integer not null default 0,
  reason text not null,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  starts_at timestamptz not null,
  location text,
  description text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
alter table public.events add column if not exists event_type text not null default 'training';
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  body text not null,
  author_id uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create table if not exists public.progress_notes (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.profiles(id) on delete cascade,
  note text not null,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

-- Risultati: un atleta può avere un risultato per ogni evento e specialità.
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

-- Trigger per creare il profilo base quando il responsabile invita un utente.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,display_name,role)
  values(new.id,coalesce(new.raw_user_meta_data->>'display_name',split_part(new.email,'@',1)),'athlete')
  on conflict(id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- RPC: solo il tecnico approva/rifiuta una richiesta e assegna XP una sola volta.
create or replace function public.review_challenge_submission(submission_id uuid, approve boolean)
returns void language plpgsql security definer set search_path=public as $$
declare s public.challenge_submissions%rowtype;
declare coach_ok boolean;
declare reward integer;
declare challenge_title text;
begin
  select exists(select 1 from public.profiles where id=auth.uid() and role='coach') into coach_ok;
  if not coach_ok then raise exception 'Operazione riservata al tecnico'; end if;
  select * into s from public.challenge_submissions where id=submission_id for update;
  if not found then raise exception 'Richiesta non trovata'; end if;
  if s.status <> 'submitted' then raise exception 'Richiesta già gestita'; end if;
  update public.challenge_submissions
    set status=case when approve then 'approved' else 'rejected' end,
        reviewed_at=now(), reviewed_by=auth.uid()
    where id=submission_id;
  if approve then
    select xp_reward,title into reward,challenge_title from public.challenges where id=s.challenge_id;
    insert into public.xp_ledger(athlete_id,points,reason,created_by)
    values(s.athlete_id,coalesce(reward,0),'Sfida: '||coalesce(challenge_title,'Completata'),auth.uid());
  end if;
end; $$;
grant execute on function public.review_challenge_submission(uuid,boolean) to authenticated;

-- Helper SECURITY DEFINER: evita ricorsione delle policy RLS quando si verifica il ruolo.
create or replace function public.is_coach()
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.profiles where id=auth.uid() and role='coach');
$$;
grant execute on function public.is_coach() to authenticated;

-- RLS
alter table public.profiles enable row level security;
alter table public.parent_links enable row level security;
alter table public.challenges enable row level security;
alter table public.challenge_submissions enable row level security;
alter table public.achievements enable row level security;
alter table public.xp_ledger enable row level security;
alter table public.events enable row level security;
alter table public.posts enable row level security;
alter table public.progress_notes enable row level security;
alter table public.results enable row level security;

-- Rimozione delle sole policy gestite da questo progetto (senza toccare policy esterne).
drop policy if exists profiles_read on public.profiles;
drop policy if exists profiles_update_coach on public.profiles;
drop policy if exists parent_links_read on public.parent_links;
drop policy if exists parent_links_coach_insert on public.parent_links;
drop policy if exists parent_links_coach_delete on public.parent_links;
drop policy if exists challenges_read on public.challenges;
drop policy if exists challenges_coach_insert on public.challenges;
drop policy if exists challenges_coach_update on public.challenges;
drop policy if exists submissions_read on public.challenge_submissions;
drop policy if exists submissions_athlete_insert on public.challenge_submissions;
drop policy if exists achievements_read on public.achievements;
drop policy if exists achievements_coach_insert on public.achievements;
drop policy if exists xp_read on public.xp_ledger;
drop policy if exists xp_coach_insert on public.xp_ledger;
drop policy if exists events_read on public.events;
drop policy if exists events_coach_insert on public.events;
drop policy if exists events_coach_delete on public.events;
drop policy if exists events_coach_update on public.events;
drop policy if exists posts_read on public.posts;
drop policy if exists posts_coach_insert on public.posts;
drop policy if exists notes_coach_all on public.progress_notes;
drop policy if exists results_read on public.results;
drop policy if exists results_athlete_insert on public.results;
drop policy if exists results_athlete_update on public.results;

create policy profiles_read on public.profiles for select to authenticated using (
 id=auth.uid()
 or public.is_coach()
 or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=profiles.id)
);
create policy profiles_update_coach on public.profiles for update to authenticated using (
 public.is_coach()
) with check (
 public.is_coach()
);

create policy parent_links_read on public.parent_links for select to authenticated using (
 parent_id=auth.uid() or public.is_coach()
);
create policy parent_links_coach_insert on public.parent_links for insert to authenticated with check (
 public.is_coach()
);
create policy parent_links_coach_delete on public.parent_links for delete to authenticated using (
 public.is_coach()
);

create policy challenges_read on public.challenges for select to authenticated using (
 is_active or public.is_coach()
);
create policy challenges_coach_insert on public.challenges for insert to authenticated with check (
 public.is_coach()
);
create policy challenges_coach_update on public.challenges for update to authenticated using (
 public.is_coach()
) with check (
 public.is_coach()
);

create policy submissions_read on public.challenge_submissions for select to authenticated using (
 athlete_id=auth.uid()
 or public.is_coach()
 or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=challenge_submissions.athlete_id)
);
create policy submissions_athlete_insert on public.challenge_submissions for insert to authenticated with check (
 athlete_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='athlete')
);

create policy achievements_read on public.achievements for select to authenticated using (
 athlete_id=auth.uid()
 or public.is_coach()
 or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=achievements.athlete_id)
);
create policy achievements_coach_insert on public.achievements for insert to authenticated with check (
 public.is_coach()
);

create policy xp_read on public.xp_ledger for select to authenticated using (
 athlete_id=auth.uid()
 or public.is_coach()
 or exists(select 1 from public.parent_links pl where pl.parent_id=auth.uid() and pl.athlete_id=xp_ledger.athlete_id)
);
create policy xp_coach_insert on public.xp_ledger for insert to authenticated with check (
 public.is_coach()
);

create policy events_read on public.events for select to authenticated using (true);
create policy events_coach_insert on public.events for insert to authenticated with check (
 public.is_coach()
);
create policy events_coach_delete on public.events for delete to authenticated using (
 public.is_coach()
);
create policy events_coach_update on public.events for update to authenticated using (
 public.is_coach()
) with check (public.is_coach());

create policy posts_read on public.posts for select to authenticated using (true);
create policy posts_coach_insert on public.posts for insert to authenticated with check (
 public.is_coach()
);

create policy notes_coach_all on public.progress_notes for all to authenticated using (
 public.is_coach()
) with check (
 public.is_coach()
);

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

grant select, insert, update on public.results to authenticated;
grant select, insert, update, delete on public.events to authenticated;

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, delete on public.parent_links to authenticated;
grant select, insert, update on public.challenges to authenticated;
grant select, insert on public.challenge_submissions to authenticated;
grant select, insert on public.achievements to authenticated;
grant select, insert on public.xp_ledger to authenticated;
grant select, insert, update, delete on public.events to authenticated;
grant select, insert on public.posts to authenticated;
grant select, insert, update, delete on public.progress_notes to authenticated;
grant select, insert, update on public.results to authenticated;


-- Migrazione inclusa: risultati atleta e dashboard tecnico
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
