-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What the world's commodities cost now: the latest monthly average of 70 goods,
-- oil, gas, metals, grains, coffee, meat, fertilizers, against a month, a year and
-- five years before. In dollars of the time, not corrected for inflation. Data from
-- the World Bank (Pink Sheet, CC BY 4.0).

-- Energy, Metals, Grains, Beverages, Fertilizers...: words in the group; empty for all.
PARAM group STRING DEFAULT '';
-- Words in the commodity's name; empty for all.
PARAM q STRING DEFAULT '';

WITH p AS (SELECT * FROM 's3://vent-data/serve/commodity_prices.parquet'),
last AS (SELECT commodity, max(month) AS month FROM p GROUP BY commodity)
SELECT p.commodity_group, p.commodity, l.month, max(CASE WHEN p.month = l.month THEN p.price END) AS price, p.unit,
       CAST(round(100 * (max(CASE WHEN p.month = l.month THEN p.price END) / max(CASE WHEN p.month = l.month - INTERVAL 1 MONTH THEN p.price END) - 1), 1) AS DOUBLE) AS change_1_month_pct,
       CAST(round(100 * (max(CASE WHEN p.month = l.month THEN p.price END) / max(CASE WHEN p.month = l.month - INTERVAL 1 YEAR THEN p.price END) - 1), 1) AS DOUBLE) AS change_1_year_pct,
       CAST(round(100 * (max(CASE WHEN p.month = l.month THEN p.price END) / max(CASE WHEN p.month = l.month - INTERVAL 5 YEAR THEN p.price END) - 1), 1) AS DOUBLE) AS change_5_years_pct
FROM p JOIN last l ON l.commodity = p.commodity
WHERE lower(p.commodity_group) LIKE '%' || lower($group) || '%' AND lower(p.commodity) LIKE '%' || lower($q) || '%'
GROUP BY p.commodity_group, p.commodity, l.month, p.unit
ORDER BY p.commodity_group, p.commodity;
