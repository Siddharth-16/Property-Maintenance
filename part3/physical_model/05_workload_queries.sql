-- Part III - queries used to test the physical design
USE pm_ods;
SET @bld := (
    SELECT BuildingID
    FROM Building
    WHERE BBL = '2000500001'
  );
-- Q1. Coordinator's work queue: unfinished work orders, most urgent and oldest first
EXPLAIN
SELECT WorkOrderID,
  BuildingID,
  Priority,
  WOStatus,
  CreatedAt
FROM WorkOrder
WHERE WOStatus IN ('Open', 'Scheduled', 'In progress')
ORDER BY Priority,
  CreatedAt
LIMIT 50;
EXPLAIN ANALYZE
SELECT WorkOrderID,
  BuildingID,
  Priority,
  WOStatus,
  CreatedAt
FROM WorkOrder
WHERE WOStatus IN ('Open', 'Scheduled', 'In progress')
ORDER BY Priority,
  CreatedAt
LIMIT 50;
-- Q2. Work-order history of one building this year (building page, newest first)
EXPLAIN
SELECT WorkOrderID,
  Priority,
  WOStatus,
  CreatedAt,
  CompletedAt
FROM WorkOrder
WHERE BuildingID = @bld
  AND CreatedAt >= '2026-01-01'
ORDER BY CreatedAt DESC;
EXPLAIN ANALYZE
SELECT WorkOrderID,
  Priority,
  WOStatus,
  CreatedAt,
  CompletedAt
FROM WorkOrder
WHERE BuildingID = @bld
  AND CreatedAt >= '2026-01-01'
ORDER BY CreatedAt DESC;
-- Q3. Today's high-risk buildings from the active model 
EXPLAIN
SELECT RiskScoreID,
  BuildingID,
  StreetAddress,
  FailureProbability
FROM v_flagged_buildings
WHERE ScoreDate = '2026-11-29'
  AND RiskLevel = 'High'
ORDER BY FailureProbability DESC;
EXPLAIN ANALYZE
SELECT RiskScoreID,
  BuildingID,
  StreetAddress,
  FailureProbability
FROM v_flagged_buildings
WHERE ScoreDate = '2026-11-29'
  AND RiskLevel = 'High'
ORDER BY FailureProbability DESC;
-- Q4. Open class C (immediately hazardous) violations per building (compliance report)
EXPLAIN
SELECT BuildingID,
  COUNT(*) AS open_class_c
FROM CityViolation
WHERE ViolationStatus = 'Open'
  AND ViolationClass = 'C'
GROUP BY BuildingID;
EXPLAIN ANALYZE
SELECT BuildingID,
  COUNT(*) AS open_class_c
FROM CityViolation
WHERE ViolationStatus = 'Open'
  AND ViolationClass = 'C'
GROUP BY BuildingID;
-- Q5. Triage list: open tenant requests not yet linked to a work order, oldest first
EXPLAIN
SELECT RequestID,
  UnitID,
  Category,
  Urgency,
  SubmittedAt
FROM RepairRequest
WHERE RequestStatus = 'Open'
  AND WorkOrderID IS NULL
ORDER BY SubmittedAt
LIMIT 100;
EXPLAIN ANALYZE
SELECT RequestID,
  UnitID,
  Category,
  Urgency,
  SubmittedAt
FROM RepairRequest
WHERE RequestStatus = 'Open'
  AND WorkOrderID IS NULL
ORDER BY SubmittedAt
LIMIT 100;
-- Q6. Risk trend of one building for the last 30 scores (already uses ak_riskscore)
EXPLAIN
SELECT ScoreDate,
  FailureProbability
FROM RiskScore
WHERE BuildingID = @bld
  AND ModelID = 1
ORDER BY ScoreDate DESC
LIMIT 30;
EXPLAIN ANALYZE
SELECT ScoreDate,
  FailureProbability
FROM RiskScore
WHERE BuildingID = @bld
  AND ModelID = 1
ORDER BY ScoreDate DESC
LIMIT 30;
-- Q7. Portfolio dashboard: for every building, its latest risk score, open work
--     orders, open class C violations and open repair requests (computed live)
EXPLAIN ANALYZE
SELECT b.BuildingID,
  b.StreetAddress,
  lr.ScoreDate,
  lr.FailureProbability,
  (
    SELECT COUNT(*)
    FROM WorkOrder w
    WHERE w.BuildingID = b.BuildingID
      AND w.WOStatus IN ('Open', 'Scheduled', 'In progress')
  ) AS open_work_orders,
  (
    SELECT COUNT(*)
    FROM CityViolation v
    WHERE v.BuildingID = b.BuildingID
      AND v.ViolationStatus = 'Open'
      AND v.ViolationClass = 'C'
  ) AS open_class_c,
  (
    SELECT COUNT(*)
    FROM RepairRequest r
      JOIN Unit u ON u.UnitID = r.UnitID
    WHERE u.BuildingID = b.BuildingID
      AND r.RequestStatus = 'Open'
  ) AS open_requests
FROM Building b
  LEFT JOIN (
    SELECT r.BuildingID,
      r.ScoreDate,
      r.FailureProbability
    FROM RiskScore r
      JOIN (
        SELECT BuildingID,
          MAX(ScoreDate) AS ScoreDate
        FROM RiskScore r2
          JOIN PredictionModel m ON m.ModelID = r2.ModelID
          AND m.IsActive
        GROUP BY BuildingID
      ) last ON last.BuildingID = r.BuildingID
      AND last.ScoreDate = r.ScoreDate
      JOIN PredictionModel m ON m.ModelID = r.ModelID
      AND m.IsActive
  ) lr ON lr.BuildingID = b.BuildingID
ORDER BY lr.FailureProbability DESC
LIMIT 25;