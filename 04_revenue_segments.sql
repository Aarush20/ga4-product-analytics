-- 5a. Revenue by first-touch channel

WITH users AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(traffic_source.medium) AS channel,   -- first-touch channel, same on every row
    ANY_VALUE(geo.country)           AS country,
    ANY_VALUE(device.category)       AS device,
    COUNTIF(event_name = 'purchase') AS orders,
    IFNULL(SUM(ecommerce.purchase_revenue_in_usd), 0) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT
  channel,
  COUNT(*)                                      AS users,
  COUNTIF(orders > 0)                           AS buyers,
  ROUND(SAFE_DIVIDE(COUNTIF(orders > 0), COUNT(*)), 4) AS buyer_rate,
  ROUND(SUM(revenue), 0)                        AS revenue_usd,
  ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2) AS revenue_per_user,
  ROUND(SAFE_DIVIDE(SUM(revenue), SUM(orders)), 2) AS avg_order_value
FROM users
GROUP BY channel
ORDER BY revenue_usd DESC;

-- device first-touch channel, same on every row
WITH users AS (
  SELECT
    user_pseudo_id,
       -- first-touch channel, same on every row
    ANY_VALUE(device.category)       AS device,
    ANY_VALUE(geo.country)           AS country,
    ANY_VALUE(traffic_source.medium) AS channel,
    
    COUNTIF(event_name = 'purchase') AS orders,
    IFNULL(SUM(ecommerce.purchase_revenue_in_usd), 0) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT
  device,
  COUNT(*)                                      AS users,
  COUNTIF(orders > 0)                           AS buyers,
  ROUND(SAFE_DIVIDE(COUNTIF(orders > 0), COUNT(*)), 4) AS buyer_rate,
  ROUND(SUM(revenue), 0)                        AS revenue_usd,
  ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2) AS revenue_per_user,
  ROUND(SAFE_DIVIDE(SUM(revenue), SUM(orders)), 2) AS avg_order_value
FROM users
GROUP BY device
ORDER BY revenue_usd DESC
limit 10;

-- country first-touch channel, same on every row
WITH users AS (
  SELECT
    user_pseudo_id,
       -- first-touch channel, same on every row
    ANY_VALUE(geo.country)           AS country,
    ANY_VALUE(traffic_source.medium) AS channel,
    ANY_VALUE(device.category)       AS device,
    COUNTIF(event_name = 'purchase') AS orders,
    IFNULL(SUM(ecommerce.purchase_revenue_in_usd), 0) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT
  country,
  COUNT(*)                                      AS users,
  COUNTIF(orders > 0)                           AS buyers,
  ROUND(SAFE_DIVIDE(COUNTIF(orders > 0), COUNT(*)), 4) AS buyer_rate,
  ROUND(SUM(revenue), 0)                        AS revenue_usd,
  ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2) AS revenue_per_user,
  ROUND(SAFE_DIVIDE(SUM(revenue), SUM(orders)), 2) AS avg_order_value
FROM users
GROUP BY country
ORDER BY revenue_usd DESC
limit 10;

