-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One of Brazil's main indicators from IBGE over time, some by state: inflation,
-- unemployment, informal work, pay, shops, services, industry and GDP. With no
-- indicator, the list of them, each with its latest value.

-- The indicator, as unemployment, ipca_12_months, gdp_growth_4_quarters, real_income
-- or unemployment_state; empty for the list.
PARAM indicator STRING DEFAULT '';
-- BR, or a state's two letters for the indicators that end in _state.
PARAM area STRING DEFAULT 'BR';
-- How many of the latest periods to answer.
PARAM n INT DEFAULT 60;

WITH a AS (
  SELECT indicator, title, area, date, value, unit, frequency, row_number() OVER (PARTITION BY indicator, area ORDER BY date DESC) AS back
  FROM 's3://vent-data/serve/ibge_indicators.parquet'
  WHERE ($indicator = '' AND area = CASE WHEN right(indicator, 6) = '_state' THEN 'SP' ELSE 'BR' END) OR (indicator = lower($indicator) AND area = upper($area))
)
SELECT indicator, title, area, date, value, unit, frequency
FROM a
WHERE back <= CASE WHEN $indicator = '' THEN 1 ELSE $n END
ORDER BY indicator, date DESC;
