# Panariel — setup e manutenzione (Supabase self-hosted)

Aggiornato: 5 dicembre 2026. Dal passaggio al server, Panariel non usa più il
progetto cloud condiviso con Mocambox, Phileas e Agendina.

## Architettura

- **Sito**: file statici (`index.html`, `Panariel.js`, `Style.css`, immagini) su Vercel,
  progetto `panariel`, dominio `panariel.com` (il vecchio `pan-ariel.com` reindirizza
  fino al 14 luglio 2027). Il deploy parte da solo a ogni push su `main`.
- **Pannello admin**: `admin.html`, stessa cartella, raggiungibile da `https://panariel.com/admin.html`.
  Login email e password, solo per l'utente admin (UUID nelle policy RLS).
- **Backend**: Supabase self-hosted su `https://sail.fabspacelab.com` (VPS Hetzner, Docker).
  Un'istanza, uno schema per app. Panariel usa lo schema `panariel`.
- **Dati**: tabella `panariel.elements` (id, type, content jsonb, created_at, broken,
  checked_at, content_name, smorfia_number).
- **Immagini**: bucket pubblico `panariel-media` (cartelle `migrated/` e `uploads/`),
  salvate come URL completo dentro `content`.
- **Chiavi nel codice**: solo URL e chiave anonima, in `Panariel.js` e `admin.html`.
  La chiave anonima è pubblica per natura. Non mettere mai nel repository `service_role`,
  `JWT_SECRET` o password.

## Uso quotidiano

1. Apri `https://panariel.com/admin.html` e fai login.
2. Schede: Nuovo elemento, Database (ricerca, modifica, elimina), Smorfia, Diagnostica
   (link rotti, pulsante di scansione), Log.
3. Le immagini caricate vengono compresse nel browser (max 1920 px, JPEG 0.82) e
   salvate nel bucket.

## Prova in locale

Non aprire `admin.html` dal disco (origine `null`). Servi la cartella:

    cd C:\SviluppoApp\Panariel
    npx serve .

e apri `http://localhost:3000/admin.html`.

## Pubblicare una modifica

GitHub Desktop: commit su `main`, Push. Vercel pubblica in circa un minuto.
Per annullare: History, clic destro sul commit, Revert changes in commit, Push.

## Operazioni sul server

Accesso: `ssh federico@138.201.187.136`, poi `cd ~/supabase-project`.

- **Modifiche di struttura** (tabelle, policy, permessi) come `supabase_admin`, non da Studio:

      docker exec -i supabase-db psql -U supabase_admin -d postgres -v ON_ERROR_STOP=1 --single-transaction < file.sql

- **Schemi esposti all'API**: variabile `PGRST_DB_SCHEMAS` nel `.env` del server
  (ora `public,graphql_public,basilico,eleonora,panariel`). Dopo ogni modifica:
  `docker compose up -d rest`.
- **Backup**: automatico ogni notte alle 03:30 su Cloudflare R2 (`pg_dumpall` più cartella
  `storage`). Manuale: `sudo /usr/local/bin/backup-supabase.sh`. Farlo prima di operazioni rischiose.
- **Password admin dimenticata**: si reimposta sul server con SQL. L'account è condiviso con
  Basilico. Digita la password con `read -s -p "Nuova password: " NEWPW`, poi:

      printf "update auth.users set encrypted_password = extensions.crypt(:'pw', extensions.gen_salt('bf')), updated_at = now() where email='federicofa92@gmail.com';\n" | docker exec -i supabase-db psql -U supabase_admin -d postgres -v ON_ERROR_STOP=1 -v pw="$NEWPW"

  e infine `unset NEWPW`. Non incollare mai la password in chat o nel codice.

## Policy attive

- `panariel.elements`: lettura pubblica; inserimento, modifica, eliminazione solo per l'UUID admin
  del server (`3ece683a-3152-4742-ae94-345ed24abfd7`).
- `storage.objects` (bucket `panariel-media`): lettura pubblica; upload ed eliminazione solo admin.
- File di riferimento: `panariel-server-setup.sql` (rieseguibile).

## Cloud vecchio

Il progetto cloud condiviso è rimasto intatto come rete di sicurezza fino al **19 dicembre 2026**.
Dopo quella data, se tutto va bene, si cancellano solo lo schema `panariel` e il bucket
`panariel-media` dal cloud, mai il progetto (serve ad altre app). Non modificare contenuti dal cloud.

## File obsoleti

`migrate-data.js`, `backfill-database.js`, `check-links.js`, `supabase-schema.sql`,
`add-link-health.sql`, `add-content-name-smorfia.sql`, `elements.json` servivano per la
migrazione dal vecchio sistema o dal cloud. Non usarli sul server. Quelli con `service_role`
restano fuori dal repository, in `Migrazione Temporanea/` (nel `.gitignore`).

## Multiutente (dal 2026-12-05)
- Ogni elemento (`panariel.elements`) e ogni impostazione di aspetto (`panariel.site_settings`) ha un proprietario (`user_id`). Ognuno modifica solo i propri.
- `panariel.profiles`: una riga per utente; `is_public = true` rende leggibili i suoi elementi anche senza login (il sito panariel.com legge quelli di Federico: `OWNER_ID` in `Panariel.js`). Contiene anche `prefs` (colori delle label).
- Immagini: nuove in `panariel-media/<uid>/...`; l'admin puo' ancora scrivere ovunque.
- Migrazione: `panariel-multiuser.sql` (prima il backup, poi lo SQL, poi pubblicare `Panariel.js` e `app/index.html`).
- Rollback: ripristinare il backup del database (`/usr/local/bin/backup-supabase.sh` crea quello pre-migrazione).
