-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The zone a point of a city is in and what it allows: classes of use, how much may
-- be built, and, given an activity, whether it may open there. Lots fronting an axis
-- (ZEU) within 40 m are told too, as they may do more. Indaiatuba (3520509) alone for
-- now, by its law of 2022 and own map. A guide: a border runs along lots, so ask the
-- city for the certidão de uso do solo.

-- The city's IBGE code, 7 digits: 3520509 is Indaiatuba.
PARAM municipality_id INT;
-- The point's latitude and longitude, in degrees: -23.0903 and -47.2181 is the centre.
PARAM lat FLOAT;
PARAM lon FLOAT;
-- An activity's CNAE, 7 digits, to be told whether it may open there; '' for none.
PARAM activity STRING DEFAULT '';

WITH inside AS (
  SELECT area_id, max(zone) AS zone, 'zone' AS kind, NULL AS road, CAST(NULL AS DOUBLE) AS metres
  FROM 's3://vent-data/serve/city_zone_edges.parquet'
  WHERE municipality_id = $municipality_id AND (lat1 > $lat) <> (lat2 > $lat) AND $lon < (lon2 - lon1) * ($lat - lat1) / (lat2 - lat1) + lon1
  GROUP BY area_id HAVING count(*) % 2 = 1
), s AS (
  SELECT road_id, zone, road, (lon1 - $lon) * 111320 * cos(radians($lat)) AS x1, (lat1 - $lat) * 110750 AS y1, (lon2 - $lon) * 111320 * cos(radians($lat)) AS x2, (lat2 - $lat) * 110750 AS y2
  FROM 's3://vent-data/serve/city_zone_roads.parquet' WHERE municipality_id = $municipality_id
), p AS (
  SELECT road_id, zone, road, x1, y1, x2 - x1 AS dx, y2 - y1 AS dy, least(greatest(-(x1 * (x2 - x1) + y1 * (y2 - y1)) / nullif((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1), 0), 0), 1) AS t FROM s
), near AS (
  SELECT zone, max(road) AS road, min(sqrt((x1 + coalesce(t, 0) * dx) * (x1 + coalesce(t, 0) * dx) + (y1 + coalesce(t, 0) * dy) * (y1 + coalesce(t, 0) * dy))) AS metres FROM p GROUP BY zone, road_id
), hits AS (
  SELECT zone, kind, road, metres FROM inside
  UNION ALL SELECT zone, 'axis' AS kind, max(road) AS road, min(metres) AS metres FROM near WHERE metres <= 40 GROUP BY zone
), u AS (
  SELECT use_class FROM 's3://vent-data/serve/city_activity_use.parquet' WHERE municipality_id = $municipality_id AND activity_code = translate($activity, './- ', '')
)
SELECT h.zone, h.kind, h.road, CAST(round(h.metres, 0) AS INT) AS metres_from_axis, r.about, r.uses, u.use_class AS activity_class,
       CASE WHEN u.use_class IS NULL THEN NULL WHEN u.use_class = 'own rules' THEN 'see its law' WHEN ' ' || r.uses || ' ' LIKE '% ' || u.use_class || ' %' THEN 'yes' ELSE 'no' END AS activity_allowed,
       r.max_floor_area_ratio, r.max_covered_pct, r.min_permeable_pct, r.min_lot_m2, r.min_frontage_m, r.business_parking, r.note, r.law
FROM hits h JOIN 's3://vent-data/serve/city_zone_rules.parquet' r ON r.municipality_id = $municipality_id AND r.zone = h.zone LEFT JOIN u ON TRUE
ORDER BY h.kind DESC, h.zone;
