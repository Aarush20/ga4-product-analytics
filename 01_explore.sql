-- 1a. Size of the data and date range
SELECT
  COUNT(*)                        AS events,
  COUNT(DISTINCT user_pseudo_id)  AS users,
  MIN(event_date)                 AS first_day,
  MAX(event_date)                 AS last_day
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`;

-- 1b. Which events exist, and how often
SELECT event_name,
       COUNT(*) AS events,
       COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY event_name
ORDER BY events DESC;

-- 1c. Daily Trend of Events
SELECT
  PARSE_DATE('%Y%m%d', event_date) AS day,
  COUNT(DISTINCT user_pseudo_id) AS users,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',  CAST(
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sessions,
  COUNTIF(event_name = 'purchase') AS orders,
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 2) AS revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY day
ORDER BY day;

--1d. Totals
SELECT
  COUNT(DISTINCT user_pseudo_id) AS users,
  COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS buyers,
  COUNTIF(event_name = 'purchase') AS orders,
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 0) AS revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`;

--1e. Obfuscated values
SELECT geo.country, COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY geo.country
ORDER BY users DESC
LIMIT 10;