import time
import requests
import pandas as pd
from google.cloud import bigquery

PROJECT_ID = "ga4-product-analytics-516707"   # your project ID
TABLE_ID = f"{PROJECT_ID}.analytics.holidays"
COUNTRIES = ["US", "IN", "CA", "GB"]          # top 4 countries by users (Step 1e)
YEARS = [2020, 2021]
BASE = "https://date.nager.at/api/v3/PublicHolidays"


def fetch(year, country, retries=3):
    """Call the API; return [] if the country isn't covered (API sends 204, empty body)."""
    for attempt in range(1, retries + 1):
        try:
            r = requests.get(f"{BASE}/{year}/{country}", timeout=10)
            r.raise_for_status()
            if r.status_code == 204 or not r.text.strip():
                print(f"{country} {year}: not covered by the API, skipping")
                return []
            return r.json()
        except requests.RequestException as e:
            print(f"{country} {year}: attempt {attempt} failed ({e})")
            time.sleep(2 * attempt)
    raise RuntimeError(f"Could not fetch {country} {year}")


rows = []
for country in COUNTRIES:
    for year in YEARS:
        for h in fetch(year, country):
            rows.append({
                "holiday_date": h["date"],
                "country_code": h["countryCode"],
                "holiday_name": h["name"],
                "source": "nager_api",
            })
        time.sleep(0.5)   # be polite to a free API

# Shopping days and India's dates are not in the API, so add them by hand
rows += [
    {"holiday_date": "2020-11-27", "country_code": "US", "holiday_name": "Black Friday", "source": "manual"},
    {"holiday_date": "2020-11-30", "country_code": "US", "holiday_name": "Cyber Monday", "source": "manual"},
    {"holiday_date": "2020-11-14", "country_code": "IN", "holiday_name": "Diwali", "source": "manual"},
    {"holiday_date": "2020-12-25", "country_code": "IN", "holiday_name": "Christmas Day", "source": "manual"},
    {"holiday_date": "2021-01-26", "country_code": "IN", "holiday_name": "Republic Day", "source": "manual"},
]

df = pd.DataFrame(rows)
df["holiday_date"] = pd.to_datetime(df["holiday_date"]).dt.date
df = df[(df["holiday_date"] >= pd.Timestamp("2020-11-01").date()) &
        (df["holiday_date"] <= pd.Timestamp("2021-01-31").date())]
df = df.drop_duplicates(subset=["holiday_date", "country_code", "holiday_name"])
print(df.sort_values("holiday_date").to_string(index=False))

client = bigquery.Client(project=PROJECT_ID)

dataset = bigquery.Dataset(f"{PROJECT_ID}.analytics")
dataset.location = "US"                          # same region as the public GA4 data
client.create_dataset(dataset, exists_ok=True)   # does nothing if it already exists
job = client.load_table_from_dataframe(
    df, TABLE_ID,
    job_config=bigquery.LoadJobConfig(write_disposition="WRITE_TRUNCATE"),
)
job.result()
print(f"Loaded {len(df)} rows into {TABLE_ID}")