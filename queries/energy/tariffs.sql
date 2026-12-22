-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What each distributor charges homes for electricity today, dearest first, in
-- R$ per kWh before taxes and the month's flag: the grid's part (TUSD) and the
-- energy's (TE). Plain residential tariff (B1, conventional). Data from ANEEL
-- (ODbL).

-- Letters in the distributor's name, as CPFL or ENEL; empty for all.
PARAM distributor STRING DEFAULT '';

SELECT distributor, CAST(round((tusd_brl + te_brl) / 1000, 5) AS DOUBLE) AS brl_per_kwh,
       CAST(round(tusd_brl / 1000, 5) AS DOUBLE) AS grid_brl_per_kwh, CAST(round(te_brl / 1000, 5) AS DOUBLE) AS energy_brl_per_kwh,
       valid_from, valid_to
FROM 's3://vent-data/serve/aneel_tariffs.parquet'
WHERE basis = 'charged' AND subgroup = 'B1' AND plan = 'Convencional' AND customer_class = 'Residencial' AND customer_subclass = 'Residencial'
  AND detail IS NULL AND unit = 'MWh' AND valid_from <= current_date AND valid_to >= current_date
  AND upper(distributor) LIKE '%' || upper($distributor) || '%'
ORDER BY brl_per_kwh DESC;
