WITH activity AS (               -- one row per user per active week
  SELECT DISTINCT
    user_pseudo_id,
    DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK) AS active_week
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
),
cohorts AS (                     -- each user's first week
  SELECT user_pseudo_id, MIN(active_week) AS cohort_week
  FROM activity
  GROUP BY user_pseudo_id
),
cohort_size AS (
  SELECT cohort_week, COUNT(*) AS users
  FROM cohorts
  GROUP BY cohort_week
)
-- keep the activity, cohorts, cohort_size CTEs exactly as they are, then:
, retention AS (
  SELECT
    c.cohort_week,
    s.users AS cohort_users,
    DATE_DIFF(a.active_week, c.cohort_week, WEEK) AS week_number,
    COUNT(DISTINCT a.user_pseudo_id) / s.users AS retention
  FROM cohorts c
  JOIN activity a    USING (user_pseudo_id)
  JOIN cohort_size s USING (cohort_week)
  GROUP BY c.cohort_week, s.users, week_number
)
SELECT
  cohort_week,
  cohort_users,
  ROUND(MAX(IF(week_number = 1, retention, NULL)), 4) AS w1,
  ROUND(MAX(IF(week_number = 2, retention, NULL)), 4) AS w2,
  ROUND(MAX(IF(week_number = 4, retention, NULL)), 4) AS w4,
  ROUND(MAX(IF(week_number = 8, retention, NULL)), 4) AS w8
FROM retention
GROUP BY cohort_week, cohort_users
ORDER BY cohort_week;