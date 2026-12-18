"""
Part IV - the data-driven module (UC3). Runs every night from cron.

  1. Fetch the NWS forecast into WeatherForecast              (etl_loader)
  2. Download the six outside datasets                        (fetch_open_data.py)
  3. Compare each file's SHA-256 with DataSource.LastFileSha256
  4. If a training dataset changed (or --force):
       a. rebuild the lake: Part II build_lake.py <downloads> <lake> <date>
       b. retrain:          Part III heat_risk_model.py --write-db --version <next>   (ml_job)
       c. store the new fingerprints and LastLoadedAt          (etl_loader)
       d. optionally copy the lake to S3 (--sync-s3)
     Otherwise nothing is retrained.
  5. Refresh the dashboard summary: CALL sp_refresh_building_risk_summary()   (ml_job)

Fingerprints are stored only after the retrain succeeded, so a failed night
leaves the old ones in place and the next run tries again.

Usage (from the repo root, after `source part4/.env`):
    python part4/pipeline/run_pipeline.py --downloads ~/pm_downloads --lake ~/pm_lake/datalake
    ... --force            retrain even if nothing changed
    ... --skip-download    reuse today's download folder
    ... --sync-s3 s3://datalake-anajwala-gohil
"""
import argparse
import hashlib
import os
import subprocess
import sys
from datetime import date, datetime
from pathlib import Path

import fetch_forecast
import fetch_open_data
from db import connect

REPO = Path(__file__).resolve().parents[2]
BUILD_LAKE = REPO / "part2" / "data_lake" / "datalake" / "scripts" / "build_lake.py"
MODEL = REPO / "part3" / "ml_model" / "heat_risk_model.py"
MODEL_NAME = "heat-violation-risk"

# downloaded file -> DataSource.SourceName (rows from Part II 03_sample_data.sql)
SOURCES = {
    "hpd_violations.csv": "HPD Housing Maintenance Code Violations",
    "hpd_complaints.csv": "HPD Housing Maintenance Code Complaints and Problems",
    "dob_boiler_inspections.csv": "DOB NOW: Safety Boiler",
    "pluto_bronx.csv": "Primary Land Use Tax Lot Output (PLUTO) - Bronx",
    "nyc311_heat.csv": "311 Service Requests - HEAT/HOT WATER",
    "daily-summaries.csv": "NOAA GHCN Daily - Central Park (USW00094728)",
}
# the model's inputs; 311 and NOAA feed only the Athena analytics
TRAINING = {"hpd_violations.csv", "hpd_complaints.csv", "dob_boiler_inspections.csv", "pluto_bronx.csv"}


def log(msg):
    print(f"[{datetime.now():%Y-%m-%d %H:%M:%S}] {msg}", flush=True)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def stored_fingerprints():
    cn = connect("etl_loader")
    cur = cn.cursor()
    cur.execute("SELECT SourceName, LastFileSha256 FROM DataSource")
    out = dict(cur.fetchall())
    cn.close()
    return out


def save_fingerprints(new):
    cn = connect("etl_loader")
    cur = cn.cursor()
    for fname, digest in new.items():
        cur.execute("UPDATE DataSource SET LastFileSha256 = %s, LastLoadedAt = NOW() WHERE SourceName = %s",
                    (digest, SOURCES[fname]))
    cn.commit()
    cn.close()


def next_version():
    cn = connect("ml_job")
    cur = cn.cursor()
    cur.execute("SELECT ModelVersion FROM PredictionModel WHERE ModelName = %s", (MODEL_NAME,))
    versions = [tuple(int(p) for p in v.split(".")) for (v,) in cur.fetchall()]
    cn.close()
    major, minor = max(versions) if versions else (2, -1)
    return f"{major}.{minor + 1}"


def refresh_summary():
    cn = connect("ml_job")
    cur = cn.cursor()
    cur.execute("CALL sp_refresh_building_risk_summary()")
    cn.commit()
    cur.execute("""SELECT m.ModelVersion, m.RiskThreshold,
                          (SELECT COUNT(*) FROM RiskScore r WHERE r.ModelID = m.ModelID),
                          (SELECT COUNT(*) FROM v_flagged_buildings WHERE RiskLevel = 'High')
                   FROM PredictionModel m WHERE m.IsActive""")
    row = cur.fetchone()
    cn.close()
    return row


def run(step, cmd, env=None):
    log(f"{step}: {' '.join(str(c) for c in cmd)}")
    subprocess.run([str(c) for c in cmd], check=True, env=env)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--downloads", required=True, help="root of the daily download folders")
    ap.add_argument("--lake", required=True, help="full local data lake (contains raw/ and cleaned/)")
    ap.add_argument("--date", default=date.today().isoformat())
    ap.add_argument("--force", action="store_true", help="retrain even if no training data changed")
    ap.add_argument("--skip-download", action="store_true", help="reuse the download folder of --date")
    ap.add_argument("--sync-s3", metavar="S3_URI", help="copy the rebuilt lake to this bucket")
    a = ap.parse_args()
    lake, day = Path(a.lake).expanduser(), a.date
    folder = Path(a.downloads).expanduser() / day

    log("=== Nightly pipeline start ===")

    # 1. forecast
    log("Step 1: weather forecast")
    fetch_forecast.fetch_and_store(lake, day)

    # 2. downloads
    if a.skip_download and folder.exists():
        log(f"Step 2: reusing downloads in {folder}")
    else:
        log("Step 2: downloading outside datasets")
        fetch_open_data.fetch_all(Path(a.downloads).expanduser(), day)

    # 3. change detection
    log("Step 3: comparing fingerprints with DataSource.LastFileSha256")
    old = stored_fingerprints()
    new = {f: sha256(folder / f) for f in SOURCES}
    changed = [f for f in SOURCES if old.get(SOURCES[f]) != new[f]]
    for f in SOURCES:
        prev = (old.get(SOURCES[f]) or "none")[:12]
        state = "CHANGED" if f in changed else "same"
        role = "training" if f in TRAINING else "analytics"
        print(f"    {f:<28} {role:<10} stored {prev:<12}  new {new[f][:12]}  {state}")
    training_changed = sorted(set(changed) & TRAINING)

    # 4. rebuild + retrain
    if training_changed or a.force:
        reason = ", ".join(training_changed) if training_changed else "--force"
        log(f"Step 4: training data changed ({reason}) -> rebuild lake and retrain")
        run("4a rebuild lake", [sys.executable, BUILD_LAKE, folder, lake, day])
        version = next_version()
        env = dict(os.environ, RDS_USER="ml_job", RDS_PASSWORD=os.environ.get("ML_PASSWORD", ""))
        run(f"4b retrain as v{version}",
            [sys.executable, MODEL, "--lake", lake, "--write-db", "--version", version,
             "--out", folder / "ml_output"], env=env)
        save_fingerprints(new)
        log("4c fingerprints and LastLoadedAt stored")
        if a.sync_s3:
            run("4d copy lake to S3", ["aws", "s3", "sync", lake, a.sync_s3, "--exclude", "*.DS_Store"])
    else:
        log("Step 4: no training data changed -> model not retrained")

    # 5. dashboard summary
    log("Step 5: refreshing BuildingRiskSummary")
    version, threshold, n_scores, n_high = refresh_summary()
    log(f"Active model v{version} (threshold {threshold}): {n_scores} scores, {n_high} High-risk buildings")
    log("=== Nightly pipeline done ===")


if __name__ == "__main__":
    main()
