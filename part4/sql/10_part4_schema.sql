-- =====================================================================
-- Part IV - schema additions for the end-to-end workflow (pm_ods on Amazon RDS)
-- Runs once, as admin, on top of Part II (02_optimized_schema.sql) and
-- Part III (06_physical_design.sql). Adds only what the Part IV use cases need:
--   1. change detection for the data pipeline (UC3)
--   2. the weather forecast and the cold-snap rule (UC4)
--   3. privileges the new steps need, within the existing roles
-- =====================================================================
USE pm_ods;

-- ---------------------------------------------------------------------
-- 1. Change detection (UC3)
--    The pipeline fingerprints each downloaded file. When the fingerprint
--    differs from the one stored here, the data changed and the model is
--    retrained; otherwise nothing is retrained.
-- ---------------------------------------------------------------------
ALTER TABLE DataSource
  ADD COLUMN LastFileSha256 CHAR(64) NULL
    COMMENT 'SHA-256 of the last file loaded; a new value means the data changed'
    AFTER LastLoadedAt,
  ADD CONSTRAINT chk_datasource_sha256
    CHECK (LastFileSha256 IS NULL OR LastFileSha256 REGEXP '^[0-9a-f]{64}$');

-- ---------------------------------------------------------------------
-- 2. Weather forecast and the cold-snap rule (UC4)
--    One row per night, overwritten by each daily fetch from the
--    National Weather Service. Registered in the catalog like every
--    other outside dataset (H1 lineage).
-- ---------------------------------------------------------------------
INSERT INTO DataSource (SourceName, Publisher, SourceURL, DataFormat, StructureType, LakePath,
                        RefreshFrequency, JoinKey, DataOwner, LastLoadedAt)
VALUES ('NWS 7-day forecast - Central Park', 'National Weather Service',
        'https://api.weather.gov/points/40.7826,-73.9656', 'JSON', 'Semi-structured',
        's3://datalake-anajwala-gohil/raw/nws/forecast/', 'Daily', 'Forecast date',
        'Dana Reyes', NULL);

CREATE TABLE WeatherForecast (
  ForecastDate DATE         NOT NULL COMMENT 'the night the low applies to',
  MinTempF     DECIMAL(5,1) NOT NULL COMMENT 'forecast overnight low',
  MaxTempF     DECIMAL(5,1) NULL     COMMENT 'forecast daytime high of the same date',
  DataSourceID SMALLINT UNSIGNED NOT NULL,
  FetchedAt    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ForecastDate),
  CONSTRAINT fk_forecast_source FOREIGN KEY (DataSourceID) REFERENCES DataSource (DataSourceID),
  CONSTRAINT chk_forecast_range CHECK (MinTempF BETWEEN -50 AND 130
                                       AND (MaxTempF IS NULL OR MaxTempF BETWEEN -50 AND 130))
) ENGINE=InnoDB;

-- Business rule: a night with a forecast low under 40 F is a cold snap.
-- The 40 F line comes from the Part III Athena finding (311 heat complaints
-- double on 40-49 F days and peak below 40 F).
CREATE VIEW v_cold_snap AS
SELECT ForecastDate, MinTempF, MaxTempF,
       (MinTempF < 40) AS IsColdSnap,
       FetchedAt
FROM WeatherForecast;

-- ---------------------------------------------------------------------
-- 3. Privileges for the new steps (existing roles only)
-- ---------------------------------------------------------------------
-- Technician app page "my jobs": which work orders am I assigned to
GRANT SELECT ON pm_ods.WorkOrderAssignment TO pm_technician;
GRANT SELECT ON pm_ods.Technician          TO pm_technician;

-- ETL loader stores the forecast (it already updates DataSource)
GRANT SELECT, INSERT, UPDATE ON pm_ods.WeatherForecast TO pm_etl;

-- Scoring job rebuilds the dashboard summary right after writing new scores
GRANT EXECUTE ON PROCEDURE pm_ods.sp_refresh_building_risk_summary TO pm_analyst;

-- Coordinators already have SELECT on pm_ods.*, which covers the new table and view.

-- ---------------------------------------------------------------------
-- Checks (run after the script; take screenshots for the report)
-- ---------------------------------------------------------------------
-- DESCRIBE DataSource;                       -- LastFileSha256 present
-- SELECT DataSourceID, SourceName FROM DataSource;
-- SHOW CREATE TABLE WeatherForecast;
-- SHOW GRANTS FOR pm_technician;
-- SHOW GRANTS FOR pm_etl;
-- SHOW GRANTS FOR pm_analyst;
