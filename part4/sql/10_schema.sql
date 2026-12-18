-- Schema additions: pipeline change detection, weather forecast and
-- cold-snap view, and the privileges they need.
USE pm_ods;
-- 1. Change detection
--    The pipeline fingerprints each downloaded file. When the fingerprint
--    differs from the one stored here, the data changed and the model is
--    retrained; otherwise nothing is retrained.
ALTER TABLE DataSource
ADD COLUMN LastFileSha256 CHAR(64) NULL COMMENT 'SHA-256 of the last file loaded; a new value means the data changed'
AFTER LastLoadedAt,
  ADD CONSTRAINT chk_datasource_sha256 CHECK (
    LastFileSha256 IS NULL
    OR LastFileSha256 REGEXP '^[0-9a-f]{64}$'
  );
-- 2. Weather forecast
--    One row per night, overwritten by each daily fetch from the
--    National Weather Service. Registered in the catalog like every
--    other outside dataset (H1 lineage).
INSERT INTO DataSource (
    SourceName,
    Publisher,
    SourceURL,
    DataFormat,
    StructureType,
    LakePath,
    RefreshFrequency,
    JoinKey,
    DataOwner,
    LastLoadedAt
  )
VALUES (
    'NWS 7-day forecast - Central Park',
    'National Weather Service',
    'https://api.weather.gov/points/40.7826,-73.9656',
    'JSON',
    'Semi-structured',
    's3://datalake-anajwala-gohil/raw/nws/forecast/',
    'Daily',
    'Forecast date',
    'Dana Reyes',
    NULL
  );
CREATE TABLE WeatherForecast (
  ForecastDate DATE NOT NULL COMMENT 'the night the low applies to',
  MinTempF DECIMAL(5, 1) NOT NULL COMMENT 'forecast overnight low',
  MaxTempF DECIMAL(5, 1) NULL COMMENT 'forecast daytime high of the same date',
  DataSourceID SMALLINT UNSIGNED NOT NULL,
  FetchedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ForecastDate),
  CONSTRAINT fk_forecast_source FOREIGN KEY (DataSourceID) REFERENCES DataSource (DataSourceID),
  CONSTRAINT chk_forecast_range CHECK (
    MinTempF BETWEEN -50 AND 130
    AND (
      MaxTempF IS NULL
      OR MaxTempF BETWEEN -50 AND 130
    )
  )
) ENGINE = InnoDB;
-- A night with a forecast low under 40 F is a cold snap
-- (heat complaints rise sharply below this temperature).
CREATE VIEW v_cold_snap AS
SELECT ForecastDate,
  MinTempF,
  MaxTempF,
  (MinTempF < 40) AS IsColdSnap,
  FetchedAt
FROM WeatherForecast;
-- 3. Privileges
-- technician job list
GRANT SELECT ON pm_ods.WorkOrderAssignment TO pm_technician;
GRANT SELECT ON pm_ods.Technician TO pm_technician;
-- forecast load
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.WeatherForecast TO pm_etl;
-- summary refresh after scoring
GRANT EXECUTE ON PROCEDURE pm_ods.sp_refresh_building_risk_summary TO pm_analyst;