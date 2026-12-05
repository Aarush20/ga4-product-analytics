WITH user_steps AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(device.category) AS device,
    MAX(IF(event_name = 'view_item',        1, 0)) AS viewed,
    MAX(IF(event_name = 'add_to_cart',      1, 0)) AS carted,
    MAX(IF(event_name = 'begin_checkout',   1, 0)) AS checkout,
    MAX(IF(event_name = 'add_payment_info', 1, 0)) AS payment,
    MAX(IF(event_name = 'purchase',         1, 0)) AS purchased
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT
  device,
  COUNTIF(viewed = 1)                                            AS s1_view_item,
  COUNTIF(viewed = 1 AND carted = 1)                             AS s2_add_to_cart,
  COUNTIF(viewed = 1 AND carted = 1 AND checkout = 1)            AS s3_checkout,
  COUNTIF(viewed = 1 AND carted = 1 AND checkout = 1 AND payment = 1) AS s4_payment,
  COUNTIF(viewed = 1 AND carted = 1 AND checkout = 1 AND payment = 1 AND purchased = 1) AS s5_purchase
FROM user_steps
GROUP BY ROLLUP(device)      -- ROLLUP adds an "all devices" row (device = NULL)
ORDER BY s1_view_item DESC;