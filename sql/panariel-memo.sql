-- Panariel: tabella "memo" (film, serie e libri da vedere/leggere), una lista per utente.
-- Lanciare come supabase_admin, in una sola transazione. Rieseguibile.
create table if not exists panariel.memo (
  id         bigint generated always as identity primary key,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind       text not null check (kind in ('film', 'series', 'book')),
  title      text not null,
  creator    text,
  year       int,
  poster_url text,
  extra      jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists memo_user_idx on panariel.memo (user_id);

alter table panariel.memo enable row level security;
drop policy if exists "own memo select" on panariel.memo;
drop policy if exists "own memo insert" on panariel.memo;
drop policy if exists "own memo update" on panariel.memo;
drop policy if exists "own memo delete" on panariel.memo;
create policy "own memo select" on panariel.memo for select to authenticated using (user_id = auth.uid());
create policy "own memo insert" on panariel.memo for insert to authenticated with check (user_id = auth.uid());
create policy "own memo update" on panariel.memo for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own memo delete" on panariel.memo for delete to authenticated using (user_id = auth.uid());

grant select, insert, update, delete on panariel.memo to authenticated;
grant usage, select on all sequences in schema panariel to authenticated;
grant all on panariel.memo to service_role;
