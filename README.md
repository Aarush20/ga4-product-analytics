# GA4 Product Analytics: Funnel, Retention, Channel Value and Holiday Effect

**Interactive dashboard:** [GA4 Product Analytics on Tableau Public](https://public.tableau.com/app/profile/ankush.khanra/viz/GA4ProductAnalytics/Dashboard1)

Product analysis of 3 months of Google Merchandise Store data (Google's public GA4 BigQuery export, 1 Nov 2020 – 31 Jan 2021), enriched with public-holiday data pulled from a REST API.

**Pipeline:** REST API → Python → Google BigQuery → SQL → Tableau Public

## Business questions

1. **Funnel:** where do shoppers drop out between viewing a product and paying, and does it differ by device?
2. **Retention:** of users who first visited in a given week, how many come back in later weeks?
3. **Value:** which channels, countries and devices bring the most valuable users, and why?
4. **Holidays:** did Black Friday, Cyber Monday and public holidays change conversion and revenue?

## Data at a glance

| Metric | Value |
|---|---|
| Events | 4,295,584 |
| Users | 270,154 |
| Buyers | 4,419 |
| Buyer conversion | 1.64% |
| Orders | 5,692 |
| Revenue | $362,165 |
| Average order value | $63.63 |
| Revenue per user | $1.34 |

## Key findings

### 1. The funnel leaks at the top, not at payment
| Step | Users | Step conversion |
|---|---|---|
| View item | 61,252 | |
| Add to cart | 12,539 | 20.5% |
| Begin checkout | 5,656 | 45.1% |
| Add payment info | 3,654 | 64.6% |
| Purchase | 2,915 | 79.8% |

- **79.5% of product viewers never add to cart**, the biggest leak. A further 55% of carts are abandoned before checkout.
- Once payment details are entered, about **80% complete the purchase**, so payment is not the problem.
- **Device barely matters:** desktop, mobile and tablet are within 2 points at every step.
- The strict funnel (every earlier step required) covers 2,915 of 4,419 buyers (66%); the rest have a missing intermediate event in the logs.

### 2. Almost every visitor is one-time, and holiday shoppers retain worst
- Average **week-1 retention is 4.3%** across 12 complete weekly cohorts; about 0.4–0.6% of November users are still active 8 weeks later.
- **December cohorts return half as often as November ones** (2.9% vs 5.9% week-1 retention): gift buyers come once.
- **Black Friday cohorts fade fastest:** the 22 Nov cohort keeps 0.8% by week 4, against 2.3% for the 1 Nov cohort.

### 3. Channel drives value far more than country or device
| Channel | Users | Buyer rate | Revenue per user |
|---|---|---|---|
| Referral | 42,605 | 2.24% | **$1.87** |
| Direct | 63,531 | 1.54% | $1.21 |
| Organic | 98,532 | 1.28% | $1.01 |
| Paid search (cpc) | 13,356 | 1.16% | $0.79 |

- **Referral users are worth 1.4× the store average** ($1.87 vs $1.34). Splitting revenue per user into *buyer rate × revenue per buyer* shows the gap is conversion (2.24% vs 1.64%), not basket size.
- **Organic** is the largest channel but below average per user. **Paid search** has the lowest value per user (no cost data, so no ROI claim).
- By **country**, the US is 44% of users and 44% of revenue; India (#2) performs at the store average; Canada is the best large market ($1.62 per user). Large countries and all devices stay within about ±20% of the average.

### 4. Promotions lift sales; holidays themselves do not
Each special day is compared with its own calendar week, to control for seasonality (US traffic):

| Day | Conversion vs its week | Revenue vs its week |
|---|---|---|
| Cyber Monday | 4.10% vs 2.17% | $5,998 vs $2,877 (2.1×) |
| Black Friday | 2.57% vs 1.95% | $3,710 vs $3,104 |
| Thanksgiving | 1.61% vs 1.95% | $2,255 vs $3,104 |
| Christmas Day | 0.72% vs 1.02% | $298 vs $799 |
| New Year's Day | 0.52% vs 0.78% | $381 vs $802 |

- **Cyber Monday roughly doubled conversion and revenue against its own week**; Thanksgiving dipped as shoppers waited for Black Friday.
- **Christmas, New Year and MLK Day fell 28–63% below their weeks' revenue.**
- The highest-revenue days overall were in mid-December, the pre-shipping-deadline rush, not on holidays.
- With 7 special days and small buyer counts, this is descriptive, not causal.

## Recommendations

1. **Fix product pages and the cart first.** Test product-page changes (reviews, clearer pricing and shipping) and cart reminders: this is where 80% and 55% of shoppers are lost.
2. **Don't prioritise a mobile redesign** for conversion: device performance is nearly identical.
3. **Grow referral partnerships**, the highest-value channel, and review paid-search spend once cost data is available.
4. **Concentrate promotions on the Cyber Monday window** and plan for low sales on the holidays themselves.
5. **Treat holiday buyers as a retention problem:** a post-purchase campaign for December cohorts could test whether they can be brought back.

## Method

| File | What it does |
|---|---|
| `load_holidays.py` | Calls the [Nager.Date](https://date.nager.at) API for US, CA, GB holidays (2020–21) with timeouts and retries; handles unsupported countries (India returns 204, so its key dates are added manually with Black Friday and Cyber Monday); validates and de-duplicates; creates the BigQuery dataset if missing and loads the table with `WRITE_TRUNCATE`, so it can be re-run safely. |
| `01_explore.sql` | Size, event types, daily users/sessions/orders/revenue, headline totals, top countries. Sessions = user + `ga_session_id` read with `UNNEST(event_params)`. |
| `02_funnel.sql` | User-level step flags (`MAX(IF(...))`), strict funnel with every earlier step required, by device with `ROLLUP`. Each user is assigned one device so totals reconcile. |
| `03_retention.sql` | Weekly cohorts by first active week, `DATE_DIFF(..., WEEK)` for week number, pivoted to a cohort triangle. |
| `04_revenue_segments.sql` | Users, buyers, buyer rate, revenue per user and AOV by first-touch channel, country and device. |
| `05_holiday_effect.sql` | Joins daily US metrics to the API holiday table; compares each special day with its own week using `AVG() OVER (PARTITION BY week)`. |

## Data notes and caveats

- **Obfuscated data:** Google anonymises some values as `<Other>` or `(data deleted)`. `(data deleted)` holds 2.8% of users but 15.8% of revenue, so it is excluded from channel comparisons and flagged.
- **Users are browsers:** `user_pseudo_id` is a cookie, so one person on two devices counts twice and retention is understated.
- **Right-censoring:** later cohorts have fewer observed weeks. The week starting 31 Jan 2021 has only one day of data, so cohorts and cells that fall on it are excluded.
- **Channel** is the user's first-touch source (`traffic_source.medium`), not the channel of purchase.
- **Holiday comparison** covers 7 days with 5–71 buyers each: descriptive only.

## How to run

```bash
pip install -r requirements.txt   # requests, pandas, google-cloud-bigquery, pandas-gbq, db-dtypes
gcloud auth application-default login
python load_holidays.py           # set PROJECT_ID first
```
Then run the SQL files in the BigQuery console (the public dataset is `bigquery-public-data.ga4_obfuscated_sample_ecommerce`). The free BigQuery sandbox is enough.

**Tools:** Python (requests, pandas, google-cloud-bigquery), Google BigQuery (SQL: CTEs, UNNEST, window functions, ROLLUP), Tableau Public.
