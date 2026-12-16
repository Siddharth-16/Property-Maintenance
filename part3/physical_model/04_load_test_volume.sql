-- Part III - test data for the physical design
-- Adds a 2,000-building portfolio (about 480k rows in total) so we can compare
-- query plans before and after indexing. 
USE pm_ods;
SET SESSION cte_max_recursion_depth = 100000;
-- Helper number table 1..40000 (dropped at the end)
DROP TABLE IF EXISTS tmp_seq;
CREATE TABLE tmp_seq (n INT UNSIGNED NOT NULL PRIMARY KEY) ENGINE = InnoDB;
INSERT INTO tmp_seq (n) WITH RECURSIVE s (n) AS (
          SELECT 1
          UNION ALL
          SELECT n + 1
          FROM s
          WHERE n < 40000
     )
SELECT n
FROM s;
-- Buildings (b = 1..2000). Bronx-style BBL '2' + block + lot, BIN '2' + 6 digits
INSERT INTO Building (
          BBL,
          BIN,
          OwnerID,
          SuperintendentID,
          BuildingName,
          StreetAddress,
          ZipCode,
          YearBuilt,
          NumFloors,
          HeatingFuel,
          Latitude,
          Longitude,
          ManagedSince
     )
SELECT CONCAT('2', LPAD(n, 5, '0'), '0001'),
     CONCAT('2', LPAD(n, 6, '0')),
     1 + (n % 2),
     NULL,
     CONCAT('LOAD TEST building ', n),
     CONCAT(100 + n, ' Test Ave'),
     CONCAT('104', LPAD(n % 75, 2, '0')),
     1900 + (n * 7) % 115,
     3 + (n % 15),
     ELT(
          1 + (n % 5),
          'Gas',
          'Oil #2',
          'Oil #4',
          'Dual fuel',
          'Electric'
     ),
     40.800000 + (n % 100) / 1000,
     -73.900000 + (n % 100) / 1000,
     DATE('2015-01-01') + INTERVAL (n % 3000) DAY
FROM tmp_seq
WHERE n <= 2000
ORDER BY n;
SET @b0 := (
          SELECT MIN(BuildingID)
          FROM Building
          WHERE BuildingName LIKE 'LOAD TEST%'
     );
-- Units: 10 per building, numbered U01..U10
INSERT INTO Unit (
          BuildingID,
          UnitNumber,
          Floor,
          Bedrooms,
          SquareFeet,
          OccupancyStatus
     )
SELECT @b0 + b.n - 1,
     CONCAT('U', LPAD(k.n, 2, '0')),
     1 + (k.n - 1) DIV 2,
     1 + (k.n % 3),
     550 + 50 * (k.n % 8),
     IF(k.n = 10, 'Vacant', 'Occupied')
FROM tmp_seq b
     JOIN tmp_seq k ON k.n <= 10
WHERE b.n <= 2000
ORDER BY b.n,
     k.n;
SET @u0 := (
          SELECT MIN(UnitID)
          FROM Unit
          WHERE BuildingID = @b0
     );
-- One lease per unit (active), about 60% rent-stabilized
INSERT INTO Lease (
          UnitID,
          StartDate,
          EndDate,
          MonthlyRent,
          IsRentStabilized,
          LeaseStatus
     )
SELECT u.UnitID,
     DATE('2025-01-01') + INTERVAL (u.UnitID % 600) DAY,
     DATE('2025-01-01') + INTERVAL (u.UnitID % 600) DAY + INTERVAL 2 YEAR,
     1200 + (u.UnitID % 20) * 75,
     (u.UnitID % 5) < 3,
     'Active'
FROM Unit u
WHERE u.BuildingID >= @b0;
-- One boiler per building and its annual PM task
INSERT INTO Equipment (
          BuildingID,
          UnitID,
          EquipmentTypeID,
          DOBDeviceNumber,
          Manufacturer,
          ModelNumber,
          SerialNumber,
          InstallDate,
          WarrantyEndDate,
          LocationDesc
     )
SELECT @b0 + n - 1,
     NULL,
     1,
     CONCAT('2B', LPAD(n, 6, '0')),
     'LOAD TEST',
     'LT-1',
     CONCAT('LT-', n),
     DATE('1985-01-01') + INTERVAL (n * 13 % 13000) DAY,
     NULL,
     'Cellar'
FROM tmp_seq
WHERE n <= 2000
ORDER BY n;
INSERT INTO PMSchedule (
          EquipmentID,
          TaskName,
          IntervalDays,
          HeatSeasonOnly,
          FirstDueDate,
          LastCompletedDate
     )
SELECT e.EquipmentID,
     'LOAD TEST annual boiler service',
     365,
     FALSE,
     '2020-09-01',
     DATE('2025-09-01') + INTERVAL (e.EquipmentID % 400) DAY
FROM Equipment e
WHERE e.Manufacturer = 'LOAD TEST';
-- City violations: 10,000 (about 30% open, mix of classes A/B/C)
INSERT INTO CityViolation (
          Agency,
          ExternalViolationID,
          BuildingID,
          UnitID,
          ViolationClass,
          ViolationDescription,
          InspectionDate,
          CorrectByDate,
          ViolationStatus,
          DataSourceID
     )
SELECT 'HPD',
     CONCAT('LT', n),
     @b0 + (n % 2000),
     NULL,
     ELT(1 + (n % 3), 'A', 'B', 'C'),
     'LOAD TEST violation',
     DATE('2025-01-01') + INTERVAL (n % 690) DAY,
     DATE('2025-01-01') + INTERVAL (n % 690) DAY + INTERVAL 30 DAY,
     IF(
          n % 10 < 3,
          'Open',
          IF(n % 10 < 6, 'Certified', 'Closed')
     ),
     1
FROM tmp_seq
WHERE n <= 10000;
-- Work orders: 20,000 over two years (w = 1..20000), about 8% still open
INSERT INTO WorkOrder (
          BuildingID,
          UnitID,
          EquipmentID,
          Origin,
          CreatedByStaffID,
          WorkType,
          Priority,
          WOStatus,
          ProblemSummary,
          CreatedAt,
          ScheduledFor,
          CompletedAt
     )
SELECT @b0 + (n % 2000),
     NULL,
     NULL,
     'Repair request',
     1,
     'Corrective',
     ELT(
          1 + (n % 4),
          'Emergency',
          'High',
          'Normal',
          'Low'
     ),
     CASE
          WHEN n % 100 < 3 THEN 'Open'
          WHEN n % 100 < 6 THEN 'Scheduled'
          WHEN n % 100 < 8 THEN 'In progress'
          ELSE 'Completed'
     END,
     CONCAT('LOAD TEST work order ', n),
     TIMESTAMP('2024-12-01 08:00:00') + INTERVAL (n * 52) MINUTE,
     NULL,
     IF(
          n % 100 < 8,
          NULL,
          TIMESTAMP('2024-12-01 08:00:00') + INTERVAL (n * 52) MINUTE + INTERVAL (2 + n % 70) HOUR
     )
FROM tmp_seq
WHERE n <= 20000
ORDER BY n;
SET @wo0 := (
          SELECT MIN(WorkOrderID)
          FROM WorkOrder
          WHERE ProblemSummary LIKE 'LOAD TEST%'
     );
-- Repair requests: 40,000; unit is in the same building as its work order.
-- About 25% are still open and not linked to any work order.
INSERT INTO RepairRequest (
          UnitID,
          TenantID,
          WorkOrderID,
          Channel,
          Category,
          Description,
          Urgency,
          SubmittedAt,
          RequestStatus
     )
SELECT @u0 + (((w.w % 2000)) * 10) + (n % 10),
     NULL,
     IF(n % 4 = 0, NULL, @wo0 + w.w - 1),
     ELT(1 + (n % 4), 'Portal', 'Phone', 'Email', 'Staff'),
     ELT(
          1 + (n % 5),
          'No heat',
          'No hot water',
          'Low heat',
          'Leak',
          'Other'
     ),
     'LOAD TEST request',
     ELT(1 + (n % 3), 'Emergency', 'Urgent', 'Routine'),
     TIMESTAMP('2024-12-01 07:30:00') + INTERVAL (w.w * 52) MINUTE,
     IF(n % 4 = 0, 'Open', 'Closed')
FROM (
          SELECT n,
               ((n - 1) % 20000) + 1 AS w
          FROM tmp_seq
          WHERE n <= 40000
     ) AS w;
-- Risk scores: one per building per day for 180 days = 360,000 rows (model 1)
INSERT INTO RiskScore (
          BuildingID,
          ModelID,
          ScoreDate,
          HorizonDays,
          FailureProbability,
          ForecastMinTempF
     )
SELECT @b0 + b.n - 1,
     1,
     DATE('2026-06-03') + INTERVAL (d.n - 1) DAY,
     3,
     ROUND(POW(((b.n * 37 + d.n * 11) % 1000) / 1000, 3), 4),
     20 + ((b.n + d.n) % 50)
FROM tmp_seq b
     JOIN tmp_seq d ON d.n <= 180
WHERE b.n <= 2000;
DROP TABLE tmp_seq;
-- Refresh optimizer statistics after the bulk load
ANALYZE TABLE Building,
Unit,
Lease,
Equipment,
PMSchedule,
CityViolation,
WorkOrder,
RepairRequest,
RiskScore;
-- Row counts 
SELECT 'Building' AS tbl,
     COUNT(*) AS row_count
FROM Building
UNION ALL
SELECT 'Unit',
     COUNT(*)
FROM Unit
UNION ALL
SELECT 'Lease',
     COUNT(*)
FROM Lease
UNION ALL
SELECT 'Equipment',
     COUNT(*)
FROM Equipment
UNION ALL
SELECT 'CityViolation',
     COUNT(*)
FROM CityViolation
UNION ALL
SELECT 'WorkOrder',
     COUNT(*)
FROM WorkOrder
UNION ALL
SELECT 'RepairRequest',
     COUNT(*)
FROM RepairRequest
UNION ALL
SELECT 'RiskScore',
     COUNT(*)
FROM RiskScore;