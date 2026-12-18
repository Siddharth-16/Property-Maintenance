"""
Part IV - fetch the 7-day forecast for Central Park from the National Weather
Service (UC3, first task) and store the overnight lows in WeatherForecast.

The raw JSON is kept in the lake (raw/nws/forecast/ingest_date=<day>/), and
the nightly lows go to RDS, where the cold-snap rule (view v_cold_snap) reads
them. Runs as etl_loader.

Usage:
    python fetch_forecast.py --lake ~/pm_lake/datalake
"""
import argparse
import json
import urllib.request
from datetime import date, datetime, timedelta
from pathlib import Path

from db import connect

POINT = "https://api.weather.gov/points/40.7826,-73.9656"   # Central Park
SOURCE_NAME = "NWS 7-day forecast - Central Park"
HEADERS = {"User-Agent": "pm-ods-pipeline (NYU DMS course project)",
           "Accept": "application/geo+json"}


def get_json(url):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def nightly_lows(periods):
    """One row per night: {date: (low, high)}. A night period that starts
    before noon (e.g. 'Overnight' at 2 am) is the rest of the previous
    night, so it belongs to the previous date."""
    lows, highs = {}, {}
    for p in periods:
        start = datetime.fromisoformat(p["startTime"])
        temp = float(p["temperature"])
        if p.get("temperatureUnit") == "C":
            temp = temp * 9 / 5 + 32
        if p["isDaytime"]:
            highs[start.date()] = temp
        else:
            day = start.date() - timedelta(days=1) if start.hour < 12 else start.date()
            lows[day] = temp
    return {d: (lo, highs.get(d)) for d, lo in lows.items()}


def fetch_and_store(lake=None, day=None):
    day = day or date.today().isoformat()
    forecast_url = get_json(POINT)["properties"]["forecast"]
    data = get_json(forecast_url)

    if lake:
        raw = Path(lake) / "raw" / "nws" / "forecast" / f"ingest_date={day}"
        raw.mkdir(parents=True, exist_ok=True)
        (raw / "forecast.json").write_text(json.dumps(data, indent=1))

    rows = nightly_lows(data["properties"]["periods"])
    cn = connect("etl_loader")
    cur = cn.cursor()
    cur.execute("SELECT DataSourceID FROM DataSource WHERE SourceName = %s", (SOURCE_NAME,))
    found = cur.fetchone()
    if not found:
        raise SystemExit(f"DataSource row '{SOURCE_NAME}' missing - run 10_part4_schema.sql first.")
    source_id = found[0]
    for d, (lo, hi) in sorted(rows.items()):
        cur.execute("""
            INSERT INTO WeatherForecast (ForecastDate, MinTempF, MaxTempF, DataSourceID, FetchedAt)
            VALUES (%s, %s, %s, %s, NOW()) AS new
            ON DUPLICATE KEY UPDATE MinTempF = new.MinTempF,
                                    MaxTempF = COALESCE(new.MaxTempF, WeatherForecast.MaxTempF),
                                    FetchedAt = new.FetchedAt""",
                    (d, round(lo, 1), None if hi is None else round(hi, 1), source_id))
    cur.execute("UPDATE DataSource SET LastLoadedAt = NOW() WHERE DataSourceID = %s", (source_id,))
    cn.commit()
    cur.close()
    cn.close()

    print(f"Forecast stored for {len(rows)} nights:")
    for d, (lo, hi) in sorted(rows.items()):
        flag = "  <- cold snap (< 40 F)" if lo < 40 else ""
        print(f"  {d}  low {lo:5.1f} F  high {'' if hi is None else f'{hi:5.1f} F'}{flag}")
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lake", help="lake folder; the raw JSON is saved under raw/nws/forecast/")
    a = ap.parse_args()
    fetch_and_store(a.lake)


if __name__ == "__main__":
    main()
