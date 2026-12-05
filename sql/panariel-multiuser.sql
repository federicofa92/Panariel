-- Panariel: architettura multiutente (ogni elemento ha un proprietario).
-- Lanciare come supabase_admin, in una sola transazione. Rieseguibile.
-- ADMIN = federicofa92@gmail.com
do $$ begin
  if not exists (select 1 from auth.users where id = '3ece683a-3152-4742-ae94-345ed24abfd7') then
    raise exception 'Utente admin non trovato: migrazione annullata';
  end if;
end $$;

-- 1) Profili (uno per utente): visibilita' pubblica + preferenze (colori label ecc.)
create table if not exists panariel.profiles (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  handle     text unique,
  is_public  boolean not null default false,
  prefs      jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table panariel.profiles enable row level security;
drop policy if exists "profiles read"   on panariel.profiles;
drop policy if exists "profiles insert" on panariel.profiles;
drop policy if exists "profiles update" on panariel.profiles;
create policy "profiles read"   on panariel.profiles for select to anon, authenticated using (is_public or user_id = auth.uid());
create policy "profiles insert" on panariel.profiles for insert to authenticated with check (user_id = auth.uid());
create policy "profiles update" on panariel.profiles for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on panariel.profiles to anon;
grant select, insert, update on panariel.profiles to authenticated;
grant all on panariel.profiles to service_role;

-- riga dell'admin: pubblica (il sito panariel.com legge i suoi elementi)
insert into panariel.profiles (user_id, handle, is_public)
values ('3ece683a-3152-4742-ae94-345ed24abfd7', 'federico', true)
on conflict (user_id) do update set is_public = true;

-- 2) Elementi: proprietario
alter table panariel.elements add column if not exists user_id uuid references auth.users(id) on delete cascade;
update panariel.elements set user_id = '3ece683a-3152-4742-ae94-345ed24abfd7' where user_id is null;
alter table panariel.elements alter column user_id set default auth.uid();
alter table panariel.elements alter column user_id set not null;
create index if not exists elements_user_idx on panariel.elements (user_id);

drop policy if exists "public read elements"   on panariel.elements;
drop policy if exists "only me insert elements" on panariel.elements;
drop policy if exists "only me update elements" on panariel.elements;
drop policy if exists "only me delete elements" on panariel.elements;
drop policy if exists "read own or public elements" on panariel.elements;
drop policy if exists "own insert elements" on panariel.elements;
drop policy if exists "own update elements" on panariel.elements;
drop policy if exists "own delete elements" on panariel.elements;

create policy "read own or public elements" on panariel.elements
  for select to anon, authenticated
  using (user_id = auth.uid()
         or exists (select 1 from panariel.profiles p where p.user_id = elements.user_id and p.is_public));
create policy "own insert elements" on panariel.elements
  for insert to authenticated with check (user_id = auth.uid());
create policy "own update elements" on panariel.elements
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own delete elements" on panariel.elements
  for delete to authenticated using (user_id = auth.uid());

-- 3) Aspetto: per utente
alter table panariel.site_settings add column if not exists user_id uuid references auth.users(id) on delete cascade;
update panariel.site_settings set user_id = '3ece683a-3152-4742-ae94-345ed24abfd7' where user_id is null;
alter table panariel.site_settings alter column user_id set default auth.uid();
alter table panariel.site_settings alter column user_id set not null;
alter table panariel.site_settings drop constraint if exists site_settings_pkey;
alter table panariel.site_settings add primary key (user_id, key);

drop policy if exists "public read settings"   on panariel.site_settings;
drop policy if exists "only me insert settings" on panariel.site_settings;
drop policy if exists "only me update settings" on panariel.site_settings;
drop policy if exists "only me delete settings" on panariel.site_settings;
drop policy if exists "read own or public settings" on panariel.site_settings;
drop policy if exists "own insert settings" on panariel.site_settings;
drop policy if exists "own update settings" on panariel.site_settings;
drop policy if exists "own delete settings" on panariel.site_settings;
create policy "read own or public settings" on panariel.site_settings
  for select to anon, authenticated
  using (user_id = auth.uid()
         or exists (select 1 from panariel.profiles p where p.user_id = site_settings.user_id and p.is_public));
create policy "own insert settings" on panariel.site_settings for insert to authenticated with check (user_id = auth.uid());
create policy "own update settings" on panariel.site_settings for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own delete settings" on panariel.site_settings for delete to authenticated using (user_id = auth.uid());

-- 4) Immagini: l'admin conserva tutto; ogni utente scrive solo nella propria cartella <uid>/...
drop policy if exists "own folder upload panariel media" on storage.objects;
drop policy if exists "own folder delete panariel media" on storage.objects;
create policy "own folder upload panariel media" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'panariel-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "own folder delete panariel media" on storage.objects
  for delete to authenticated
  using (bucket_id = 'panariel-media' and (storage.foldername(name))[1] = auth.uid()::text);

-- 5) Controllo finale
do $$ declare n int; begin
  select count(*) into n from panariel.elements where user_id <> '3ece683a-3152-4742-ae94-345ed24abfd7';
  if n > 0 then raise exception 'Elementi con proprietario inatteso: %', n; end if;
end $$;
