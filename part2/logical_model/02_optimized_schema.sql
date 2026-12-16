-- =====================================================================
-- Property Maintenance EDA - Optimized LOGICAL schema (Part II, step 2)
-- Target: MySQL 8.4 (also runs on MySQL 8.0).
-- Scope: tables, primary/alternate/foreign keys and views only.
-- Physical design (CHECK constraints, triggers, indexes, roles) comes in the next part.
-- Change tags refer to the report: N# = normalization, H# = hybrid extension.
-- =====================================================================
DROP DATABASE IF EXISTS pm_ods;
CREATE DATABASE pm_ods CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE pm_ods;

-- ---------------------------------------------------------------------
-- Portfolio
-- ---------------------------------------------------------------------
CREATE TABLE Owner (
  OwnerID        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  OwnerName      VARCHAR(150) NOT NULL,
  OwnerType      ENUM('Individual','LLC','Co-op board','Condo board') NOT NULL,
  ContactEmail   VARCHAR(254) NOT NULL,
  ContactPhone   VARCHAR(20)  NOT NULL,
  MailingAddress VARCHAR(255) NOT NULL,
  PRIMARY KEY (OwnerID)
) ENGINE=InnoDB;

CREATE TABLE Staff (
  StaffID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  FirstName  VARCHAR(60)  NOT NULL,
  LastName   VARCHAR(60)  NOT NULL,
  StaffRole  ENUM('Coordinator','Property manager','Superintendent') NOT NULL,
  Email      VARCHAR(254) NOT NULL,
  Phone      VARCHAR(20)  NOT NULL,
  HireDate   DATE         NOT NULL,
  PRIMARY KEY (StaffID),
  UNIQUE KEY ak_staff_email (Email)
) ENGINE=InnoDB;

CREATE TABLE Building (
  BuildingID       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  BBL              CHAR(10)     NOT NULL COMMENT 'NYC borough-block-lot; join key to NYC open data (H5)',
  BIN              CHAR(7)      NOT NULL COMMENT 'NYC building identification number; join key (H5)',
  -- N3: Borough removed (determined by the first digit of BBL; see v_building_summary)
  OwnerID          INT UNSIGNED NOT NULL,
  SuperintendentID INT UNSIGNED NULL,
  BuildingName     VARCHAR(150) NULL,
  StreetAddress    VARCHAR(200) NOT NULL,
  ZipCode          CHAR(5)      NOT NULL,
  YearBuilt        SMALLINT UNSIGNED NOT NULL,
  NumFloors        TINYINT UNSIGNED  NOT NULL,
  -- N1: NumUnits removed (derived from Unit; see v_building_summary)
  HeatingFuel      ENUM('Gas','Oil #2','Oil #4','Dual fuel','Electric') NOT NULL,
  Latitude         DECIMAL(9,6) NOT NULL,
  Longitude        DECIMAL(9,6) NOT NULL,
  ManagedSince     DATE         NOT NULL,
  PRIMARY KEY (BuildingID),
  UNIQUE KEY ak_building_bbl (BBL),
  UNIQUE KEY ak_building_bin (BIN),
  CONSTRAINT fk_building_owner FOREIGN KEY (OwnerID) REFERENCES Owner (OwnerID),
  CONSTRAINT fk_building_super FOREIGN KEY (SuperintendentID) REFERENCES Staff (StaffID)
) ENGINE=InnoDB;

CREATE TABLE Unit (
  UnitID          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  BuildingID      INT UNSIGNED NOT NULL,
  UnitNumber      VARCHAR(10)  NOT NULL,
  Floor           TINYINT      NOT NULL,
  Bedrooms        TINYINT UNSIGNED NOT NULL,
  SquareFeet      SMALLINT UNSIGNED NULL,
  -- N2: RentRegulated moved to Lease (a fact of each lease period)
  OccupancyStatus ENUM('Occupied','Vacant','Under renovation') NOT NULL,
  PRIMARY KEY (UnitID),
  UNIQUE KEY ak_unit (BuildingID, UnitNumber),
  UNIQUE KEY uq_unit_building (UnitID, BuildingID),  -- N4: target of composite FKs
  CONSTRAINT fk_unit_building FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Tenancy
-- ---------------------------------------------------------------------
CREATE TABLE Tenant (
  TenantID           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  FirstName          VARCHAR(60)  NOT NULL,
  LastName           VARCHAR(60)  NOT NULL,
  Email              VARCHAR(254) NULL,
  Phone              VARCHAR(20)  NULL,
  PreferredLanguage  VARCHAR(30)  NOT NULL DEFAULT 'English',
  PortalUsername     VARCHAR(60)  NULL,
  VulnerableOccupant BOOLEAN      NOT NULL DEFAULT FALSE,
  PRIMARY KEY (TenantID),
  UNIQUE KEY ak_tenant_portal (PortalUsername)
) ENGINE=InnoDB;

CREATE TABLE Lease (
  LeaseID           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  UnitID            INT UNSIGNED NOT NULL,
  StartDate         DATE         NOT NULL,
  EndDate           DATE         NOT NULL,
  MonthlyRent       DECIMAL(10,2) NOT NULL,
  IsRentStabilized  BOOLEAN      NOT NULL,   -- N2 (replaces LeaseType + Unit.RentRegulated)
  LeaseStatus       ENUM('Active','Expired','Terminated') NOT NULL,
  PRIMARY KEY (LeaseID),
  CONSTRAINT fk_lease_unit FOREIGN KEY (UnitID) REFERENCES Unit (UnitID)
) ENGINE=InnoDB;

CREATE TABLE LeaseTenant (
  LeaseID    INT UNSIGNED NOT NULL,
  TenantID   INT UNSIGNED NOT NULL,
  TenantRole ENUM('Primary','Co-tenant','Occupant') NOT NULL,
  PRIMARY KEY (LeaseID, TenantID),
  CONSTRAINT fk_lt_lease  FOREIGN KEY (LeaseID)  REFERENCES Lease (LeaseID),
  CONSTRAINT fk_lt_tenant FOREIGN KEY (TenantID) REFERENCES Tenant (TenantID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Equipment
-- ---------------------------------------------------------------------
CREATE TABLE EquipmentType (
  EquipmentTypeID       SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  TypeName              VARCHAR(60) NOT NULL,
  SystemCategory        ENUM('Heat','Hot water','Both') NOT NULL,
  ExpectedLifeYears     TINYINT UNSIGNED NOT NULL,
  DefaultPMIntervalDays SMALLINT UNSIGNED NOT NULL,
  PRIMARY KEY (EquipmentTypeID),
  UNIQUE KEY ak_eqtype_name (TypeName)
) ENGINE=InnoDB;

CREATE TABLE Equipment (
  EquipmentID     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  BuildingID      INT UNSIGNED NOT NULL,
  UnitID          INT UNSIGNED NULL COMMENT 'NULL = building-wide equipment',
  EquipmentTypeID SMALLINT UNSIGNED NOT NULL,
  DOBDeviceNumber VARCHAR(20)  NULL COMMENT 'NYC DOB boiler device number; join key (H5)',
  Manufacturer    VARCHAR(80)  NULL,
  ModelNumber     VARCHAR(60)  NULL,
  SerialNumber    VARCHAR(60)  NULL,
  InstallDate     DATE         NOT NULL,
  WarrantyEndDate DATE         NULL,
  LocationDesc    VARCHAR(120) NULL,
  EquipmentStatus ENUM('Active','Out of service','Retired') NOT NULL DEFAULT 'Active',
  PRIMARY KEY (EquipmentID),
  UNIQUE KEY ak_equipment_dob (DOBDeviceNumber),
  UNIQUE KEY uq_equipment_building (EquipmentID, BuildingID),  -- N4
  CONSTRAINT fk_equipment_building FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  -- N4: an in-unit item must be in a unit of the same building
  CONSTRAINT fk_equipment_unit FOREIGN KEY (UnitID, BuildingID) REFERENCES Unit (UnitID, BuildingID),
  CONSTRAINT fk_equipment_type FOREIGN KEY (EquipmentTypeID) REFERENCES EquipmentType (EquipmentTypeID)
) ENGINE=InnoDB;

CREATE TABLE PMSchedule (
  PMScheduleID      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  EquipmentID       INT UNSIGNED NOT NULL,
  TaskName          VARCHAR(120) NOT NULL,
  IntervalDays      SMALLINT UNSIGNED NOT NULL,
  HeatSeasonOnly    BOOLEAN      NOT NULL DEFAULT FALSE,
  FirstDueDate      DATE         NOT NULL,
  LastCompletedDate DATE         NULL,
  -- N5: NextDueDate removed (derived from LastCompletedDate + IntervalDays; see v_pm_due)
  IsActive          BOOLEAN      NOT NULL DEFAULT TRUE,
  PRIMARY KEY (PMScheduleID),
  CONSTRAINT fk_pm_equipment FOREIGN KEY (EquipmentID) REFERENCES Equipment (EquipmentID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Vendors, technicians, parts, lookup
-- ---------------------------------------------------------------------
CREATE TABLE Vendor (
  VendorID        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  VendorName      VARCHAR(150) NOT NULL,
  Trade           ENUM('Boiler','Plumbing','HVAC','General') NOT NULL,
  Phone           VARCHAR(20)  NOT NULL,
  Email           VARCHAR(254) NULL,
  InsuranceExpiry DATE         NOT NULL,
  PRIMARY KEY (VendorID)
) ENGINE=InnoDB;

CREATE TABLE Technician (
  TechnicianID  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  VendorID      INT UNSIGNED NULL COMMENT 'NULL = in-house',
  FirstName     VARCHAR(60) NOT NULL,
  LastName      VARCHAR(60) NOT NULL,
  Trade         ENUM('Boiler','Plumbing','HVAC','General') NOT NULL,
  LicenseNumber VARCHAR(30) NULL,
  HourlyRate    DECIMAL(7,2) NOT NULL,
  Phone         VARCHAR(20) NOT NULL,
  IsActive      BOOLEAN     NOT NULL DEFAULT TRUE,
  PRIMARY KEY (TechnicianID),
  CONSTRAINT fk_tech_vendor FOREIGN KEY (VendorID) REFERENCES Vendor (VendorID)
) ENGINE=InnoDB;

CREATE TABLE Part (
  PartID          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  PartNumber      VARCHAR(40)  NOT NULL,
  PartDescription VARCHAR(200) NOT NULL,
  UnitCost        DECIMAL(10,2) NOT NULL,
  QtyOnHand       INT          NOT NULL DEFAULT 0,
  ReorderLevel    INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (PartID),
  UNIQUE KEY ak_part_number (PartNumber)
) ENGINE=InnoDB;

-- N6: controlled vocabulary for what failed (was free text) - consistent labels
CREATE TABLE FailureCode (
  FailureCode    VARCHAR(20)  NOT NULL,
  Description    VARCHAR(200) NOT NULL,
  SystemCategory ENUM('Heat','Hot water','Both') NOT NULL,
  PRIMARY KEY (FailureCode)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- H1: data catalog - every outside dataset that lands in the lake
-- ---------------------------------------------------------------------
CREATE TABLE DataSource (
  DataSourceID     SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  SourceName       VARCHAR(120) NOT NULL,
  Publisher        VARCHAR(120) NOT NULL,
  SourceURL        VARCHAR(500) NOT NULL,
  DataFormat       ENUM('CSV','JSON','Parquet','PDF','Image','Text') NOT NULL,
  StructureType    ENUM('Structured','Semi-structured','Unstructured') NOT NULL,
  LakePath         VARCHAR(500) NOT NULL COMMENT 'e.g. s3://<bucket>/raw/nyc_open_data/hpd_violations/',
  RefreshFrequency ENUM('Real time','Hourly','Daily','Weekly','Monthly','One time') NOT NULL,
  JoinKey          VARCHAR(60)  NULL COMMENT 'column that links it to the ODS, e.g. BBL',
  DataOwner        VARCHAR(120) NULL COMMENT 'person accountable for the dataset',
  LastLoadedAt     DATETIME     NULL,
  PRIMARY KEY (DataSourceID),
  UNIQUE KEY ak_datasource_name (SourceName)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Compliance
-- ---------------------------------------------------------------------
CREATE TABLE CityViolation (
  ViolationID          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Agency               ENUM('HPD','DOB') NOT NULL,
  ExternalViolationID  VARCHAR(30)  NOT NULL,
  BuildingID           INT UNSIGNED NOT NULL,
  UnitID               INT UNSIGNED NULL,
  ViolationClass       ENUM('A','B','C') NOT NULL,
  ViolationDescription TEXT         NOT NULL,
  InspectionDate       DATE         NOT NULL,
  CorrectByDate        DATE         NULL,
  ViolationStatus      ENUM('Open','Certified','Closed') NOT NULL,
  DataSourceID         SMALLINT UNSIGNED NOT NULL,                             -- H1 lineage
  LoadedAt             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,      -- H1 lineage
  PRIMARY KEY (ViolationID),
  UNIQUE KEY ak_violation_ext (Agency, ExternalViolationID),
  CONSTRAINT fk_violation_building FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_violation_unit FOREIGN KEY (UnitID, BuildingID) REFERENCES Unit (UnitID, BuildingID),  -- N4
  CONSTRAINT fk_violation_source FOREIGN KEY (DataSourceID) REFERENCES DataSource (DataSourceID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Analytics
-- ---------------------------------------------------------------------
CREATE TABLE PredictionModel (
  ModelID         SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ModelName       VARCHAR(80)  NOT NULL,
  ModelVersion    VARCHAR(20)  NOT NULL,
  Algorithm       VARCHAR(60)  NOT NULL,
  TrainedThrough  DATE         NOT NULL,
  RiskThreshold   DECIMAL(5,4) NOT NULL,
  IsActive        BOOLEAN      NOT NULL DEFAULT FALSE,
  PRIMARY KEY (ModelID),
  UNIQUE KEY ak_model (ModelName, ModelVersion)
) ENGINE=InnoDB;

CREATE TABLE RiskScore (
  RiskScoreID        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  BuildingID         INT UNSIGNED NOT NULL,
  ModelID            SMALLINT UNSIGNED NOT NULL,
  ScoreDate          DATE         NOT NULL,
  HorizonDays        TINYINT UNSIGNED NOT NULL,
  FailureProbability DECIMAL(5,4) NOT NULL,
  -- N7: RiskLevel removed (derived by comparing with the model threshold; see v_flagged_buildings)
  ForecastMinTempF   DECIMAL(5,1) NULL,
  FeatureSnapshot    JSON         NULL COMMENT 'H4: inputs used, incl. lake features (weather, 311, sensors)',
  Explanation        JSON         NULL COMMENT 'H4: top factors behind the score',
  PRIMARY KEY (RiskScoreID),
  UNIQUE KEY ak_riskscore (BuildingID, ModelID, ScoreDate),
  CONSTRAINT fk_risk_building FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_risk_model FOREIGN KEY (ModelID) REFERENCES PredictionModel (ModelID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Maintenance
-- ---------------------------------------------------------------------
CREATE TABLE WorkOrder (
  WorkOrderID      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  BuildingID       INT UNSIGNED NOT NULL,
  UnitID           INT UNSIGNED NULL,
  EquipmentID      INT UNSIGNED NULL,
  Origin           ENUM('Repair request','Preventive','Predictive','Violation') NOT NULL,
  PMScheduleID     INT UNSIGNED NULL,
  ViolationID      INT UNSIGNED NULL,
  RiskScoreID      INT UNSIGNED NULL,
  CreatedByStaffID INT UNSIGNED NOT NULL,
  WorkType         ENUM('Corrective','Preventive','Inspection') NOT NULL,
  Priority         ENUM('Emergency','High','Normal','Low') NOT NULL,
  WOStatus         ENUM('Open','Scheduled','In progress','On hold','Completed','Cancelled') NOT NULL DEFAULT 'Open',
  ProblemSummary   VARCHAR(255) NOT NULL,
  FailureCode      VARCHAR(20)  NULL,                                         -- N6
  CreatedAt        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ScheduledFor     DATETIME     NULL,
  CompletedAt      DATETIME     NULL,
  ResolutionNotes  TEXT         NULL,
  PRIMARY KEY (WorkOrderID),
  CONSTRAINT fk_wo_building  FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_wo_unit      FOREIGN KEY (UnitID, BuildingID) REFERENCES Unit (UnitID, BuildingID),            -- N4
  CONSTRAINT fk_wo_equipment FOREIGN KEY (EquipmentID, BuildingID) REFERENCES Equipment (EquipmentID, BuildingID), -- N4
  CONSTRAINT fk_wo_pm        FOREIGN KEY (PMScheduleID) REFERENCES PMSchedule (PMScheduleID),
  CONSTRAINT fk_wo_violation FOREIGN KEY (ViolationID) REFERENCES CityViolation (ViolationID),
  CONSTRAINT fk_wo_risk      FOREIGN KEY (RiskScoreID) REFERENCES RiskScore (RiskScoreID),
  CONSTRAINT fk_wo_staff     FOREIGN KEY (CreatedByStaffID) REFERENCES Staff (StaffID),
  CONSTRAINT fk_wo_failure   FOREIGN KEY (FailureCode) REFERENCES FailureCode (FailureCode)
) ENGINE=InnoDB;

CREATE TABLE RepairRequest (
  RequestID     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  UnitID        INT UNSIGNED NOT NULL,
  TenantID      INT UNSIGNED NULL COMMENT 'NULL = reported by staff',
  WorkOrderID   INT UNSIGNED NULL,
  Channel       ENUM('Portal','Phone','Email','Staff') NOT NULL,
  Category      ENUM('No heat','No hot water','Low heat','Leak','Other') NOT NULL,
  Description   TEXT         NOT NULL COMMENT 'tenant''s own words - unstructured text',
  Urgency       ENUM('Emergency','Urgent','Routine') NOT NULL,
  SubmittedAt   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  -- N8: 'Linked' removed - a request is linked when WorkOrderID IS NOT NULL
  RequestStatus ENUM('Open','Duplicate','Closed') NOT NULL DEFAULT 'Open',
  PRIMARY KEY (RequestID),
  CONSTRAINT fk_rr_unit   FOREIGN KEY (UnitID) REFERENCES Unit (UnitID),
  CONSTRAINT fk_rr_tenant FOREIGN KEY (TenantID) REFERENCES Tenant (TenantID),
  CONSTRAINT fk_rr_wo     FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID)
) ENGINE=InnoDB;

CREATE TABLE WorkOrderAssignment (
  WorkOrderID    INT UNSIGNED NOT NULL,
  TechnicianID   INT UNSIGNED NOT NULL,
  AssignmentRole ENUM('Lead','Helper') NOT NULL,
  AssignedAt     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  HoursWorked    DECIMAL(5,2) NOT NULL DEFAULT 0,
  PRIMARY KEY (WorkOrderID, TechnicianID),
  CONSTRAINT fk_woa_wo   FOREIGN KEY (WorkOrderID)  REFERENCES WorkOrder (WorkOrderID),
  CONSTRAINT fk_woa_tech FOREIGN KEY (TechnicianID) REFERENCES Technician (TechnicianID)
) ENGINE=InnoDB;

CREATE TABLE WorkOrderPart (
  WorkOrderID   INT UNSIGNED NOT NULL,
  PartID        INT UNSIGNED NOT NULL,
  Quantity      SMALLINT UNSIGNED NOT NULL,
  UnitCostAtUse DECIMAL(10,2) NOT NULL COMMENT 'price when used; differs from Part.UnitCost over time',
  PRIMARY KEY (WorkOrderID, PartID),
  CONSTRAINT fk_wop_wo   FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID),
  CONSTRAINT fk_wop_part FOREIGN KEY (PartID)      REFERENCES Part (PartID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- H3: sensors - device registry here, readings (time series) in the lake
-- ---------------------------------------------------------------------
CREATE TABLE SensorDevice (
  SensorID      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  EquipmentID   INT UNSIGNED NOT NULL,
  Measure       ENUM('Supply water temp','Return water temp','Boiler pressure',
                     'Flue gas temp','Hot water temp','Apartment air temp') NOT NULL,
  UnitOfMeasure ENUM('F','psi') NOT NULL,
  LakePath      VARCHAR(500) NOT NULL COMMENT 'folder of this sensor''s readings in the lake',
  DataSourceID  SMALLINT UNSIGNED NOT NULL,
  InstalledAt   DATE         NOT NULL,
  IsActive      BOOLEAN      NOT NULL DEFAULT TRUE,
  PRIMARY KEY (SensorID),
  CONSTRAINT fk_sensor_equipment FOREIGN KEY (EquipmentID) REFERENCES Equipment (EquipmentID),
  CONSTRAINT fk_sensor_source FOREIGN KEY (DataSourceID) REFERENCES DataSource (DataSourceID)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- H2: documents - photos, inspection PDFs, invoices stored in the lake;
--     metadata and link here; each document belongs to exactly one parent row
-- ---------------------------------------------------------------------
CREATE TABLE Document (
  DocumentID    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  DocType       ENUM('Photo','Inspection report','Invoice','Manual','Tenant attachment') NOT NULL,
  StorageURI    VARCHAR(500) NOT NULL,
  ContentType   VARCHAR(100) NOT NULL COMMENT 'MIME type, e.g. application/pdf',
  SizeBytes     BIGINT UNSIGNED NOT NULL,
  Sha256        CHAR(64)     NOT NULL COMMENT 'fingerprint of the file in the lake',
  WorkOrderID   INT UNSIGNED NULL,
  EquipmentID   INT UNSIGNED NULL,
  RequestID     INT UNSIGNED NULL,
  ViolationID   INT UNSIGNED NULL,
  Metadata      JSON         NULL COMMENT 'EXIF, page count, extracted text summary, tags',
  UploadedAt    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (DocumentID),
  UNIQUE KEY ak_document_uri (StorageURI),
  CONSTRAINT fk_doc_wo        FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID),
  CONSTRAINT fk_doc_equipment FOREIGN KEY (EquipmentID) REFERENCES Equipment (EquipmentID),
  CONSTRAINT fk_doc_request   FOREIGN KEY (RequestID)   REFERENCES RepairRequest (RequestID),
  CONSTRAINT fk_doc_violation FOREIGN KEY (ViolationID) REFERENCES CityViolation (ViolationID)
) ENGINE=InnoDB;

-- =====================================================================
-- Views that replace the removed derived attributes and feed analytics
-- =====================================================================

-- N1, N2, N3: unit count, rent-stabilized units and borough per building
CREATE VIEW v_building_summary AS
SELECT b.BuildingID, b.BBL,
       ELT(CAST(LEFT(b.BBL, 1) AS UNSIGNED),
           'Manhattan','Bronx','Brooklyn','Queens','Staten Island') AS Borough,
       b.StreetAddress,
       COUNT(u.UnitID) AS NumUnits,
       SUM(EXISTS (SELECT 1 FROM Lease l WHERE l.UnitID = u.UnitID
                    AND l.LeaseStatus = 'Active' AND l.IsRentStabilized)) AS RentStabilizedUnits
FROM Building b LEFT JOIN Unit u ON u.BuildingID = b.BuildingID
GROUP BY b.BuildingID, b.BBL, b.StreetAddress;

-- N5: next due date of each preventive task
CREATE VIEW v_pm_due AS
SELECT p.PMScheduleID, p.EquipmentID, p.TaskName, p.IntervalDays, p.LastCompletedDate,
       IF(p.LastCompletedDate IS NULL, p.FirstDueDate,
          p.LastCompletedDate + INTERVAL p.IntervalDays DAY) AS NextDueDate
FROM PMSchedule p
WHERE p.IsActive;

-- N7: buildings flagged by the active model (replaces stored RiskLevel)
CREATE VIEW v_flagged_buildings AS
SELECT r.RiskScoreID, r.BuildingID, b.StreetAddress, r.ScoreDate,
       r.FailureProbability, m.RiskThreshold,
       CASE WHEN r.FailureProbability >= m.RiskThreshold THEN 'High'
            WHEN r.FailureProbability >= m.RiskThreshold / 2 THEN 'Medium'
            ELSE 'Low' END AS RiskLevel
FROM RiskScore r
JOIN PredictionModel m ON m.ModelID = r.ModelID AND m.IsActive
JOIN Building b ON b.BuildingID = r.BuildingID;
