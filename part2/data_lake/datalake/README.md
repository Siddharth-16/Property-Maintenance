# Property-maintenance data lake (Part II)

Local copy of the lake that is deployed to the Amazon S3 bucket `datalake-anajwala-gohil`
(prefixes `raw/`, `cleaned/`, `curated/`, `_catalog/`). Each dataset in `cleaned/` and `curated/`
has its own folder, so it can be read as one table.

| Folder | Contents |
|---|---|
| `raw/nyc_open_data/...`, `raw/noaa/...` | Public datasets as downloaded on 2026-11-19, partitioned by `ingest_date=` |
| `raw/iot/boiler_readings/sensor_id=N/month=YYYY-MM/` | Synthetic boiler sensor readings (JSON Lines) |
| `raw/tenant_requests/` | Synthetic tenant repair request texts (JSON Lines, English and Spanish) |
| `raw/documents/` | Synthetic invoice and boiler inspection report (PDF), linked from the ODS `Document` table |
| `cleaned/<dataset>/part-0.parquet` | One folder per dataset, typed and validated Parquet |
| `curated/<table>/part-0.parquet` | `building_heat_profile`, `daily_heat_complaints_weather` |
| `_catalog/` | `catalog.json` (every dataset, every zone), `quality_report.csv`, `join_coverage.csv` |

**Submission copy:** to keep the archive small, each public CSV in `raw/` keeps only its
header and first 1,000 rows (the full files total about 122 MB). `cleaned/`, `curated/` and the
catalog were built from the **full** files. To rebuild the full lake:

1. Download the six public datasets with the links in `_catalog/catalog.json` (`source_url`)
   using the same filters (heat and hot water only; PLUTO for the Bronx).
2. `python3 scripts/gen_synthetic.py <noaa.csv> datalake`
3. `python3 scripts/build_lake.py <downloads_dir> datalake`

Records marked `"synthetic": true` were generated for this course project and are not real data.
