-- Sample data for pm_ods (fictional names; BBL/BIN values follow NYC formats but are made up)
USE pm_ods;

INSERT INTO Owner (OwnerName, OwnerType, ContactEmail, ContactPhone, MailingAddress) VALUES
 ('Riverside Holdings LLC', 'LLC', 'ops@riversideholdings.example', '212-555-0101', '100 Broad St, New York, NY 10004'),
 ('Maple Court Co-op Board', 'Co-op board', 'board@maplecourt.example', '718-555-0102', '45 Maple Ct, Brooklyn, NY 11215');

INSERT INTO Staff (FirstName, LastName, StaffRole, Email, Phone, HireDate) VALUES
 ('Dana', 'Reyes', 'Coordinator', 'dreyes@pm.example', '212-555-0201', '2021-03-01'),
 ('Luis', 'Ortiz', 'Superintendent', 'lortiz@pm.example', '212-555-0202', '2018-07-15'),
 ('Grace', 'Kim', 'Superintendent', 'gkim@pm.example', '718-555-0203', '2020-01-10'),
 ('Sam', 'Patel', 'Property manager', 'spatel@pm.example', '212-555-0204', '2019-05-20');

INSERT INTO Building (BBL, BIN, OwnerID, SuperintendentID, BuildingName, StreetAddress, ZipCode,
                      YearBuilt, NumFloors, HeatingFuel, Latitude, Longitude, ManagedSince) VALUES
 ('1021450012', '1062311', 1, 2, 'The Riverside', '610 W 150th St', '10031', 1927, 6, 'Oil #2', 40.828120, -73.947310, '2019-01-01'),
 ('3010870041', '3021998', 2, 3, 'Maple Court',  '45 Maple Ct',    '11215', 1931, 5, 'Gas',    40.669800, -73.982500, '2020-06-01');

INSERT INTO Unit (BuildingID, UnitNumber, Floor, Bedrooms, SquareFeet, OccupancyStatus) VALUES
 (1, '1A', 1, 2, 850, 'Occupied'), (1, '3C', 3, 1, 620, 'Occupied'), (1, '6B', 6, 3, 1100, 'Vacant'),
 (2, '2F', 2, 2, 900, 'Occupied'), (2, '5A', 5, 1, 600, 'Occupied');

INSERT INTO Tenant (FirstName, LastName, Email, Phone, PreferredLanguage, PortalUsername, VulnerableOccupant) VALUES
 ('Maria', 'Gonzalez', 'maria.g@mail.example', '646-555-0301', 'Spanish', 'mgonzalez', TRUE),
 ('James', 'Okafor',  'j.okafor@mail.example', '646-555-0302', 'English', 'jokafor', FALSE),
 ('Lena',  'Okafor',  NULL, NULL, 'English', NULL, FALSE),
 ('Wei',   'Chen',    'wei.chen@mail.example', '718-555-0304', 'Mandarin', 'wchen', FALSE);

INSERT INTO Lease (UnitID, StartDate, EndDate, MonthlyRent, IsRentStabilized, LeaseStatus) VALUES
 (1, '2025-01-01', '2026-12-31', 1450.00, TRUE,  'Active'),
 (2, '2026-03-01', '2027-02-28', 2300.00, FALSE, 'Active'),
 (4, '2024-09-01', '2026-08-31', 1980.00, TRUE,  'Expired'),
 (4, '2026-09-01', '2028-08-31', 2050.00, TRUE,  'Active');

INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole) VALUES
 (1, 1, 'Primary'), (2, 2, 'Primary'), (2, 3, 'Co-tenant'), (3, 4, 'Primary'), (4, 4, 'Primary');

INSERT INTO EquipmentType (TypeName, SystemCategory, ExpectedLifeYears, DefaultPMIntervalDays) VALUES
 ('Steam boiler', 'Heat', 30, 365), ('Oil burner', 'Heat', 20, 182), ('Indirect water heater', 'Hot water', 15, 365),
 ('Low-water cutoff', 'Heat', 15, 30), ('Thermostat sensor', 'Heat', 10, 365);

INSERT INTO Equipment (BuildingID, UnitID, EquipmentTypeID, DOBDeviceNumber, Manufacturer, ModelNumber,
                       SerialNumber, InstallDate, WarrantyEndDate, LocationDesc) VALUES
 (1, NULL, 1, '1B004512', 'Weil-McLain', '88 Series', 'WM88-77812', '1998-10-01', NULL, 'Cellar boiler room'),
 (1, NULL, 2, NULL, 'Carlin', 'EZ-Pro', 'CR-55102', '2012-09-15', '2017-09-15', 'Cellar boiler room'),
 (1, NULL, 4, NULL, 'McDonnell & Miller', 'PS-801', 'MM-90311', '2019-10-01', '2021-10-01', 'On boiler'),
 (2, NULL, 1, '3B008841', 'Burnham', 'V9', 'BV9-11873', '2009-08-20', '2019-08-20', 'Basement'),
 (2, NULL, 3, NULL, 'Bradford White', 'PowerStor', 'BW-44120', '2016-05-01', '2026-05-01', 'Basement'),
 (2, 5,    5, NULL, 'Honeywell', 'T6 Pro', 'HW-T6-0091', '2023-11-01', '2028-11-01', 'Unit 5A living room');

INSERT INTO PMSchedule (EquipmentID, TaskName, IntervalDays, HeatSeasonOnly, FirstDueDate, LastCompletedDate) VALUES
 (1, 'Annual boiler cleaning and DOB inspection prep', 365, FALSE, '2020-09-01', '2025-09-10'),
 (3, 'Low-water cutoff blowdown test', 30, TRUE, '2020-10-01', '2026-10-20'),
 (4, 'Annual boiler cleaning and DOB inspection prep', 365, FALSE, '2021-09-01', '2026-09-05');

INSERT INTO Vendor (VendorName, Trade, Phone, Email, InsuranceExpiry) VALUES
 ('Five Boroughs Boiler Service', 'Boiler', '718-555-0401', 'dispatch@5bboiler.example', '2027-03-31');

INSERT INTO Technician (VendorID, FirstName, LastName, Trade, LicenseNumber, HourlyRate, Phone) VALUES
 (NULL, 'Andre', 'Baptiste', 'General', NULL, 38.00, '212-555-0501'),
 (1,    'Tom',   'Walsh',    'Boiler', 'OB-20931', 125.00, '718-555-0502');

INSERT INTO Part (PartNumber, PartDescription, UnitCost, QtyOnHand, ReorderLevel) VALUES
 ('NZ-075-80A', 'Oil burner nozzle 0.75 GPH 80deg', 14.50, 12, 4),
 ('IG-CARLIN-41', 'Igniter for Carlin EZ series', 96.00, 2, 1),
 ('LWCO-PROBE', 'Low-water cutoff probe', 72.00, 3, 1);

INSERT INTO FailureCode (FailureCode, Description, SystemCategory) VALUES
 ('LWCO_TRIP', 'Low-water cutoff tripped, boiler shut down', 'Heat'),
 ('BURNER_FAIL', 'Burner failed to ignite or locked out', 'Heat'),
 ('NO_FUEL', 'Out of fuel oil', 'Heat'),
 ('DHW_FAIL', 'Hot water heater failure', 'Hot water');

INSERT INTO DataSource (SourceName, Publisher, SourceURL, DataFormat, StructureType, LakePath,
                        RefreshFrequency, JoinKey, DataOwner, LastLoadedAt) VALUES
 ('HPD Housing Maintenance Code Violations', 'NYC HPD via NYC Open Data', 'https://data.cityofnewyork.us/d/wvxf-dwi5', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/nyc_open_data/hpd_violations/', 'Daily', 'BBL', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('Boiler sensor readings', 'Building IoT gateway', 'mqtt://gateway.pm.example/boilers', 'JSON', 'Semi-structured', 's3://datalake-anajwala-gohil/raw/iot/boiler_readings/', 'Real time', 'sensor_id / equipment_id', 'Luis Ortiz', '2026-11-19 16:00:00'),
 ('311 Service Requests - HEAT/HOT WATER', 'NYC 311 via NYC Open Data', 'https://data.cityofnewyork.us/d/erm2-nwe9', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/nyc_open_data/nyc311_heat/', 'Daily', 'BBL', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('HPD Housing Maintenance Code Complaints and Problems', 'NYC HPD via NYC Open Data', 'https://data.cityofnewyork.us/d/ygpa-z7cr', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/nyc_open_data/hpd_complaints/', 'Daily', 'BBL', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('DOB NOW: Safety Boiler', 'NYC DOB via NYC Open Data', 'https://data.cityofnewyork.us/d/52dp-yji6', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/nyc_open_data/dob_boiler_inspections/', 'Daily', 'BIN', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('Primary Land Use Tax Lot Output (PLUTO) - Bronx', 'NYC DCP via NYC Open Data', 'https://data.cityofnewyork.us/d/64uk-42ks', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/nyc_open_data/pluto/', 'Monthly', 'BBL', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('NOAA GHCN Daily - Central Park (USW00094728)', 'NOAA NCEI', 'https://www.ncei.noaa.gov/access/services/data/v1?dataset=daily-summaries&stations=USW00094728', 'CSV', 'Structured', 's3://datalake-anajwala-gohil/raw/noaa/daily_summaries/', 'Daily', 'Borough + date', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('Tenant repair request texts', 'Tenant portal', 'https://portal.pm.example/requests', 'JSON', 'Unstructured', 's3://datalake-anajwala-gohil/raw/tenant_requests/', 'Real time', 'unit_id / BBL', 'Dana Reyes', '2026-11-19 16:00:00'),
 ('Repair and inspection documents', 'Vendors / inspectors', 'https://portal.pm.example/documents', 'PDF', 'Unstructured', 's3://datalake-anajwala-gohil/raw/documents/', 'Real time', 'Document table (StorageURI)', 'Sam Patel', '2026-11-19 16:00:00');

INSERT INTO CityViolation (Agency, ExternalViolationID, BuildingID, UnitID, ViolationClass, ViolationDescription,
                           InspectionDate, CorrectByDate, ViolationStatus, DataSourceID) VALUES
 ('HPD', '15522871', 1, 1, 'C', 'Inadequate supply of heat in apartment 1A, kitchen and bedroom.', '2026-11-12', '2026-11-13', 'Open', 1);

-- Illustrative rows only: no model has been trained in Part II. They show how a
-- nightly score and its explanation would be stored once the model exists.
INSERT INTO PredictionModel (ModelName, ModelVersion, Algorithm, TrainedThrough, RiskThreshold, IsActive) VALUES
 ('heat-outage-risk', '1.0', 'Logistic regression', '2026-06-30', 0.6000, TRUE);

INSERT INTO RiskScore (BuildingID, ModelID, ScoreDate, HorizonDays, FailureProbability, ForecastMinTempF,
                       FeatureSnapshot, Explanation) VALUES
 (1, 1, '2026-11-18', 3, 0.7400, 24.0,
  JSON_OBJECT('building_age', 99, 'boiler_age', 28, 'heat_requests_30d', 3, 'open_violations', 1, 'min_temp_f', 24.0, 'nyc311_heat_complaints_30d', 5),
  JSON_ARRAY(JSON_OBJECT('factor','boiler_age','weight',0.31), JSON_OBJECT('factor','min_temp_f','weight',0.27))),
 (2, 1, '2026-11-18', 3, 0.2100, 26.0,
  JSON_OBJECT('building_age', 95, 'boiler_age', 17, 'heat_requests_30d', 0, 'open_violations', 0, 'min_temp_f', 26.0, 'nyc311_heat_complaints_30d', 0),
  JSON_ARRAY(JSON_OBJECT('factor','min_temp_f','weight',0.22)));

-- WO1: tenant-reported outage (origin = Repair request)
INSERT INTO WorkOrder (BuildingID, UnitID, EquipmentID, Origin, CreatedByStaffID, WorkType, Priority, WOStatus,
                       ProblemSummary, FailureCode, CreatedAt, ScheduledFor, CompletedAt, ResolutionNotes) VALUES
 (1, NULL, 1, 'Repair request', 1, 'Corrective', 'Emergency', 'Open',
  'No heat in building - multiple tenants', NULL, '2026-11-12 07:10:00', '2026-11-12 09:00:00', NULL, NULL);
-- WO2: predictive, from the 0.74 score
INSERT INTO WorkOrder (BuildingID, EquipmentID, Origin, RiskScoreID, CreatedByStaffID, WorkType, Priority,
                       ProblemSummary, CreatedAt, ScheduledFor) VALUES
 (1, 1, 'Predictive', 1, 1, 'Inspection', 'High', 'Pre-cold-snap boiler check (risk 0.74)', '2026-11-18 08:00:00', '2026-11-19 10:00:00');
-- WO3: preventive
INSERT INTO WorkOrder (BuildingID, EquipmentID, Origin, PMScheduleID, CreatedByStaffID, WorkType, Priority,
                       ProblemSummary, CreatedAt) VALUES
 (1, 3, 'Preventive', 2, 1, 'Preventive', 'Normal', 'Monthly LWCO blowdown test', '2026-11-18 08:05:00');
-- WO4: curing the HPD violation
INSERT INTO WorkOrder (BuildingID, UnitID, Origin, ViolationID, CreatedByStaffID, WorkType, Priority,
                       ProblemSummary, CreatedAt) VALUES
 (1, 1, 'Violation', 1, 4, 'Corrective', 'Emergency', 'Cure HPD class C heat violation, apt 1A', '2026-11-12 12:00:00');

INSERT INTO RepairRequest (UnitID, TenantID, WorkOrderID, Channel, Category, Description, Urgency, SubmittedAt) VALUES
 (1, 1, 1, 'Portal', 'No heat', 'Radiators are cold since last night, my mother is 82 and it is freezing in the apartment.', 'Emergency', '2026-11-12 06:45:00'),
 (2, 2, 1, 'Phone',  'No heat', 'No heat and the pipes are making banging noises.', 'Urgent', '2026-11-12 07:02:00'),
 (4, 4, NULL, 'Portal', 'Low heat', 'Heat comes on but the bedroom never gets warm at night.', 'Routine', '2026-11-17 21:30:00'),
 (2, NULL, NULL, 'Staff', 'Leak', 'Super noticed a slow leak at the riser valve on floor 3.', 'Routine', '2026-11-18 10:00:00');

INSERT INTO WorkOrderAssignment (WorkOrderID, TechnicianID, AssignmentRole, AssignedAt, HoursWorked) VALUES
 (1, 2, 'Lead', '2026-11-12 07:20:00', 3.50), (1, 1, 'Helper', '2026-11-12 07:20:00', 3.00),
 (2, 2, 'Lead', '2026-11-18 08:10:00', 0.00);

INSERT INTO WorkOrderPart (WorkOrderID, PartID, Quantity, UnitCostAtUse) VALUES
 (1, 3, 1, 72.00), (1, 1, 1, 14.00);

UPDATE WorkOrder SET WOStatus = 'Completed', CompletedAt = '2026-11-12 11:00:00', FailureCode = 'LWCO_TRIP',
       ResolutionNotes = 'Low-water cutoff probe fouled and tripped the boiler. Replaced probe and nozzle, restored heat 10:45.'
 WHERE WorkOrderID = 1;

INSERT INTO SensorDevice (EquipmentID, Measure, UnitOfMeasure, LakePath, DataSourceID, InstalledAt) VALUES
 (1, 'Boiler pressure', 'psi', 's3://datalake-anajwala-gohil/raw/iot/boiler_readings/sensor_id=1/', 2, '2024-10-01'),
 (1, 'Supply water temp', 'F', 's3://datalake-anajwala-gohil/raw/iot/boiler_readings/sensor_id=2/', 2, '2024-10-01');

INSERT INTO Document (DocType, StorageURI, ContentType, SizeBytes, Sha256, WorkOrderID, EquipmentID, Metadata) VALUES
 ('Invoice', 's3://datalake-anajwala-gohil/raw/documents/wo/1/invoice_WO1.pdf', 'application/pdf', 2425,
  '1b1ebae66ef2bd864475a9e2226d00e46d8c3e32b50cdbab9e5562ea4dcfafba', 1, NULL,
  JSON_OBJECT('vendor', 'Five Boroughs Boiler Service', 'invoice_no', '5BB-2026-1187', 'total_usd', 523.50, 'pages', 1, 'synthetic', TRUE)),
 ('Inspection report', 's3://datalake-anajwala-gohil/raw/documents/equipment/1/boiler_inspection_2025.pdf', 'application/pdf', 2511,
  'd1031199193da222f4361d2c87ce9609148b1c18d9d0900d639c2961168a8248', NULL, 1,
  JSON_OBJECT('inspection_date', '2025-09-12', 'defects_exist', TRUE, 'findings', JSON_ARRAY('LWCO probe scale build-up', 'refractory cracking'), 'pages', 1, 'synthetic', TRUE));
