-- Part III - physical design for pm_ods (MySQL 8.4 on Amazon RDS)
-- Runs on top of the Part II schema. Contents: indexes, a summary table with
-- a nightly refresh, CHECK constraints, one trigger, and roles/users.
USE pm_ods;
-- 1. Indexes (P1 - P5)
-- P1 coordinator work queue: filter on status, sort on priority then age
CREATE INDEX ix_wo_status_priority_created ON WorkOrder (WOStatus, Priority, CreatedAt);
-- P2 work-order history of a building, newest first.
-- This composite index starts with BuildingID, so it can also back the foreign
-- key fk_wo_building.
CREATE INDEX ix_wo_building_created ON WorkOrder (BuildingID, CreatedAt);
-- P3 nightly list of flagged buildings: all scores of one date for a model.
-- FailureProbability is included so the threshold test and the sort are read
-- from the index.
CREATE INDEX ix_riskscore_date_model_prob ON RiskScore (ScoreDate, ModelID, FailureProbability);
-- P4 open violations by class, grouped by building (covering index)
CREATE INDEX ix_violation_status_class_bldg ON CityViolation (ViolationStatus, ViolationClass, BuildingID);
-- P5 triage list of open requests, oldest first
CREATE INDEX ix_rr_status_submitted ON RepairRequest (RequestStatus, SubmittedAt);
-- 2. SELECTIVE MATERIALIZATION 
DROP TABLE IF EXISTS BuildingRiskSummary;
CREATE TABLE BuildingRiskSummary (
  BuildingID INT UNSIGNED NOT NULL,
  StreetAddress VARCHAR(200) NOT NULL,
  LatestScoreDate DATE NULL,
  FailureProbability DECIMAL(5, 4) NULL,
  RiskLevel ENUM('High', 'Medium', 'Low') NULL,
  OpenWorkOrders INT UNSIGNED NOT NULL,
  OpenClassCViolations INT UNSIGNED NOT NULL,
  OpenRepairRequests INT UNSIGNED NOT NULL,
  RefreshedAt DATETIME NOT NULL,
  PRIMARY KEY (BuildingID),
  KEY ix_brs_prob (FailureProbability),
  CONSTRAINT fk_brs_building FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID)
) ENGINE = InnoDB COMMENT = 'P6: materialized copy of the portfolio dashboard, rebuilt nightly';
DROP PROCEDURE IF EXISTS sp_refresh_building_risk_summary;
DELIMITER $$
CREATE PROCEDURE sp_refresh_building_risk_summary() BEGIN
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;
RESIGNAL;
END;
START TRANSACTION;
DELETE FROM BuildingRiskSummary
WHERE BuildingID > 0;
-- WHERE on the key keeps Workbench safe-update mode happy
INSERT INTO BuildingRiskSummary (
    BuildingID,
    StreetAddress,
    LatestScoreDate,
    FailureProbability,
    RiskLevel,
    OpenWorkOrders,
    OpenClassCViolations,
    OpenRepairRequests,
    RefreshedAt
  )
SELECT b.BuildingID,
  b.StreetAddress,
  lr.ScoreDate,
  lr.FailureProbability,
  CASE
    WHEN lr.FailureProbability IS NULL THEN NULL
    WHEN lr.FailureProbability >= lr.RiskThreshold THEN 'High'
    WHEN lr.FailureProbability >= lr.RiskThreshold / 2 THEN 'Medium'
    ELSE 'Low'
  END,
  COALESCE(wo.n, 0),
  COALESCE(cv.n, 0),
  COALESCE(rr.n, 0),
  NOW()
FROM Building b
  LEFT JOIN (
    SELECT r.BuildingID,
      r.ScoreDate,
      r.FailureProbability,
      m.RiskThreshold
    FROM RiskScore r
      JOIN PredictionModel m ON m.ModelID = r.ModelID
      AND m.IsActive
      JOIN (
        SELECT r2.BuildingID,
          MAX(r2.ScoreDate) AS ScoreDate
        FROM RiskScore r2
          JOIN PredictionModel m2 ON m2.ModelID = r2.ModelID
          AND m2.IsActive
        GROUP BY r2.BuildingID
      ) last ON last.BuildingID = r.BuildingID
      AND last.ScoreDate = r.ScoreDate
  ) lr ON lr.BuildingID = b.BuildingID
  LEFT JOIN (
    SELECT BuildingID,
      COUNT(*) AS n
    FROM WorkOrder
    WHERE WOStatus IN ('Open', 'Scheduled', 'In progress')
    GROUP BY BuildingID
  ) wo ON wo.BuildingID = b.BuildingID
  LEFT JOIN (
    SELECT BuildingID,
      COUNT(*) AS n
    FROM CityViolation
    WHERE ViolationStatus = 'Open'
      AND ViolationClass = 'C'
    GROUP BY BuildingID
  ) cv ON cv.BuildingID = b.BuildingID
  LEFT JOIN (
    SELECT u.BuildingID,
      COUNT(*) AS n
    FROM RepairRequest r
      JOIN Unit u ON u.UnitID = r.UnitID
    WHERE r.RequestStatus = 'Open'
    GROUP BY u.BuildingID
  ) rr ON rr.BuildingID = b.BuildingID;
COMMIT;
END$$
DELIMITER ;
-- Nightly refresh at 02:30 (after the ML scoring job). Needs event_scheduler = ON.
DROP EVENT IF EXISTS ev_nightly_refresh_building_risk;
CREATE EVENT ev_nightly_refresh_building_risk ON SCHEDULE EVERY 1 DAY STARTS (
  CURRENT_DATE + INTERVAL 1 DAY + INTERVAL 150 MINUTE
) COMMENT 'P6: rebuild BuildingRiskSummary every night' DO CALL sp_refresh_building_risk_summary();
CALL sp_refresh_building_risk_summary();
-- 3. CHECK CONSTRAINTS (C1-C6) 
-- C1 NYC identifiers have the right format (BBL: borough 1-5 + 9 digits, BIN: borough + 6 digits)
ALTER TABLE Building
ADD CONSTRAINT chk_building_bbl CHECK (BBL REGEXP '^[1-5][0-9]{9}$'),
  ADD CONSTRAINT chk_building_bin CHECK (BIN REGEXP '^[1-5][0-9]{6}$'),
  ADD CONSTRAINT chk_building_year CHECK (
    YearBuilt BETWEEN 1800 AND 2100
  );
-- C2 dates and amounts that must be consistent
ALTER TABLE Lease
ADD CONSTRAINT chk_lease_dates CHECK (EndDate > StartDate),
  ADD CONSTRAINT chk_lease_rent CHECK (MonthlyRent > 0);
ALTER TABLE Equipment
ADD CONSTRAINT chk_equipment_warranty CHECK (
    WarrantyEndDate IS NULL
    OR WarrantyEndDate >= InstallDate
  );
ALTER TABLE PMSchedule
ADD CONSTRAINT chk_pm_interval CHECK (IntervalDays > 0);
ALTER TABLE CityViolation
ADD CONSTRAINT chk_violation_dates CHECK (
    CorrectByDate IS NULL
    OR CorrectByDate >= InspectionDate
  );
ALTER TABLE Part
ADD CONSTRAINT chk_part_amounts CHECK (
    UnitCost >= 0
    AND QtyOnHand >= 0
    AND ReorderLevel >= 0
  );
ALTER TABLE Technician
ADD CONSTRAINT chk_tech_rate CHECK (HourlyRate > 0);
ALTER TABLE WorkOrderPart
ADD CONSTRAINT chk_wop_amounts CHECK (
    Quantity > 0
    AND UnitCostAtUse >= 0
  );
ALTER TABLE WorkOrderAssignment
ADD CONSTRAINT chk_woa_hours CHECK (HoursWorked >= 0);
-- C3 probabilities and thresholds are between 0 and 1
ALTER TABLE PredictionModel
ADD CONSTRAINT chk_model_threshold CHECK (
    RiskThreshold BETWEEN 0 AND 1
  );
ALTER TABLE RiskScore
ADD CONSTRAINT chk_risk_probability CHECK (
    FailureProbability BETWEEN 0 AND 1
  ),
  ADD CONSTRAINT chk_risk_horizon CHECK (HorizonDays > 0);
-- C4 a work order's origin matches the row that started it
--    (Preventive -> PMScheduleID, Violation -> ViolationID, Predictive -> RiskScoreID)
ALTER TABLE WorkOrder
ADD CONSTRAINT chk_wo_origin CHECK (
    (Origin = 'Preventive') = (PMScheduleID IS NOT NULL)
    AND (Origin = 'Violation') = (ViolationID IS NOT NULL)
    AND (Origin = 'Predictive') = (RiskScoreID IS NOT NULL)
  );
-- C5 a work order has a completion time exactly when it is completed, and not before it was created
ALTER TABLE WorkOrder
ADD CONSTRAINT chk_wo_completed CHECK (
    (WOStatus = 'Completed') = (CompletedAt IS NOT NULL)
    AND (
      CompletedAt IS NULL
      OR CompletedAt >= CreatedAt
    )
  );
-- C6 each document belongs to exactly one parent row 
--    and its fingerprint is a valid SHA-256 hex string
ALTER TABLE Document
ADD CONSTRAINT chk_document_one_parent CHECK (
    (WorkOrderID IS NOT NULL) + (EquipmentID IS NOT NULL) + (RequestID IS NOT NULL) + (ViolationID IS NOT NULL) = 1
  ),
  ADD CONSTRAINT chk_document_sha256 CHECK (Sha256 REGEXP '^[0-9a-f]{64}$');
-- 4. TRIGGER
--    When a work order is completed: (a) if it came from a preventive task,
--    record the completion date on the task, so v_pm_due moves the next due
--    date forward; (b) close the tenant requests that were grouped under it.
DROP TRIGGER IF EXISTS trg_workorder_completed;
DELIMITER $$
CREATE TRIGGER trg_workorder_completed
AFTER
UPDATE ON WorkOrder FOR EACH ROW BEGIN IF NEW.WOStatus = 'Completed'
  AND OLD.WOStatus <> 'Completed' THEN IF NEW.PMScheduleID IS NOT NULL THEN
UPDATE PMSchedule
SET LastCompletedDate = DATE(NEW.CompletedAt)
WHERE PMScheduleID = NEW.PMScheduleID;
END IF;
UPDATE RepairRequest
SET RequestStatus = 'Closed'
WHERE WorkOrderID = NEW.WorkOrderID
  AND RequestStatus = 'Open';
END IF;
END$$
DELIMITER ;
-- 5. ROLES AND USERS - least privilege per job
--    Tenant personal data (names, contacts, the vulnerable-occupant flag) is
--    only visible to coordinators. The ML job and the ETL loader never see it.
DROP ROLE IF EXISTS pm_coordinator,
pm_technician,
pm_analyst,
pm_etl;
CREATE ROLE pm_coordinator,
pm_technician,
pm_analyst,
pm_etl;
-- Coordinator: reads everything, runs the maintenance workflow
GRANT SELECT ON pm_ods.* TO pm_coordinator;
GRANT INSERT,
  UPDATE ON pm_ods.WorkOrder TO pm_coordinator;
GRANT INSERT,
  UPDATE ON pm_ods.WorkOrderAssignment TO pm_coordinator;
GRANT INSERT,
  UPDATE ON pm_ods.RepairRequest TO pm_coordinator;
GRANT INSERT,
  UPDATE ON pm_ods.PMSchedule TO pm_coordinator;
GRANT EXECUTE ON PROCEDURE pm_ods.sp_refresh_building_risk_summary TO pm_coordinator;
-- Technician: sees the job, the equipment and the documents; can only change
-- the result columns of a work order and record parts and documents
GRANT SELECT ON pm_ods.WorkOrder TO pm_technician;
GRANT SELECT ON pm_ods.Building TO pm_technician;
GRANT SELECT ON pm_ods.Unit TO pm_technician;
GRANT SELECT ON pm_ods.Equipment TO pm_technician;
GRANT SELECT ON pm_ods.FailureCode TO pm_technician;
GRANT SELECT ON pm_ods.Part TO pm_technician;
GRANT SELECT,
  INSERT ON pm_ods.WorkOrderPart TO pm_technician;
GRANT SELECT,
  INSERT ON pm_ods.Document TO pm_technician;
GRANT UPDATE (
    WOStatus,
    CompletedAt,
    FailureCode,
    ResolutionNotes
  ) ON pm_ods.WorkOrder TO pm_technician;
-- Analyst / ML job: reads the non-personal tables and writes models and scores
GRANT SELECT ON pm_ods.Building TO pm_analyst;
GRANT SELECT ON pm_ods.Unit TO pm_analyst;
GRANT SELECT ON pm_ods.Equipment TO pm_analyst;
GRANT SELECT ON pm_ods.EquipmentType TO pm_analyst;
GRANT SELECT ON pm_ods.WorkOrder TO pm_analyst;
GRANT SELECT ON pm_ods.CityViolation TO pm_analyst;
GRANT SELECT ON pm_ods.DataSource TO pm_analyst;
GRANT SELECT ON pm_ods.SensorDevice TO pm_analyst;
GRANT SELECT ON pm_ods.v_building_summary TO pm_analyst;
GRANT SELECT ON pm_ods.v_flagged_buildings TO pm_analyst;
GRANT SELECT ON pm_ods.BuildingRiskSummary TO pm_analyst;
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.PredictionModel TO pm_analyst;
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.RiskScore TO pm_analyst;
-- ETL loader: lands outside data (violations, catalog, sensors, documents)
GRANT SELECT ON pm_ods.Building TO pm_etl;
GRANT SELECT ON pm_ods.Unit TO pm_etl;
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.CityViolation TO pm_etl;
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.DataSource TO pm_etl;
GRANT SELECT,
  INSERT,
  UPDATE ON pm_ods.SensorDevice TO pm_etl;
GRANT SELECT,
  INSERT ON pm_ods.Document TO pm_etl;
-- One login per person or job, each with its role active by default
DROP USER IF EXISTS 'dreyes' @'%',
'twalsh' @'%',
'ml_job' @'%',
'etl_loader' @'%';
CREATE USER 'dreyes' @'%' IDENTIFIED BY 'Coord#ChangeMe1';
CREATE USER 'twalsh' @'%' IDENTIFIED BY 'Tech#ChangeMe1';
CREATE USER 'ml_job' @'%' IDENTIFIED BY 'Ml#ChangeMe1';
CREATE USER 'etl_loader' @'%' IDENTIFIED BY 'Etl#ChangeMe1';
GRANT pm_coordinator TO 'dreyes' @'%';
GRANT pm_technician TO 'twalsh' @'%';
GRANT pm_analyst TO 'ml_job' @'%';
GRANT pm_etl TO 'etl_loader' @'%';
SET DEFAULT ROLE ALL TO 'dreyes' @'%',
  'twalsh' @'%',
  'ml_job' @'%',
  'etl_loader' @'%';
-- 6. RESULT: 
SELECT TABLE_NAME,
  INDEX_NAME,
  GROUP_CONCAT(
    COLUMN_NAME
    ORDER BY SEQ_IN_INDEX
  ) AS columns_in_index
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'pm_ods'
  AND INDEX_NAME LIKE 'ix\_%'
GROUP BY TABLE_NAME,
  INDEX_NAME
ORDER BY TABLE_NAME,
  INDEX_NAME;
SELECT TABLE_NAME,
  CONSTRAINT_NAME
FROM information_schema.TABLE_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'pm_ods'
  AND CONSTRAINT_TYPE = 'CHECK'
ORDER BY TABLE_NAME,
  CONSTRAINT_NAME;
SELECT 'TRIGGER' AS object_type,
  TRIGGER_NAME AS object_name
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'pm_ods'
UNION ALL
SELECT 'PROCEDURE',
  ROUTINE_NAME
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'pm_ods'
UNION ALL
SELECT 'EVENT',
  EVENT_NAME
FROM information_schema.EVENTS
WHERE EVENT_SCHEMA = 'pm_ods';