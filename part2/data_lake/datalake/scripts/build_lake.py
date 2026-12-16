"""Build the property-maintenance data lake: raw -> cleaned -> curated, plus catalog.

Layout (mirrors the Amazon S3 bucket prefixes raw/ cleaned/ curated/ _catalog/):
  raw/      files exactly as received, partitioned by source and ingest date (immutable)
  cleaned/  typed, validated, de-duplicated Parquet with a standard 10-digit BBL,
            one folder per dataset (cleaned/<dataset>/part-0.parquet) so each
            folder can be read as one table
  curated/  analysis-ready tables that feed the ODS and the risk model (same layout)
  _catalog/ catalog.json (one entry per dataset) + quality_report.csv + join_coverage.csv

Usage: python3 build_lake.py <downloads_dir> <lake_root> [ingest_date YYYY-MM-DD]
(ingest_date defaults to 2026-11-19, the Part II load; the Part IV pipeline passes
the day of each new download so every load lands in its own ingest_date= folder)
(run gen_synthetic.py first so raw/iot, raw/tenant_requests and raw/documents exist)
"""
import hashlib
import json
import shutil
import sys
from pathlib import Path

import pandas as pd

src, lake = Path(sys.argv[1]), Path(sys.argv[2])
INGEST = sys.argv[3] if len(sys.argv) > 3 else "2026-11-19"
RAW, CLEAN, CUR, CAT = (lake / z for z in ("raw", "cleaned", "curated", "_catalog"))
for z in (CLEAN, CUR, CAT):
    z.mkdir(parents=True, exist_ok=True)

SOURCES = {
    # key: (file, raw subfolder, name, publisher, url, refresh, join key, structure)
    "hpd_violations": ("hpd_violations.csv", "nyc_open_data/hpd_violations",
                       "HPD Housing Maintenance Code Violations", "NYC HPD via NYC Open Data",
                       "https://data.cityofnewyork.us/d/wvxf-dwi5", "Daily", "BBL", "Structured"),
    "nyc311_heat": ("nyc311_heat.csv", "nyc_open_data/nyc311_heat",
                    "311 Service Requests - HEAT/HOT WATER", "NYC 311 via NYC Open Data",
                    "https://data.cityofnewyork.us/d/erm2-nwe9", "Daily", "BBL", "Structured"),
    "hpd_complaints": ("hpd_complaints.csv", "nyc_open_data/hpd_complaints",
                       "HPD Housing Maintenance Code Complaints and Problems", "NYC HPD via NYC Open Data",
                       "https://data.cityofnewyork.us/d/ygpa-z7cr", "Daily", "BBL", "Structured"),
    "dob_boiler": ("dob_boiler_inspections.csv", "nyc_open_data/dob_boiler_inspections",
                   "DOB NOW: Safety Boiler", "NYC DOB via NYC Open Data",
                   "https://data.cityofnewyork.us/d/52dp-yji6", "Daily", "BIN", "Structured"),
    "pluto_bronx": ("pluto_bronx.csv", "nyc_open_data/pluto",
                    "Primary Land Use Tax Lot Output (PLUTO) - Bronx", "NYC DCP via NYC Open Data",
                    "https://data.cityofnewyork.us/d/64uk-42ks", "Monthly", "BBL", "Structured"),
    "noaa_weather": ("daily-summaries*.csv", "noaa/daily_summaries",   # newest matching file
                     "NOAA GHCN Daily - Central Park (USW00094728)", "NOAA NCEI",
                     "https://www.ncei.noaa.gov/access/services/data/v1?dataset=daily-summaries&stations=USW00094728",
                     "Daily", "Borough + date", "Structured"),
}
catalog, quality, coverage = [], [], []


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def norm_bbl(s):
    """Any BBL form (2026100012.0, '2026100012.00000000') -> 10-char string, else NA."""
    s = pd.to_numeric(s, errors="coerce")
    out = s.dropna().astype("int64").astype(str)
    out = out.where(out.str.fullmatch(r"[1-5]\d{9}"))
    return out.reindex(s.index)


def q(dataset, rule, before, after):
    quality.append({"dataset": dataset, "rule": rule, "rows_in": before, "rows_out": after,
                    "removed": before - after})


def write(df, name, zone=CLEAN):
    p = zone / name / "part-0.parquet"
    p.parent.mkdir(parents=True, exist_ok=True)
    # microsecond timestamps: most Parquet readers handle them (pandas defaults to nanoseconds)
    df.to_parquet(p, index=False, coerce_timestamps="us", allow_truncated_timestamps=True)
    return p


# ------------------------------------------------------------------ 1. RAW (copy as is)
raw_paths = {}
for key, (fname, sub, *_rest) in SOURCES.items():
    found = sorted(src.glob(fname))
    if not found:
        sys.exit(f"Missing {fname} in {src}")
    dest = RAW / sub / f"ingest_date={INGEST}" / found[-1].name
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(found[-1], dest)
    raw_paths[key] = dest

# ------------------------------------------------------------------ 2. CLEANED
read = {k: pd.read_csv(p, low_memory=False) for k, p in raw_paths.items()}

# HPD violations
v = read["hpd_violations"]
n0 = len(v)
v = v.drop_duplicates("violationid"); q("hpd_violations", "duplicate violationid", n0, len(v)); n = len(v)
v["bbl"] = norm_bbl(v["bbl"])
v = v[v["bbl"].notna()]; q("hpd_violations", "missing or malformed BBL", n, len(v))
desc = v["novdescription"].str.upper()
v["heat_related"] = desc.str.contains(r"\bHEAT|HOT WATER|BOILER", regex=True)
n = len(v); v = v[v["heat_related"]]; q("hpd_violations", "not heat/hot-water related", n, len(v))
for c in ("inspectiondate", "novissueddate", "originalcorrectbydate", "certifieddate", "currentstatusdate"):
    v[c] = pd.to_datetime(v[c], errors="coerce")
v["bin"] = pd.to_numeric(v["bin"], errors="coerce").astype("Int64").astype(str).replace("<NA>", pd.NA)
v_clean = v[["violationid", "bbl", "bin", "boro", "apartment", "class", "inspectiondate", "novissueddate",
             "originalcorrectbydate", "certifieddate", "novdescription", "currentstatus", "violationstatus",
             "latitude", "longitude"]].rename(columns={"class": "violation_class"})
write(v_clean, "hpd_violations")

# 311
s = read["nyc311_heat"]
n0 = len(s); s = s.drop_duplicates("unique_key"); q("nyc311_heat", "duplicate unique_key", n0, len(s))
s["bbl"] = norm_bbl(s["bbl"]); n = len(s); s = s[s["bbl"].notna()]; q("nyc311_heat", "missing or malformed BBL", n, len(s))
s["created_date"] = pd.to_datetime(s["created_date"]); s["closed_date"] = pd.to_datetime(s["closed_date"], errors="coerce")
s["problem"] = s["descriptor_2"].fillna(s["descriptor"])
s["hours_to_close"] = (s["closed_date"] - s["created_date"]).dt.total_seconds() / 3600
s_clean = s[["unique_key", "created_date", "closed_date", "hours_to_close", "bbl", "borough", "incident_zip",
             "descriptor", "problem", "status", "resolution_description", "open_data_channel_type",
             "latitude", "longitude"]]
write(s_clean, "nyc311_heat")

# HPD complaints
c = read["hpd_complaints"]
n0 = len(c); c = c.drop_duplicates("problem_id"); q("hpd_complaints", "duplicate problem_id", n0, len(c))
c["bbl"] = norm_bbl(c["bbl"]); n = len(c); c = c[c["bbl"].notna()]; q("hpd_complaints", "missing or malformed BBL", n, len(c))
c["received_date"] = pd.to_datetime(c["received_date"])
c["bin"] = pd.to_numeric(c["bin"], errors="coerce").astype("Int64").astype(str).replace("<NA>", pd.NA)
c_clean = c[["problem_id", "complaint_id", "received_date", "bbl", "bin", "borough", "apartment",
             "major_category", "minor_category", "problem_status", "status_description"]]
write(c_clean, "hpd_complaints")

# DOB boilers
b = read["dob_boiler"]
n0 = len(b); b = b.drop_duplicates("tracking_number"); q("dob_boiler", "duplicate tracking_number", n0, len(b))
b["inspection_date"] = pd.to_datetime(b["inspection_date"], format="%m/%d/%Y %H:%M:%S", errors="coerce")
n = len(b); b = b[b["inspection_date"].notna()]; q("dob_boiler", "unparseable inspection_date", n, len(b))
b["bin"] = pd.to_numeric(b["bin_number"], errors="coerce").astype("Int64").astype(str)
n = len(b); b = b[b["bin"].str.fullmatch(r"[1-5]\d{6}") & ~b["bin"].str.fullmatch(r"[1-5]000000")]
q("dob_boiler", "missing or placeholder BIN", n, len(b))
b["defects_exist"] = b["defects_exist"].eq("Yes")
# owner/applicant names are personal data - not needed for analytics, dropped in cleaned zone
b_clean = b[["tracking_number", "boiler_id", "bin", "boiler_make", "boiler_model", "pressure_type",
             "inspection_type", "inspection_date", "defects_exist", "report_status"]]
write(b_clean, "dob_boiler")

# PLUTO
p = read["pluto_bronx"]
p["bbl"] = norm_bbl(p["bbl"]); n0 = len(p); p = p[p["bbl"].notna()]; q("pluto_bronx", "missing or malformed BBL", n0, len(p))
p["yearbuilt"] = p["yearbuilt"].where(p["yearbuilt"] > 0)
n = len(p); p = p[p["unitsres"] > 0]; q("pluto_bronx", "no residential units", n, len(p))
p_clean = p[["bbl", "borough", "address", "zipcode", "yearbuilt", "numfloors", "unitsres", "unitstotal", "bldgclass"]]
write(p_clean, "pluto_bronx")

# NOAA
w = read["noaa_weather"].rename(columns=str.lower).rename(columns={"date": "obs_date"})  # 'date' is a reserved word in SQL
w["obs_date"] = pd.to_datetime(w["obs_date"])
n0 = len(w); w = w[w["tmin"].notna() & w["tmax"].notna()]; q("noaa_weather", "missing TMIN/TMAX", n0, len(w))
w["heating_degree_days"] = (65 - (w["tmin"] + w["tmax"]) / 2).clip(lower=0)
write(w, "noaa_weather")

# synthetic: sensors + tenant texts
sensor = pd.concat(pd.read_json(f, lines=True) for f in sorted((RAW / "iot/boiler_readings").rglob("*.jsonl")))
sensor["ts"] = pd.to_datetime(sensor["ts"])
write(sensor, "boiler_readings")
texts = pd.read_json(next((RAW / "tenant_requests").rglob("*.jsonl")), lines=True)
texts["submitted_at"] = pd.to_datetime(texts["submitted_at"])
write(texts, "tenant_requests")

# ------------------------------------------------------------------ 3. CURATED
# 3a. BIN -> BBL bridge (violations and complaints carry both)
bridge = pd.concat([v_clean[["bin", "bbl"]], c_clean[["bin", "bbl"]]]).dropna().drop_duplicates("bin")

# 3b. building heat profile (one row per BBL seen anywhere)
latest_boiler = (b_clean.merge(bridge, on="bin", how="inner")
                 .sort_values("inspection_date").groupby("bbl").tail(1)
                 [["bbl", "inspection_date", "defects_exist", "pressure_type"]]
                 .rename(columns={"inspection_date": "last_boiler_inspection",
                                  "defects_exist": "last_boiler_defects"}))
prof = (pd.DataFrame({"bbl": pd.concat([v_clean.bbl, s_clean.bbl, c_clean.bbl, p_clean.bbl]).unique()})
        .merge(s_clean.groupby("bbl").size().rename("complaints_311").reset_index(), how="left")
        .merge(c_clean.groupby("bbl").size().rename("hpd_complaints").reset_index(), how="left")
        .merge(v_clean[v_clean.violation_class == "C"].groupby("bbl").size().rename("class_c_heat_violations").reset_index(), how="left")
        .merge(v_clean[v_clean.currentstatus.str.contains("NOT COMPLIED|OPEN|NOV SENT", case=False, na=False)]
               .groupby("bbl").size().rename("open_heat_violations").reset_index(), how="left")
        .merge(latest_boiler, how="left")
        .merge(p_clean[["bbl", "address", "yearbuilt", "numfloors", "unitsres", "bldgclass"]], how="left"))
for col in ("complaints_311", "hpd_complaints", "class_c_heat_violations", "open_heat_violations"):
    prof[col] = prof[col].fillna(0).astype(int)
prof["borough_code"] = prof["bbl"].str[0].map({"1": "MANHATTAN", "2": "BRONX", "3": "BROOKLYN", "4": "QUEENS", "5": "STATEN ISLAND"})
prof["building_age"] = 2026 - prof["yearbuilt"]
write(prof, "building_heat_profile", CUR)

# 3c. citywide daily complaints vs weather (shows weather <-> complaints link)
daily = (s_clean.assign(obs_date=s_clean.created_date.dt.normalize()).groupby("obs_date").size().rename("complaints_311").reset_index()
         .merge(w[["obs_date", "tmin", "tmax", "heating_degree_days"]], on="obs_date", how="left"))
write(daily, "daily_heat_complaints_weather", CUR)

# ------------------------------------------------------------------ 4. JOIN COVERAGE (hybrid linkage proof)
pl = set(p_clean.bbl)
def cov(name, keys, target, label):
    keys = pd.Series(keys).dropna()
    coverage.append({"from": name, "to": label, "rows": len(keys), "matched": int(keys.isin(target).sum()),
                     "match_pct": round(100 * keys.isin(target).mean(), 1)})
cov("311 heat complaints (Bronx)", s_clean[s_clean.bbl.str.startswith("2")].bbl, pl, "PLUTO Bronx by BBL")
cov("HPD heat violations (Bronx)", v_clean[v_clean.bbl.str.startswith("2")].bbl, pl, "PLUTO Bronx by BBL")
cov("HPD heat complaints (Bronx)", c_clean[c_clean.bbl.str.startswith("2")].bbl, pl, "PLUTO Bronx by BBL")
cov("DOB boiler filings (all)", b_clean.bin, set(bridge.bin), "BBL via BIN bridge")
cov("311 heat complaints (all)", s_clean.bbl, set(v_clean.bbl) | set(c_clean.bbl), "HPD violations/complaints by BBL")
pd.DataFrame(coverage).to_csv(CAT / "join_coverage.csv", index=False)
pd.DataFrame(quality).to_csv(CAT / "quality_report.csv", index=False)

# ------------------------------------------------------------------ 5. CATALOG
def entry(name, zone, path, fmt, structure, rows, cols, **kw):
    path = Path(path)
    files = [path] if path.is_file() else [f for f in path.rglob("*") if f.is_file()]
    catalog.append({"dataset": name, "zone": zone, "path": str(path.relative_to(lake)), "format": fmt,
                    "structure": structure, "rows": rows, "columns": cols,
                    "files": len(files), "bytes": sum(f.stat().st_size for f in files),
                    "sha256": sha256(files[0]) if len(files) == 1 else None, **kw})

for key, (fname, sub, nm, pub, url, refresh, jk, st) in SOURCES.items():
    df = read[key]
    entry(nm, "raw", raw_paths[key], "CSV", st, len(df), len(df.columns), publisher=pub, source_url=url,
          refresh=refresh, join_key=jk, ingest_date=INGEST, synthetic=False)
entry("Boiler sensor readings", "raw", RAW / "iot/boiler_readings", "JSON Lines", "Semi-structured",
      len(sensor), len(sensor.columns), publisher="Building IoT gateway", refresh="Real time (hourly sample)",
      join_key="sensor_id / equipment_id", synthetic=True)
entry("Tenant repair request texts", "raw", RAW / "tenant_requests", "JSON Lines", "Unstructured text",
      len(texts), len(texts.columns), publisher="Tenant portal", refresh="Real time", join_key="unit_id / BBL",
      synthetic=True)
entry("Repair and inspection documents", "raw", RAW / "documents", "PDF", "Unstructured", None, None,
      publisher="Vendors / inspectors", refresh="On upload", join_key="Document table (StorageURI)", synthetic=True)
for f in sorted(CLEAN.glob("*/part-0.parquet")):
    df = pd.read_parquet(f); entry(f.parent.name, "cleaned", f.parent, "Parquet", "Structured", len(df), len(df.columns))
for f in sorted(CUR.glob("*/part-0.parquet")):
    df = pd.read_parquet(f); entry(f.parent.name, "curated", f.parent, "Parquet", "Structured", len(df), len(df.columns))
(CAT / "catalog.json").write_text(json.dumps(catalog, indent=2, default=str))

print(pd.DataFrame(quality).to_string(index=False))
print()
print(pd.DataFrame(coverage).to_string(index=False))
print()
print(pd.DataFrame(catalog)[["zone", "dataset", "format", "rows", "bytes"]].to_string(index=False))
