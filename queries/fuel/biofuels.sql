-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Ethanol and biodiesel made in Brazil month by month, in thousand m³: ethanol
-- since 2012, biodiesel since 2024. Data from ANP.

-- How many months back.
PARAM months INT DEFAULT 24;

SELECT month,
       CAST(round(sum(CASE WHEN product = 'hydrous ethanol' THEN volume_m3 END) / 1000, 1) AS DOUBLE) AS hydrous_ethanol_thousand_m3,
       CAST(round(sum(CASE WHEN product = 'anhydrous ethanol' THEN volume_m3 END) / 1000, 1) AS DOUBLE) AS anhydrous_ethanol_thousand_m3,
       CAST(round(sum(CASE WHEN product = 'biodiesel' THEN volume_m3 END) / 1000, 1) AS DOUBLE) AS biodiesel_thousand_m3
FROM 's3://vent-data/serve/anp_biofuels.parquet'
WHERE month >= current_date - INTERVAL ($months) MONTH
GROUP BY month
ORDER BY month DESC;
