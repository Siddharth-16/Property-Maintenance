-- Part III - tests for 06_physical_design.sql
USE pm_ods;
-- TEST 1 - materialized summary: dashboard read from the summary table.
EXPLAIN ANALYZE
SELECT BuildingID,
        StreetAddress,
        LatestScoreDate,
        FailureProbability,
        RiskLevel,
        OpenWorkOrders,
        OpenClassCViolations,
        OpenRepairRequests
FROM BuildingRiskSummary
ORDER BY FailureProbability DESC
LIMIT 25;
SELECT BuildingID,
        StreetAddress,
        LatestScoreDate,
        FailureProbability,
        RiskLevel,
        OpenWorkOrders,
        OpenClassCViolations,
        OpenRepairRequests,
        RefreshedAt
FROM BuildingRiskSummary
ORDER BY FailureProbability DESC
LIMIT 10;
-- TEST 2 - CHECK constraints reject bad data
-- 2a ERROR: malformed BBL
INSERT INTO Building (
                BBL,
                BIN,
                OwnerID,
                StreetAddress,
                ZipCode,
                YearBuilt,
                NumFloors,
                HeatingFuel,
                Latitude,
                Longitude,
                ManagedSince
        )
VALUES (
                '9ABC',
                '2999999',
                1,
                '1 Bad St',
                '10451',
                1950,
                5,
                'Gas',
                40.8,
                -73.9,
                '2026-01-01'
        );
-- 2b EXPECT ERROR: lease that ends before it starts
INSERT INTO Lease (
                UnitID,
                StartDate,
                EndDate,
                MonthlyRent,
                IsRentStabilized,
                LeaseStatus
        )
VALUES (
                1,
                '2026-12-01',
                '2026-01-01',
                1500.00,
                FALSE,
                'Active'
        );
-- 2c EXPECT ERROR: probability above 1
INSERT INTO RiskScore (
                BuildingID,
                ModelID,
                ScoreDate,
                HorizonDays,
                FailureProbability
        )
VALUES (1, 1, '2026-12-01', 3, 1.2500);
-- 2d EXPECT ERROR: a 'Preventive' work order with no preventive task
INSERT INTO WorkOrder (
                BuildingID,
                Origin,
                CreatedByStaffID,
                WorkType,
                Priority,
                ProblemSummary
        )
VALUES (
                1,
                'Preventive',
                1,
                'Preventive',
                'Normal',
                'Test: preventive without PMScheduleID'
        );
-- 2e EXPECT ERROR: a document attached to two parents at once
INSERT INTO Document (
                DocType,
                StorageURI,
                ContentType,
                SizeBytes,
                Sha256,
                WorkOrderID,
                EquipmentID
        )
VALUES (
                'Photo',
                's3://datalake-anajwala-gohil/raw/documents/test/two_parents.jpg',
                'image/jpeg',
                1000,
                REPEAT('a', 64),
                1,
                1
        );
-- TEST 3 - trigger: completing a preventive work order moves the PM due
-- date forward and closes the tenant requests grouped under the work order.
-- 3a before: due date of task 2, and a tenant request linked to WO 3
INSERT INTO RepairRequest (
                UnitID,
                TenantID,
                WorkOrderID,
                Channel,
                Category,
                Description,
                Urgency,
                SubmittedAt
        )
VALUES (
                1,
                1,
                3,
                'Portal',
                'Low heat',
                'Test request grouped under work order 3.',
                'Routine',
                '2026-11-18 09:00:00'
        );
SELECT p.PMScheduleID,
        p.TaskName,
        p.LastCompletedDate,
        d.NextDueDate
FROM PMSchedule p
        JOIN v_pm_due d ON d.PMScheduleID = p.PMScheduleID
WHERE p.PMScheduleID = 2;
SELECT RequestID,
        WorkOrderID,
        RequestStatus
FROM RepairRequest
WHERE WorkOrderID = 3;
-- 3b complete the work order
UPDATE WorkOrder
SET WOStatus = 'Completed',
        CompletedAt = '2026-11-20 10:30:00',
        ResolutionNotes = 'Blowdown test done, LWCO trips correctly.'
WHERE WorkOrderID = 3;
-- 3c after: LastCompletedDate = 2026-11-20, NextDueDate = 2026-12-20, request Closed
SELECT p.PMScheduleID,
        p.TaskName,
        p.LastCompletedDate,
        d.NextDueDate
FROM PMSchedule p
        JOIN v_pm_due d ON d.PMScheduleID = p.PMScheduleID
WHERE p.PMScheduleID = 2;
SELECT RequestID,
        WorkOrderID,
        RequestStatus
FROM RepairRequest
WHERE WorkOrderID = 3;
-- TEST 4 - roles: what each role may do
SHOW GRANTS FOR pm_technician;
SHOW GRANTS FOR pm_analyst;
-- 4a Log in as the ML job (new connection: user ml_job, password Ml#ChangeMe1), run:
--      SELECT COUNT(*) FROM pm_ods.RiskScore;   -- works
--      SELECT * FROM pm_ods.Tenant;             -- EXPECT ERROR: SELECT command denied
-- 4b Log in as the technician (user twalsh, password Tech#ChangeMe1), run:
--      UPDATE pm_ods.WorkOrder SET ResolutionNotes = 'checked' WHERE WorkOrderID = 2;   -- works
--      UPDATE pm_ods.WorkOrder SET Priority = 'Low' WHERE WorkOrderID = 2;              -- EXPECT ERROR: column not allowed