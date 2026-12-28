-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One Eurostat series over time in one place, beside another place. Find the dataset
-- and the series with europe/find_series. Places are two letters for a country (DE,
-- FR, ES, NO; Greece is EL), longer for a region (DE21 is Upper Bavaria), EU27_2020
-- for the EU. A flag marks what Eurostat says of a figure: p provisional, e
-- estimated, b a break in the series. Data from Eurostat.

-- The dataset's code.
PARAM dataset STRING DEFAULT 'une_rt_m';
-- The series' code.
PARAM series STRING DEFAULT 'M.SA.TOTAL.PC_ACT.T';
-- The place.
PARAM geo STRING DEFAULT 'DE';
-- The other place.
PARAM versus STRING DEFAULT 'EU27_2020';
-- How many periods to answer, newest first.
PARAM n INT DEFAULT 36;

SELECT period, date, max(CASE WHEN geo = upper($geo) THEN value END) AS value, max(CASE WHEN geo = upper($versus) THEN value END) AS versus_value,
       max(CASE WHEN geo = upper($geo) THEN flag END) AS flag
FROM 's3://vent-data/serve/eurostat_data/'
WHERE dataset = lower($dataset) AND series = $series AND geo IN (upper($geo), upper($versus))
GROUP BY period, date
ORDER BY date DESC
LIMIT $n;
