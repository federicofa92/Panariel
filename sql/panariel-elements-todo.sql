-- Panariel: segno "da completare dopo" anche sugli elementi del generatore
ALTER TABLE panariel.elements ADD COLUMN IF NOT EXISTS todo boolean NOT NULL DEFAULT false;
SELECT count(*) AS elementi, count(*) FILTER (WHERE todo) AS da_completare FROM panariel.elements;
