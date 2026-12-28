-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Europe's countries side by side, one row each: the latest inflation, unemployment,
-- growth, GDP per head at equal prices, public debt and deficit, minimum wage, house
-- prices, electricity for homes, and the share of renewable energy. Data from
-- Eurostat; only EU, EFTA and candidate countries.

-- Countries by two letters, comma-separated (Greece is EL); empty for all.
PARAM countries STRING DEFAULT 'DE,FR,ES,NO,EU27_2020';

WITH d AS (
  SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/prc_hicp_minr.parquet' WHERE series = 'M.RCH_A.TOTAL' AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/une_rt_m.parquet' WHERE series IN ('M.SA.TOTAL.PC_ACT.T', 'M.SA.Y_LT25.PC_ACT.T') AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/namq_10_gdp.parquet' WHERE series = 'Q.CLV_PCH_SM.SCA.B1GQ' AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/nama_10_pc.parquet' WHERE series IN ('A.CP_PPS_EU27_2020_HAB.B1GQ', 'A.CP_EUR_HAB.B1GQ') AND date >= DATE '2022-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/gov_10dd_edpt1.parquet' WHERE series IN ('A.PC_GDP.S13.GD', 'A.PC_GDP.S13.B9') AND date >= DATE '2022-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/earn_mw_cur.parquet' WHERE series = 'S.EUR' AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/prc_hpi_q.parquet' WHERE series = 'Q.TOTAL.RCH_A' AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_pc_204.parquet' WHERE series = 'S.E7000.KWH2500-4999.KWH.I_TAX.EUR' AND date >= DATE '2024-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/nrg_ind_ren.parquet' WHERE series = 'A.REN.PC' AND date >= DATE '2022-01-01'
  UNION ALL SELECT dataset, series, geo, date, value FROM 's3://vent-data/serve/eurostat_data/demo_r_pjanaggr3.parquet' WHERE series = 'A.NR.T.TOTAL' AND length(geo) IN (2, 9) AND date >= DATE '2022-01-01'
),
v AS (
  SELECT dataset || '/' || series AS k, geo, value FROM d WHERE $countries = '' OR strpos(',' || replace(upper($countries), ' ', '') || ',', ',' || geo || ',') > 0
  QUALIFY row_number() OVER (PARTITION BY dataset, series, geo ORDER BY date DESC) = 1
)
SELECT p.name AS country, v.geo,
       max(CASE WHEN k = 'demo_r_pjanaggr3/A.NR.T.TOTAL' THEN v.value END) AS people,
       max(CASE WHEN k = 'nama_10_pc/A.CP_EUR_HAB.B1GQ' THEN v.value END) AS gdp_per_head_eur,
       max(CASE WHEN k = 'nama_10_pc/A.CP_PPS_EU27_2020_HAB.B1GQ' THEN v.value END) AS gdp_per_head_equal_prices,
       max(CASE WHEN k = 'namq_10_gdp/Q.CLV_PCH_SM.SCA.B1GQ' THEN v.value END) AS gdp_growth_pct,
       max(CASE WHEN k = 'prc_hicp_minr/M.RCH_A.TOTAL' THEN v.value END) AS inflation_pct,
       max(CASE WHEN k = 'une_rt_m/M.SA.TOTAL.PC_ACT.T' THEN v.value END) AS unemployment_pct,
       max(CASE WHEN k = 'une_rt_m/M.SA.Y_LT25.PC_ACT.T' THEN v.value END) AS youth_unemployment_pct,
       max(CASE WHEN k = 'gov_10dd_edpt1/A.PC_GDP.S13.GD' THEN v.value END) AS public_debt_pct_gdp,
       max(CASE WHEN k = 'gov_10dd_edpt1/A.PC_GDP.S13.B9' THEN v.value END) AS public_balance_pct_gdp,
       max(CASE WHEN k = 'earn_mw_cur/S.EUR' THEN v.value END) AS minimum_wage_eur_month,
       max(CASE WHEN k = 'prc_hpi_q/Q.TOTAL.RCH_A' THEN v.value END) AS house_prices_year_pct,
       max(CASE WHEN k = 'nrg_pc_204/S.E7000.KWH2500-4999.KWH.I_TAX.EUR' THEN v.value END) AS home_electricity_eur_kwh,
       max(CASE WHEN k = 'nrg_ind_ren/A.REN.PC' THEN v.value END) AS renewable_energy_pct
FROM v JOIN 's3://vent-data/serve/eurostat_places.parquet' p ON p.geo = v.geo
WHERE p.level IN ('country', 'group')
GROUP BY p.name, v.geo
ORDER BY people DESC NULLS LAST;
