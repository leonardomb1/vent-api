-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What homes and businesses pay for electricity and gas in each European country,
-- euros a kWh, in the latest half-year both report: an average home (2,500-5,000 kWh
-- of electricity, 20-200 GJ of gas a year) with every tax, and a mid-size business
-- (500-2,000 MWh, 10,000-100,000 GJ) without the VAT it gets back. Data from Eurostat.

-- Electricity or gas.
PARAM energy STRING DEFAULT 'electricity';

WITH d AS (
  SELECT 'home' AS who, geo, period, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_pc_204.parquet' WHERE lower($energy) = 'electricity' AND series = 'S.E7000.KWH2500-4999.KWH.I_TAX.EUR'
  UNION ALL SELECT 'business', geo, period, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_pc_205.parquet' WHERE lower($energy) = 'electricity' AND series = 'S.E7000.MWH500-1999.KWH.X_VAT.EUR'
  UNION ALL SELECT 'home', geo, period, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_pc_202.parquet' WHERE lower($energy) = 'gas' AND series = 'S.G3000.GJ20-199.KWH.I_TAX.EUR'
  UNION ALL SELECT 'business', geo, period, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_pc_203.parquet' WHERE lower($energy) = 'gas' AND series = 'S.G3000.GJ10000-99999.KWH.X_VAT.EUR'
),
h AS (
  SELECT geo, period, date, max(CASE WHEN who = 'home' THEN value END) AS home, max(CASE WHEN who = 'business' THEN value END) AS business FROM d GROUP BY geo, period, date
),
r AS (SELECT geo, period, home, business FROM h WHERE home IS NOT NULL AND business IS NOT NULL QUALIFY row_number() OVER (PARTITION BY geo ORDER BY date DESC) = 1)
SELECT p.name AS country, r.geo, r.period, r.home AS home_eur_kwh, r.business AS business_eur_kwh
FROM r JOIN 's3://vent-data/serve/eurostat_places.parquet' p ON p.geo = r.geo
WHERE p.level = 'country' OR r.geo = 'EU27_2020'
ORDER BY r.business DESC;
