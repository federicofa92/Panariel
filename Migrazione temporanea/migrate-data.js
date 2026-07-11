// ============================================================
// migrate-data.js
//
// Script una tantum: legge elements.json (i 158 elementi attuali),
// scarica le 14 immagini ancora ospitate su postimg.cc, le carica
// nel bucket Supabase "panariel-media", e inserisce tutti gli
// elementi (con gli URL immagine aggiornati) nella tabella
// panariel.elements.
//
// USO:
//   1. npm install @supabase/supabase-js   (richiede Node 18+)
//   2. Compila SUPABASE_URL e SERVICE_ROLE_KEY qui sotto
//      (Settings > API > "service_role" secret — MAI usarla nel
//      browser o nell'admin panel, solo qui in locale)
//   3. node migrate-data.js
//
// Esegui questo script UNA SOLA VOLTA. Se lo rilanci, ricontrolla
// il bucket/tabella per evitare doppioni (usa upsert per le immagini,
// ma l'inserimento in tabella non deduplica).
// ============================================================

const fs = require('fs');
const path = require('path');
const { createClient } = require('@supabase/supabase-js');

const SUPABASE_URL = 'hhttps://mpujqzupeismhxyqqpms.supabase.co';
const SERVICE_ROLE_KEY = 'sb_publishable_XEhXjrrKvn-jpczuTH2dVA_3ciYT5cB';

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  db: { schema: 'panariel' },
});

const elements = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'elements.json'), 'utf8')
).elements;

async function uploadImage(url, filename) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`Download fallito per ${url}: ${res.status}`);
  const buffer = Buffer.from(await res.arrayBuffer());
  const ext = (filename.split('.').pop() || 'jpg').toLowerCase();
  const contentType = ext === 'png' ? 'image/png' : 'image/jpeg';
  const storagePath = `migrated/${filename}`;

  const { error } = await supabase.storage
    .from('panariel-media')
    .upload(storagePath, buffer, { contentType, upsert: true });
  if (error) throw error;

  const { data } = supabase.storage.from('panariel-media').getPublicUrl(storagePath);
  return data.publicUrl;
}

async function run() {
  const toInsert = [];

  for (const el of elements) {
    const row = { type: el.type, content: el.content };

    if (el.type === 'image') {
      const originalUrl = el.content;
      const filename = `${el.id}-${originalUrl.split('/').pop()}`;
      console.log(`Migro immagine #${el.id} (${originalUrl})...`);
      row.content = await uploadImage(originalUrl, filename);
    } else if (el.type === 'text-image') {
      const originalUrl = el.content[1];
      const filename = `${el.id}-${originalUrl.split('/').pop()}`;
      console.log(`Migro immagine #${el.id} (${originalUrl})...`);
      const newUrl = await uploadImage(originalUrl, filename);
      row.content = [el.content[0], newUrl];
    }

    toInsert.push(row);
  }

  console.log(`Inserisco ${toInsert.length} elementi in panariel.elements...`);

  // Inserimento a blocchi da 50 per sicurezza
  const chunkSize = 50;
  for (let i = 0; i < toInsert.length; i += chunkSize) {
    const chunk = toInsert.slice(i, i + chunkSize);
    const { error } = await supabase.from('elements').insert(chunk);
    if (error) throw error;
    console.log(`  ...${Math.min(i + chunkSize, toInsert.length)}/${toInsert.length}`);
  }

  console.log('Fatto! Controlla la tabella e il bucket su Supabase.');
}

run().catch((err) => {
  console.error('Errore durante la migrazione:', err);
  process.exit(1);
});
