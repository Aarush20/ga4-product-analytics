--5c. Holiday effect
WITH daily AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS day,
    COUNT(DISTINCT user_pseudo_id) AS users,
    COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS buyers,
    SUM(ecommerce.purchase_revenue_in_usd) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE geo.country = 'United States'
  GROUP BY day
)
SELECT
  d.day,
  d.users,
  d.buyers,
  ROUND(SAFE_DIVIDE(d.buyers, d.users), 4) AS conversion,
  ROUND(d.revenue, 0) AS revenue_usd,
  h.holiday_name,
  h.holiday_name IS NOT NULL AS is_special_day
FROM daily d
LEFT JOIN `ga4-product-analytics-516707.analytics.holidays` h
  ON h.holiday_date = d.day AND h.country_code = 'US'
ORDER BY d.day;

--It lists the 7 special days and compares each one with the average of its own week, so seasonality is accounted for. The query uses a window function to calculate the average conversion and revenue for each week, and then compares each special day with its weekly average.
WITH daily AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS day,
    COUNT(DISTINCT user_pseudo_id) AS users,
    COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS buyers,
    SUM(ecommerce.purchase_revenue_in_usd) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE geo.country = 'United States'
  GROUP BY day
),
us_days AS (
  SELECT
    d.day,
    d.users,
    d.buyers,
    SAFE_DIVIDE(d.buyers, d.users) AS conversion,
    IFNULL(d.revenue, 0) AS revenue_usd,
    h.holiday_name,
    -- average of the same calendar week, for comparison
    AVG(SAFE_DIVIDE(d.buyers, d.users)) OVER (PARTITION BY DATE_TRUNC(d.day, WEEK)) AS week_avg_conversion,
    AVG(IFNULL(d.revenue, 0))            OVER (PARTITION BY DATE_TRUNC(d.day, WEEK)) AS week_avg_revenue
  FROM daily d
  LEFT JOIN `ga4-product-analytics-516707.analytics.holidays` h
    ON h.holiday_date = d.day AND h.country_code = 'US'
)
SELECT
  day,
  holiday_name,
  users,
  buyers,
  ROUND(conversion, 4)                         AS conversion,
  ROUND(week_avg_conversion, 4)                AS week_avg_conversion,
  ROUND(conversion - week_avg_conversion, 4)   AS vs_week,
  ROUND(revenue_usd, 0)                        AS revenue_usd,
  ROUND(week_avg_revenue, 0)                   AS week_avg_revenue
FROM us_days
WHERE holiday_name IS NOT NULL
ORDER BY day;