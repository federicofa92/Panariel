-- Panariel: ritocchi finali ai luoghi (valori inseriti dopo l'estrazione + un refuso rimasto)
-- Eseguire una volta sola. Prima il backup: sudo /usr/local/bin/backup-supabase.sh
BEGIN;

CREATE TEMP TABLE _luoghi2 (vecchio text, nuovo text) ON COMMIT DROP;
INSERT INTO _luoghi2 VALUES
    ('P.zza Napolepne - Lucca, IT', 'P.zza Napoleone - Lucca, IT'),
    ('Castelbuono (PA) - IT', 'Castelbuono (PA), IT'),
    ('Teatro San Demetrio - Salerno (IT)', 'Teatro San Demetrio - Salerno, IT'),
    ('Uci Cinema Catania', 'Uci Cinema - Catania, IT'),
    ('Procida', 'Procida, IT');

UPDATE panariel.log_entries l SET place = x.nuovo
FROM _luoghi2 x WHERE btrim(l.place) = x.vecchio;

SELECT place, count(*) FROM panariel.log_entries
WHERE place IN ('P.zza Napoleone - Lucca, IT','Castelbuono (PA), IT','Teatro San Demetrio - Salerno, IT','Uci Cinema - Catania, IT','Procida, IT')
GROUP BY place ORDER BY place;

COMMIT;
