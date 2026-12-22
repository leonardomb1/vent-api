-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazil's power plants (ANEEL's register): name, state, type, whether it
-- runs, is being built or has not started, fuel, capacity in MW, place and
-- owners, largest first. Types: UHE large hydro, PCH and CGH small hydro, EOL
-- wind, UFV solar, UTE thermal, UTN nuclear. Data from ANEEL (ODbL).

-- Words in the plant's name; empty for all.
PARAM q STRING DEFAULT '';
-- The state, as its two letters; empty for all.
PARAM uf STRING DEFAULT '';
-- UHE, PCH, CGH, EOL, UFV, UTE or UTN; empty for all.
PARAM type STRING DEFAULT '';
-- running, being built or not started; empty for all.
PARAM phase STRING DEFAULT 'running';
-- How many plants to answer.
PARAM n INT DEFAULT 20;

SELECT plant, uf, type, phase, fuel, CAST(round(licensed_kw / 1000, 3) AS DOUBLE) AS licensed_mw,
       started_on, municipalities, owners, latitude, longitude, aneel_code
FROM 's3://vent-data/serve/aneel_plants.parquet'
WHERE strip_accents(upper(plant)) LIKE '%' || strip_accents(upper($q)) || '%'
  AND ($uf = '' OR uf = upper($uf)) AND ($type = '' OR type = upper($type)) AND ($phase = '' OR phase = lower($phase))
ORDER BY licensed_kw DESC NULLS LAST, plant
LIMIT $n;
