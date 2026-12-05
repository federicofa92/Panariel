-- Panariel: sistemazione una tantum di luoghi e festival dei concerti
-- Formato luogo: Locale - Città, CC   (provincia facoltativa: Locale - Città (PR), CC)
-- Eseguire UNA volta sola. Fare prima il backup: sudo /usr/local/bin/backup-supabase.sh
BEGIN;

-- 1) Luoghi: 39 valori vecchi -> nuovo formato (correzioni di refusi incluse)
CREATE TEMP TABLE _luoghi (vecchio text, nuovo text) ON COMMIT DROP;
INSERT INTO _luoghi VALUES
    ('Ham 47 Gent (BE)', 'Ham 47 - Gent, BE'),
    ('Via Trieste 56 Castel San Giorgio (IT)', 'Via Trieste 56 - Castel San Giorgio, IT'),
    ('Sphinx Gent (BE)', 'Sphinx - Gent, BE'),
    ('Stationsweg 32 Dordrecht (NL)', 'Stationsweg 32 - Dordrecht, NL'),
    ('Studio Skoop Gent (BE)', 'Studio Skoop - Gent, BE'),
    ('Paestum (IT)', 'Paestum, IT'),
    ('Kinepolis Gent (BE)', 'Kinepolis - Gent, BE'),
    ('Lantarenvenster Rotterdam (NL)', 'Lantarenvenster - Rotterdam, NL'),
    ('Paard, Den Haag, NL', 'Paard - Den Haag, NL'),
    ('Kino Rotterdam (NL)', 'Kino - Rotterdam, NL'),
    ('Fosso Imperatore - Nocera Inferiora (SA), IT', 'Fosso Imperatore - Nocera Inferiore (SA), IT'),
    ('Eindhoven', 'Eindhoven, NL'),
    ('Piazza della Resistenza Bologna (IT)', 'Piazza della Resistenza - Bologna, IT'),
    ('Cinema Jolly Bologna (IT)', 'Cinema Jolly - Bologna, IT'),
    ('Arena Argentina Catania (IT)', 'Arena Argentina - Catania, IT'),
    ('Odeon Bologna (IT)', 'Odeon - Bologna, IT'),
    ('Via Trieste, Castel San Giorgio (IT)', 'Via Trieste 56 - Castel San Giorgio, IT'),
    ('Cafe Whilelmina - Eindhoven, NL', 'Cafe Wilhelmina - Eindhoven, NL'),
    ('Pop Up Arlecchino Bologna (IT)', 'Pop Up Arlecchino - Bologna, IT'),
    ('Cinema King Catania (IT)', 'Cinema King - Catania, IT'),
    ('Via Lago di Nicito 32 Catania (IT)', 'Via Lago di Nicito 32 - Catania, IT'),
    ('Sala Cervi Bologna (IT)', 'Sala Cervi - Bologna, IT'),
    ('Cinema Europa Bologna (IT)', 'Cinema Europa - Bologna, IT'),
    ('Modernissimo Bologna (IT)', 'Modernissimo - Bologna, IT'),
    ('Cinema Teatro Galliera Bologna (IT)', 'Cinema Teatro Galliera - Bologna, IT'),
    ('Verdi Cinemas Barcelona (ES)', 'Verdi Cinemas - Barcelona, ES'),
    ('AC Hotel Tarragona (ES)', 'AC Hotel - Tarragona, ES'),
    ('Arena Adua Catania (IT)', 'Arena Adua - Catania, IT'),
    ('Ariston Catania', 'Ariston - Catania, IT'),
    ('Kask Gent (BE)', 'Kask - Gent, BE'),
    ('The Space Salerno (IT)', 'The Space - Salerno, IT'),
    ('De Centrale Gent (BE)', 'De Centrale - Gent, BE'),
    ('Cinerama Rotterdam (NL)', 'Cinerama - Rotterdam, NL'),
    ('Natlab Eindhoven (NL)', 'Natlab - Eindhoven, NL'),
    (' P.zza Napolepne - Lucca, IT', 'P.zza Napoleone - Lucca, IT'),
    ('Arena Sant''Antonio - Eboil (SA), IT', 'Arena Sant''Antonio - Eboli (SA), IT'),
    ('Annabel, Rotterdam, NL', 'Annabel - Rotterdam, NL'),
    ('Huxleys Neue Welt, Berlin, DE', 'Huxleys Neue Welt - Berlin, DE'),
    ('Ancienne Belgique, Brussels, BE', 'Ancienne Belgique - Brussels, BE');

UPDATE panariel.log_entries l SET place = x.nuovo
FROM _luoghi x WHERE l.place = x.vecchio;

-- 2) Festival dei concerti: tolgo l'anno dal nome quando coincide con l'anno della data
--    e registro l'edizione in extra.festival_edition (es. 2018)
WITH c AS (
  SELECT id, extract(year FROM entry_date)::int AS anno, extra->>'festival' AS f
  FROM panariel.log_entries
  WHERE kind = 'concert' AND entry_date IS NOT NULL AND coalesce(extra->>'festival','') <> ''
), n AS (
  SELECT id, anno, f,
         btrim(regexp_replace(f, '(^|\s)' || anno || '(\s|$)', ' ', 'g')) AS nuovo
  FROM c
)
UPDATE panariel.log_entries l
SET extra = jsonb_set(jsonb_set(l.extra, '{festival}', to_jsonb(n.nuovo)), '{festival_edition}', to_jsonb(n.anno))
FROM n
WHERE l.id = n.id AND n.nuovo <> '' AND n.nuovo <> n.f;

-- 3) Festival senza anno nel nome (es. "Toutpartout 30 anniversary"): l'edizione è l'anno della data
UPDATE panariel.log_entries
SET extra = jsonb_set(extra, '{festival_edition}', to_jsonb(extract(year FROM entry_date)::int))
WHERE kind = 'concert' AND entry_date IS NOT NULL AND coalesce(extra->>'festival','') <> ''
  AND NOT (extra ? 'festival_edition')
  AND extra->>'festival' !~ '(^|\s)(19|20)[0-9]{2}(\s|$)';

-- Riepilogo (a video)
SELECT kind, count(*) FILTER (WHERE extra ? 'festival_edition') AS festival_con_edizione FROM panariel.log_entries WHERE kind='concert' GROUP BY kind;
SELECT DISTINCT extra->>'festival' AS festival, extra->>'festival_edition' AS edizione FROM panariel.log_entries WHERE kind='concert' AND coalesce(extra->>'festival','')<>'' ORDER BY 1,2;

COMMIT;
