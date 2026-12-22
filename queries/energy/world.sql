-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where a country's electricity comes from, month by month: energy by source, its
-- share and its emissions. Some 90 countries, and regions such as World. Data
-- from Ember (CC BY 4.0).

-- The country or region, in English.
PARAM country STRING DEFAULT 'Brazil';
-- How many months back.
PARAM months INT DEFAULT 12;

SELECT month, source, twh, share_pct, emissions_mtco2e
FROM 's3://vent-data/serve/ember_electricity.parquet'
WHERE lower(area) = lower($country) AND (NOT aggregate OR source IN ('Total generation', 'Demand'))
  AND month >= current_date - INTERVAL ($months) MONTH
ORDER BY month DESC, twh DESC;
