-- ============================================================
-- Panariel — schema setup per l'istanza Supabase condivisa
-- Da eseguire nel SQL Editor del progetto Supabase (quello
-- condiviso con Agendina/Phileas), UNA SOLA VOLTA.
-- ============================================================

-- 1. Schema dedicato, coerente con l'isolamento già fatto per gli altri progetti
create schema if not exists panariel;

-- 2. Tabella degli elementi
create table if not exists panariel.elements (
  id bigint generated always as identity primary key,
  type text not null,
  content jsonb not null,
  created_at timestamptz not null default now()
);

comment on table panariel.elements is 'Contenuti mostrati a rotazione sul sito Panariel';
comment on column panariel.elements.content is 'Stringa per i tipi semplici (text, video, image, playlist, spotify-song, streetview); array [testo, valore] per i tipi combinati (text-*)';

-- 3. Row Level Security: lettura pubblica, scrittura solo autenticati (= te, dall'admin panel)
alter table panariel.elements enable row level security;

create policy "public read elements"
  on panariel.elements for select
  to anon, authenticated
  using (true);

create policy "authenticated insert elements"
  on panariel.elements for insert
  to authenticated
  with check (true);

create policy "authenticated update elements"
  on panariel.elements for update
  to authenticated
  using (true)
  with check (true);

create policy "authenticated delete elements"
  on panariel.elements for delete
  to authenticated
  using (true);

-- 4. Permessi di base sullo schema/tabella (necessari anche con RLS attiva)
grant usage on schema panariel to anon, authenticated;
grant select on panariel.elements to anon, authenticated;
grant insert, update, delete on panariel.elements to authenticated;
grant usage, select on all sequences in schema panariel to authenticated;

-- 5. Storage bucket per le immagini (pubblico in lettura)
insert into storage.buckets (id, name, public)
values ('panariel-media', 'panariel-media', true)
on conflict (id) do nothing;

create policy "public read panariel media"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'panariel-media');

create policy "authenticated upload panariel media"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'panariel-media');

create policy "authenticated delete panariel media"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'panariel-media');

-- ============================================================
-- Dopo aver eseguito questo script, due cose manuali da dashboard:
--
-- A) Settings > API > "Exposed schemas": aggiungi "panariel" alla lista
--    (altrimenti PostgREST non espone la tabella al client).
--
-- B) Authentication > Users > "Add user": crea il TUO utente admin
--    (email + password). Sarà l'unico account che può scrivere,
--    tramite admin.html. Non lasciare aperta la registrazione pubblica.
-- ============================================================
