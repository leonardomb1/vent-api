-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How full the hydro reservoirs are, by subsystem, on the latest day, against
-- the same day a year before. Data from ONS (stored energy, EAR).

WITH r AS (SELECT * FROM 's3://vent-data/serve/ons_reservoirs.parquet'),
latest AS (SELECT max(date) AS d FROM r)
SELECT r.date, r.subsystem, r.stored_pct, y.stored_pct AS stored_pct_year_ago,
       CAST(round(r.stored_pct - y.stored_pct, 2) AS DOUBLE) AS change_pts,
       r.stored_mwmonth, r.capacity_mwmonth
FROM r
JOIN latest ON r.date = latest.d
LEFT JOIN r y ON y.subsystem = r.subsystem AND y.date = latest.d - INTERVAL 1 YEAR
ORDER BY r.subsystem;
