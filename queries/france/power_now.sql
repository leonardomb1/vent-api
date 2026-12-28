-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- France's power at the latest moments known: what it uses, what makes it, what
-- crosses the borders (imports positive) and its CO2 a kWh. Megawatts, France's
-- time. Refreshed every three hours. Data from RTE (éCO2mix, Licence Ouverte).

-- How many moments to answer, a quarter of an hour apart, newest first.
PARAM n INT DEFAULT 24;

SELECT date, time, used_mw, nuclear_mw, wind_mw, solar_mw, hydro_mw, gas_mw, coal_mw, oil_mw, bioenergy_mw, net_imports_mw, co2_g_kwh
FROM 's3://vent-data/serve/france_power.parquet'
WHERE date >= current_date - INTERVAL 7 DAY
ORDER BY date DESC, time DESC
LIMIT $n;
