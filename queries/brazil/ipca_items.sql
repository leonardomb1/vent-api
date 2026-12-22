-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What got dearer or cheaper in Brazil in a month: inflation (IPCA) of each item, from
-- the nine groups down to single products, with the change in the month, the year and
-- 12 months, its weight, and how much of the month's inflation it made. IBGE.

-- Words in the item's name, in Portuguese, as CAFE or GASOLINA, accents and case
-- aside; empty for all of the level.
PARAM q STRING DEFAULT '';
-- 1 for the nine groups, 2 subgroups, 3 items, 4 single products, 0 for any level.
PARAM level INT DEFAULT 1;
-- Brasil, or a surveyed area, as São Paulo, Recife or Goiânia.
PARAM area STRING DEFAULT 'Brasil';
-- How many of the latest months.
PARAM months INT DEFAULT 1;
-- month, 12m, or effect: what to sort by, highest first.
PARAM sort STRING DEFAULT 'effect';
-- How many lines to answer.
PARAM n INT DEFAULT 50;

LET latest = (SELECT max(month) FROM 's3://vent-data/serve/ipca_items.parquet');

SELECT month, area, item_code, item, level, change_pct, change_year_pct, change_12m_pct, weight_pct, round(change_pct * weight_pct / 100, 3) AS effect_points
FROM 's3://vent-data/serve/ipca_items.parquet'
WHERE month > $latest - INTERVAL ($months) MONTH AND upper(strip_accents(area)) = upper(strip_accents($area))
  AND ($level = 0 OR level = $level OR $q <> '') AND ($q = '' OR upper(strip_accents(item)) LIKE '%' || upper(strip_accents($q)) || '%')
ORDER BY month DESC, CASE lower($sort) WHEN 'month' THEN change_pct WHEN '12m' THEN change_12m_pct ELSE change_pct * weight_pct END DESC
LIMIT $n;
