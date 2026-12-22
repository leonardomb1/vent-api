-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US banks by name, city or state, largest first: assets, deposits, income and
-- return, from their latest report; closed ones too if asked. Data from the FDIC.

-- Words in the bank's or its holding company's name; empty for all.
PARAM q STRING DEFAULT '';
-- The state, as its two letters; empty for all.
PARAM state STRING DEFAULT '';
-- true for open banks only.
PARAM open BOOL DEFAULT true;
-- How many banks to answer.
PARAM n INT DEFAULT 20;

SELECT bank, city, state, CAST(round(assets_usd / 1e9, 2) AS DOUBLE) AS assets_usd_billion, CAST(round(deposits_usd / 1e9, 2) AS DOUBLE) AS deposits_usd_billion,
       CAST(round(net_income_usd / 1e6, 1) AS DOUBLE) AS net_income_usd_million, return_on_assets_pct, us_offices, holding_company, report_date, ended_on, cert
FROM 's3://vent-data/serve/us_banks.parquet'
WHERE (lower(bank) LIKE '%' || lower($q) || '%' OR lower(COALESCE(holding_company, '')) LIKE '%' || lower($q) || '%')
  AND ($state = '' OR state = upper($state)) AND (NOT $open OR open)
ORDER BY assets_usd DESC NULLS LAST
LIMIT $n;
