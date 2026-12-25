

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
