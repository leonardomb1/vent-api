-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What Brazilian soy costs at the farm, on the road, rail or river, at sea, and landed in
-- Shanghai or Hamburg, by route and quarter since 2006, in dollars a tonne. USDA.

-- Shanghai or Hamburg.
PARAM destination STRING DEFAULT 'Shanghai';
-- Words in the route, as Santos, Paranagua, MT or Barcarena; empty for all.
PARAM route STRING DEFAULT '';
-- How many of the latest quarters.
PARAM quarters INT DEFAULT 1;

SELECT year, quarter, route, farm_price_usd_t, truck_usd_t, rail_usd_t, barge_usd_t, ocean_usd_t, transport_usd_t, landed_usd_t, round(100 * transport_usd_t / landed_usd_t, 1) AS transport_pct
FROM 's3://vent-data/serve/brazil_soy_costs.parquet'
WHERE destination LIKE $destination || '%' AND ($route = '' OR lower(route) LIKE '%' || lower($route) || '%')
QUALIFY dense_rank() OVER (ORDER BY year DESC, quarter DESC) <= $quarters
ORDER BY year DESC, quarter DESC, landed_usd_t;
