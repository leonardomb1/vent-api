-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What one more MWh costs Brazil's grid (CMO, the marginal cost of operation),
-- day by day and region: average, lowest and highest half hour, in R$/MWh. It is
-- ONS's cost, close to but not the market's settlement price (PLD), which has a
-- floor and a ceiling. Data from ONS (CC BY).

-- How many days back.
PARAM days INT DEFAULT 30;

SELECT CAST(time AS DATE) AS date, subsystem,
       CAST(round(avg(cost_brl_mwh), 2) AS DOUBLE) AS average_brl_mwh,
       min(cost_brl_mwh) AS lowest_brl_mwh, max(cost_brl_mwh) AS highest_brl_mwh
FROM 's3://vent-data/serve/ons_power_cost.parquet'
WHERE time >= current_date - INTERVAL ($days) DAY
GROUP BY CAST(time AS DATE), subsystem
ORDER BY date DESC, subsystem;
