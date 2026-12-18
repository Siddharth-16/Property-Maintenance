"""Download the six outside datasets of the data lake into a folder per day:

    <out>/<YYYY-MM-DD>/hpd_violations.csv, hpd_complaints.csv, nyc311_heat.csv,
                       dob_boiler_inspections.csv, pluto_bronx.csv, daily-summaries.csv

The file names match what build_lake.py expects. Every query has a full sort
order, so unchanged data always produces the same file and the same SHA-256.

Usage:
    python fetch_open_data.py --out downloads
    python fetch_open_data.py --out downloads --date 2026-12-16
"""
import argparse
import csv
import hashlib
import sys
import time
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

SODA = "https://data.cityofnewyork.us/resource/{id}.csv"

# file name -> (dataset id, SoQL query)
OPEN_DATA = {
    "hpd_violations.csv": ("wvxf-dwi5", {
        "$where": "upper(novdescription) like '%HEAT%'",
        "$order": "inspectiondate DESC, violationid DESC",
        "$limit": 50000,
    }),
    "hpd_complaints.csv": ("ygpa-z7cr", {
        "$where": "major_category = 'HEAT/HOT WATER' AND borough = 'BRONX' "
                  "AND received_date >= '2025-10-01'",
        "$order": "received_date DESC, problem_id DESC",
        "$limit": 400000,
    }),
    "nyc311_heat.csv": ("erm2-nwe9", {
        "$where": "complaint_type = 'HEAT/HOT WATER'",
        "$order": "created_date DESC, unique_key DESC",
        "$limit": 50000,
    }),
    "dob_boiler_inspections.csv": ("52dp-yji6", {
        "$order": "inspection_date DESC, tracking_number DESC",
        "$limit": 20000,
    }),
    "pluto_bronx.csv": ("64uk-42ks", {
        "$select": "bbl, borough, address, zipcode, yearbuilt, numfloors, unitsres, unitstotal, bldgclass",
        "$where": "borough = 'BX'",
        "$order": "bbl",
        "$limit": 200000,
    }),
}

NOAA = ("https://www.ncei.noaa.gov/access/services/data/v1?dataset=daily-summaries"
        "&stations=USW00094728&dataTypes=PRCP,SNOW,TMAX,TMIN&units=standard&format=csv"
        "&startDate=2023-10-01&endDate={end}")

# expected row counts, printed next to each download as a sanity check
EXPECTED_ROWS = {"hpd_violations.csv": 50000, "hpd_complaints.csv": 0, "nyc311_heat.csv": 50000,
              "dob_boiler_inspections.csv": 20000, "pluto_bronx.csv": 89362, "daily-summaries.csv": 1140}

# date column of each file, for printing its date range
DATE_COLUMN = {"hpd_violations.csv": "inspectiondate", "hpd_complaints.csv": "received_date",
               "nyc311_heat.csv": "created_date", "daily-summaries.csv": "DATE"}


def download(url, dest, tries=3):
    req = urllib.request.Request(url, headers={"User-Agent": "pm-ods-pipeline"})
    for attempt in range(1, tries + 1):
        try:
            with urllib.request.urlopen(req, timeout=300) as r, open(dest, "wb") as f:
                while chunk := r.read(1 << 20):
                    f.write(chunk)
            return
        except Exception as e:
            if attempt == tries:
                sys.exit(f"Download failed for {dest.name}: {e}")
            time.sleep(5 * attempt)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def summarize(path):
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f))
    col = DATE_COLUMN.get(path.name)
    span = ""
    if col and rows and col in rows[0]:
        dates = [r[col][:10] for r in rows if r[col]]
        span = f"  {min(dates)} .. {max(dates)}"
    return len(rows), span


def fetch_all(out_root, day):
    folder = Path(out_root) / day
    folder.mkdir(parents=True, exist_ok=True)
    for name, (ds, params) in OPEN_DATA.items():
        url = SODA.format(id=ds) + "?" + urllib.parse.urlencode(params, quote_via=urllib.parse.quote)
        download(url, folder / name)
    download(NOAA.format(end=day), folder / "daily-summaries.csv")

    print(f"Downloaded to {folder}")
    print(f"{'file':<30}{'rows':>9}{'expected':>9}  date range / sha256")
    for f in sorted(folder.glob("*.csv")):
        n, span = summarize(f)
        print(f"{f.name:<30}{n:>9}{EXPECTED_ROWS.get(f.name, 0):>9}{span}\n{'':<50}{sha256(f)}")
    return folder


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="downloads", help="root folder; one subfolder per day is created")
    ap.add_argument("--date", default=date.today().isoformat(), help="name of the day folder (YYYY-MM-DD)")
    a = ap.parse_args()
    fetch_all(a.out, a.date)


if __name__ == "__main__":
    main()
