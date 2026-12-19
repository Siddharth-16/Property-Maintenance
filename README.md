# Property maintenance: heat and hot-water risk

CSCI-GA.2433 Database Systems, Fall 2026, NYU
Siddharth Anajwala (N17078030) and Aditya Gohil (N15213612)

A property-maintenance company in New York City keeps its buildings' heat and
hot water running. This repository holds the four parts of the project: the
data model, the data lake, the physical design and risk model on AWS, and a
workflow application that uses the model's scores.

The live demo address, its login and the video walkthrough are in the Part 4
report.

## Repository layout

| Folder                         | Contents                                                                                               |
| ------------------------------ | ------------------------------------------------------------------------------------------------------ |
| `part1`                        | Conceptual ER model and the Part 1 report                                                              |
| `part2/logical_model`          | Baseline and optimized schema, sample data, ER and schema diagrams                                     |
| `part2/data_lake`              | Data lake (raw, cleaned, curated zones, catalog) and its build script                                  |
| `part2/architecture_and_cloud` | First reference architecture and S3 screenshots                                                        |
| `part3/physical_model`         | Physical design (indexes, summary table, trigger, roles), load-test volume, workload queries and tests |
| `part3/ml_model`               | Heat-violation risk model, Bronx building registration, model output                                   |
| `part3/cloud_analytics`        | Athena queries                                                                                         |
| `part4/sql`                    | Part 4 schema additions, sample data, service logins                                                   |
| `part4/pipeline`               | Nightly pipeline: forecast, open-data downloads, change detection, retraining                          |
| `part4/webapp`                 | Django application with the ORM over the existing schema                                               |
| `part4/deploy`                 | gunicorn and nginx configuration for the web server                                                    |
| `part4/design`                 | BPMN model and architecture diagrams                                                                   |

## Stack

- Amazon RDS for MySQL 8 (database `pm_ods`), Amazon S3 and Athena
- Python: pandas and scikit-learn for the model, Django with PyMySQL for the application
- Amazon EC2 with nginx and gunicorn for the hosted application

## Running it on another MySQL 8 server

1. Run the schema scripts in order:
   - `part2/logical_model/02_optimized_schema.sql` and `03_sample_data.sql`
   - `part3/physical_model/06_physical_design.sql`
   - `part3/ml_model/08_register_bronx_buildings.sql`
   - `part4/sql/10_schema.sql`, `11_sample_data.sql` and `12_service_logins.sql`
2. Copy `part4/.env.example` to `part4/.env`, fill in the host and passwords,
   then run `source part4/.env`.
3. Install the packages and run the pipeline once:

   ```bash
   python -m venv .venv && source .venv/bin/activate
   pip install -r requirements.txt -r part4/pipeline/requirements.txt
   python part4/pipeline/run_pipeline.py --downloads ~/pm_downloads --lake ~/pm_lake/datalake
   ```

4. Start the application and open http://127.0.0.1:8000/:

   ```bash
   cd part4/webapp
   python manage.py runserver
   ```

`python manage.py query_report` prints the query counts, timings and plans
used in the Part 4 report.

Passwords live only in `part4/.env`, which git ignores.
