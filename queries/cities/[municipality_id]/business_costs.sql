-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a city asks of a business to open: the zones that allow its activity, the
-- service tax (ISS) it may pay, and the opening and yearly licence fees for its size.
-- Indaiatuba (3520509) alone for now, by its laws of 2022 to 2024 and fees of 2026.
-- A guide, not the city's answer: ask it for the certidão de uso do solo.

-- The city's IBGE code, 7 digits: 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- The activity's CNAE, 7 digits, dots and dashes aside: 5611201 is a restaurant.
PARAM activity STRING;
-- The area used, in m2.
PARAM area_m2 FLOAT DEFAULT 100;

WITH u AS (
  SELECT * FROM 's3://vent-data/serve/city_activity_use.parquet' WHERE municipality_id = $municipality_id AND activity_code = translate($activity, './- ', '')
), a AS (
  SELECT activity_code, max(activity) AS activity FROM 's3://vent-data/serve/cnpj_activity.parquet' WHERE activity_code = translate($activity, './- ', '') GROUP BY activity_code
), t AS (
  SELECT activity_code, min(rate_pct) AS low, max(rate_pct) AS high, string_agg(service_item || ' ' || service || ' (' || CAST(rate_pct AS VARCHAR) || '%)', '; ' ORDER BY service_item) AS services
  FROM 's3://vent-data/serve/city_service_tax.parquet' WHERE municipality_id = $municipality_id AND activity_code = translate($activity, './- ', '') GROUP BY activity_code
), z AS (
  SELECT u.activity_code, string_agg(r.zone, ', ' ORDER BY r.zone) AS zones FROM u JOIN 's3://vent-data/serve/city_zone_rules.parquet' r ON r.municipality_id = u.municipality_id
  WHERE ' ' || r.uses || ' ' LIKE '% ' || u.use_class || ' %' GROUP BY u.activity_code
), f AS (
  SELECT max(CASE WHEN fee = 'opening' THEN brl END) AS opening,
         min(CASE WHEN fee = 'licence' THEN CASE WHEN per_m2 THEN greatest(least(brl * $area_m2, max_brl), min_brl) ELSE brl END END) AS low,
         max(CASE WHEN fee = 'licence' THEN CASE WHEN per_m2 THEN greatest(least(brl * $area_m2, max_brl), min_brl) ELSE brl END END) AS high, max(year) AS year
  FROM 's3://vent-data/serve/city_fees.parquet'
  WHERE municipality_id = $municipality_id AND (fee = 'opening' OR (fee = 'licence' AND applies_to = CASE
    WHEN substr(translate($activity, './- ', ''), 1, 2) <= '09' THEN 'mining and farming'
    WHEN substr(translate($activity, './- ', ''), 1, 2) <= '33' THEN 'industry'
    WHEN substr(translate($activity, './- ', ''), 1, 4) IN ('6421', '6422', '6423', '6424') THEN 'banks and credit unions'
    WHEN substr(translate($activity, './- ', ''), 1, 3) IN ('643', '649') OR translate($activity, './- ', '') = '6619302' THEN 'other lenders and bank agents'
    ELSE 'commerce and services' END))
)
SELECT u.activity_code, a.activity, u.use_class,
       CASE WHEN u.use_class = 'prohibited' THEN 'none' WHEN u.use_class = 'own rules' THEN NULL ELSE z.zones END AS zones_allowed,
       CASE WHEN u.use_class = 'nR4' THEN 'Also on the 14 avenues of Art. 14 of LC 93/2022' ELSE u.note END AS use_note,
       t.low AS service_tax_pct_low, t.high AS service_tax_pct_high, t.services AS service_items,
       f.opening AS opening_fee_brl, CAST(round(f.low, 2) AS DOUBLE) AS yearly_licence_brl_low, CAST(round(f.high, 2) AS DOUBLE) AS yearly_licence_brl_high, f.year AS fees_of
FROM u LEFT JOIN a ON a.activity_code = u.activity_code LEFT JOIN t ON t.activity_code = u.activity_code LEFT JOIN z ON z.activity_code = u.activity_code CROSS JOIN f;
