# Panariel — setup del nuovo sistema

## 1. Nel progetto Supabase condiviso (quello di Agendina/Phileas)

1. Apri **SQL Editor** e incolla il contenuto di `supabase-schema.sql`. Eseguilo.
2. Vai in **Settings > API > Exposed schemas** e aggiungi `panariel` alla lista.
3. Vai in **Authentication > Users > Add user** e crea il tuo utente admin (email + password). Sarà l'unico account che può scrivere/cancellare elementi, tramite `admin.html`. Non abilitare la registrazione pubblica.
4. Sempre in **Settings > API**, copia:
   - **Project URL**
   - **anon public key** (NON la service_role — quella mai nel browser)

## 2. Migrazione dei contenuti esistenti (una tantum)

1. In locale, in una cartella qualsiasi:
   ```
   npm install @supabase/supabase-js
   ```
2. Metti `migrate-data.js` ed `elements.json` nella stessa cartella.
3. Apri `migrate-data.js` e compila `SUPABASE_URL` e `SERVICE_ROLE_KEY` (questa la trovi in Settings > API > "service_role secret" — tienila privata, usala solo qui in locale, mai committarla).
4. Esegui:
   ```
   node migrate-data.js
   ```
   Scarica le 14 immagini ancora su postimg.cc, le carica nel bucket `panariel-media`, e inserisce tutti i 158 elementi (con gli URL immagine aggiornati) nella tabella `panariel.elements`.
5. Verifica su Supabase (Table Editor e Storage) che tutto sia arrivato.

## 3. Aggiorna i file del sito

In `Panariel.js` e in `admin.html`, sostituisci:
```js
const SUPABASE_URL = 'https://YOUR-PROJECT.supabase.co';
const SUPABASE_ANON_KEY = 'YOUR-ANON-KEY';
```
con i valori reali copiati al punto 1.4 (stessi in entrambi i file — è la chiave pubblica, va bene sia nel sito che nell'admin).

## 4. Deploy

Fai push di tutti i file nel repo come al solito (`index.html`, `Style.css`, `Panariel.js`, `admin.html`, `BWpanariello OK.png`). `admin.html` non è linkato da nessuna parte nel sito pubblico: ci accedi visitando direttamente `tuosito.com/admin.html`, protetto dal login.

## 5. Da quel momento in poi

- Per aggiungere un elemento: apri `admin.html`, accedi, scegli il tipo, compila, carica l'eventuale immagine (viene compressa automaticamente), premi "Aggiungi elemento". Compare subito nel sito pubblico, senza toccare codice né fare push.
- Per cancellare un elemento: stessa pagina, lista in basso, "Elimina".
- `Panariel.js` e `Data.json` non vanno più modificati manualmente per i contenuti (Data.json in particolare non è nemmeno più usato: era già disallineato dai dati reali dentro `Panariel.js`).

## File modificati/creati
- `supabase-schema.sql` — da eseguire una volta su Supabase
- `elements.json` — i tuoi 158 elementi attuali, estratti automaticamente da `Panariel.js` (serve solo per la migrazione)
- `migrate-data.js` — script una tantum di migrazione (locale, Node.js)
- `Panariel.js` — aggiornato per leggere i contenuti da Supabase invece che dall'array hardcoded
- `index.html` — aggiunta la libreria supabase-js
- `admin.html` — nuovo, pannello di amministrazione

## Nota su "Basilico"
Hai menzionato un altro progetto Supabase (Basilico) come alternativa. Ho proceduto con l'istanza condivisa come confermato, perché è coerente con l'isolamento per schema che hai già impostato per Agendina/Phileas e non richiede di rivedere il codice di un altro progetto. Se in futuro vuoi spostare Panariel su Basilico, è una migrazione separata (stessa tabella/schema, solo endpoint diverso) — fammi sapere quando avrai chiaro cosa c'è già dentro Basilico e ti aiuto a fare il travaso.
