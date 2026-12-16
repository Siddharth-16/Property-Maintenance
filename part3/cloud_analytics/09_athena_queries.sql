-- Part III - Athena queries on the S3 data lake
-- A. Database
CREATE DATABASE IF NOT EXISTS pm_lake;
-- B. Tables over the lake (only the columns we are querying are declared
--    Parquet columns are matched by name)
-- B1. 311 heat complaints (cleaned zone, Parquet)
CREATE EXTERNAL TABLE IF NOT EXISTS pm_lake.nyc311_heat (
  unique_key bigint,
  created_date timestamp,
  hours_to_close double,
  bbl string,
  borough string,
  descriptor string,
  status string
) STORED AS PARQUET LOCATION 's3://datalake-anajwala-gohil/cleaned/nyc311_heat/';
-- B2. NOAA daily weather, Central Park (cleaned zone, Parquet)
CREATE EXTERNAL TABLE IF NOT EXISTS pm_lake.noaa_weather (
  obs_date timestamp,
  tmin bigint,
  tmax bigint,
  heating_degree_days double
) STORED AS PARQUET LOCATION 's3://datalake-anajwala-gohil/cleaned/noaa_weather/';
-- B3. ML output: risk score of every Bronx multi-family building (curated zone)
CREATE EXTERNAL TABLE IF NOT EXISTS pm_lake.heat_risk_scores (
  bbl string,
  address string,
  zipcode double,
  risk_score double,
  risk_level string,
  model string,
  unitsres double,
  viol_c_12m double,
  bldg_type string
) STORED AS PARQUET LOCATION 's3://datalake-anajwala-gohil/curated/heat_risk_scores/';
-- B4. Boiler sensor readings (raw zone, JSON Lines), PARTITIONED by the folder
--     names sensor_id=N/month=YYYY-MM that the lake already uses
CREATE EXTERNAL TABLE IF NOT EXISTS pm_lake.boiler_readings_raw (
  measure string,
  value double,
  unit string,
  equipment_id int,
  building_bbl string,
  ts string,
  outdoor_f double,
  status string,
  synthetic boolean
) PARTITIONED BY (sensor_id int, month string) ROW FORMAT SERDE 'org.openx.data.jsonserde.JsonSerDe' LOCATION 's3://datalake-anajwala-gohil/raw/iot/boiler_readings/';
-- Register the partitions (Athena scans the folder names once)
MSCK REPAIR TABLE pm_lake.boiler_readings_raw;
-- Check: one row per partition (2 sensors x 14 months = 28)
SHOW PARTITIONS pm_lake.boiler_readings_raw;
-- C. Analytics queries 
-- C1. Does cold weather drive heat complaints? (311 joined with NOAA by day)
SELECT CASE
    WHEN w.tmin < 32 THEN '1. below 32F'
    WHEN w.tmin < 40 THEN '2. 32-39F'
    WHEN w.tmin < 50 THEN '3. 40-49F'
    ELSE '4. 50F and above'
  END AS min_temp_band,
  COUNT(*) AS days,
  ROUND(AVG(c.complaints), 0) AS avg_complaints_per_day,
  MAX(c.complaints) AS max_complaints_in_a_day
FROM (
    SELECT date(created_date) AS d,
      COUNT(*) AS complaints
    FROM pm_lake.nyc311_heat
    GROUP BY date(created_date)
  ) c
  JOIN pm_lake.noaa_weather w ON date(w.obs_date) = c.d
GROUP BY 1
ORDER BY 1;
-- C2. Where are the high-risk buildings? ML scores by zip code (where to send crews)
SELECT CAST(zipcode AS integer) AS zip_code,
  COUNT(*) AS buildings,
  SUM(
    CASE
      WHEN risk_level = 'High' THEN 1
      ELSE 0
    END
  ) AS high_risk_buildings,
  ROUND(
    100.0 * SUM(
      CASE
        WHEN risk_level = 'High' THEN 1
        ELSE 0
      END
    ) / COUNT(*),
    1
  ) AS pct_high,
  ROUND(AVG(risk_score), 3) AS avg_risk_score
FROM pm_lake.heat_risk_scores
GROUP BY CAST(zipcode AS integer)
HAVING COUNT(*) >= 100
ORDER BY high_risk_buildings DESC
LIMIT 10;
-- C3. Boiler sensor alarms per month (sensor 1 = boiler pressure of building 1)
SELECT month,
  COUNT(*) AS readings,
  SUM(
    CASE
      WHEN status LIKE 'ALARM%' THEN 1
      ELSE 0
    END
  ) AS alarms,
  ROUND(MIN(value), 2) AS min_pressure_psi,
  ROUND(AVG(outdoor_f), 1) AS avg_outdoor_f
FROM pm_lake.boiler_readings_raw
WHERE sensor_id = 1
GROUP BY month
ORDER BY month;
-- D. Partition pruning (the partitioning choice from the physical design)
-- D1. Without a partition filter: Athena reads every file (all sensors, all months)
SELECT status,
  COUNT(*) AS readings
FROM pm_lake.boiler_readings_raw
GROUP BY status;
-- D2. With a partition filter: Athena reads only sensor_id=1/month=2026-11/
SELECT status,
  COUNT(*) AS readings
FROM pm_lake.boiler_readings_raw
WHERE sensor_id = 1
  AND month = '2026-11'
GROUP BY status;