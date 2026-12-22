-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What flats, or another kind of property, sell for in São Paulo city by year,
-- from 2006, for the whole city or around a postcode: sales, median declared
-- price, median price per built square metre and the middle half of it, and the
-- share bought with a loan (transfer tax, ITBI). Whole-property purchases only.
-- Not adjusted for inflation; the built area is the tax register's, which for a
-- flat includes its part of the common areas, so prices per square metre run
-- below advertised ones. A new flat sold before it has a tax record of its own is
-- recorded as a part of the whole lot, and is left out.

-- The postcode (CEP), or its first digits, no dash; '' for the whole city.
PARAM cep STRING DEFAULT '';
-- What was sold: flat, house, office, or any.
PARAM kind STRING DEFAULT 'flat';

SELECT CAST(strftime(sold_on, '%Y') AS INT) AS year,
       count(*) AS sales,
       CAST(median(declared_brl) AS BIGINT) AS median_brl,
       CAST(median(declared_brl / built_m2) AS INT) AS median_brl_per_m2,
       CAST(percentile_cont(0.25) WITHIN GROUP (ORDER BY CAST(declared_brl / built_m2 AS DOUBLE)) AS INT) AS low_quarter_brl_per_m2,
       CAST(percentile_cont(0.75) WITHIN GROUP (ORDER BY CAST(declared_brl / built_m2 AS DOUBLE)) AS INT) AS high_quarter_brl_per_m2,
       round(100.0 * sum(CASE WHEN financed_brl > 0 THEN 1 ELSE 0 END) / count(*), 1) AS financed_pct
FROM 's3://vent-data/serve/sp_itbi.parquet'
WHERE cep_id BETWEEN CAST(rpad($cep, 8, '0') AS INT) AND CAST(rpad($cep, 8, '9') AS INT)
  AND sold_on >= DATE '2006-01-01' AND nature = 'Compra e venda' AND share_pct = 100
  AND built_m2 > 0 AND declared_brl > 1000
  AND ($kind = 'any' OR ($kind = 'flat' AND use_code = 20) OR ($kind = 'house' AND use_code = 10) OR ($kind = 'office' AND use_code = 30))
GROUP BY 1
ORDER BY 1 DESC;
