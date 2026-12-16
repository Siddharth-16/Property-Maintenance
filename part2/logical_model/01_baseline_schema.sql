-- Baseline logical schema, forward-engineered from the E-R model (property_maintenance_er.png)
-- Target: MySQL 8.0 (InnoDB). Generated, not optimized.
DROP DATABASE IF EXISTS pm_baseline;
CREATE DATABASE pm_baseline CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE pm_baseline;
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE Owner (
  OwnerID INT NOT NULL AUTO_INCREMENT,
  OwnerName VARCHAR(100) NOT NULL,
  OwnerType VARCHAR(100) NOT NULL COMMENT 'Individual, LLC, Co-op board, Condo board',
  ContactEmail VARCHAR(100) NOT NULL,
  ContactPhone VARCHAR(100) NOT NULL,
  MailingAddress VARCHAR(100) NOT NULL,
  PRIMARY KEY (OwnerID)
) ENGINE=InnoDB;

CREATE TABLE Staff (
  StaffID INT NOT NULL AUTO_INCREMENT,
  FirstName VARCHAR(100) NOT NULL,
  LastName VARCHAR(100) NOT NULL,
  StaffRole VARCHAR(100) NOT NULL COMMENT 'Coordinator, Property manager, Superintendent',
  Email VARCHAR(100) NOT NULL,
  Phone VARCHAR(100) NOT NULL,
  HireDate DATE NOT NULL,
  PRIMARY KEY (StaffID)
) ENGINE=InnoDB;

CREATE TABLE Building (
  BuildingID INT NOT NULL AUTO_INCREMENT,
  BBL VARCHAR(100) NOT NULL COMMENT 'NYC borough-block-lot (AK1)',
  BIN VARCHAR(100) NOT NULL COMMENT 'NYC building ID number (AK2)',
  OwnerID INT NOT NULL,
  SuperintendentID INT NULL COMMENT 'Staff',
  BuildingName VARCHAR(100) NOT NULL,
  StreetAddress VARCHAR(100) NOT NULL,
  Borough VARCHAR(100) NOT NULL,
  ZipCode VARCHAR(100) NOT NULL,
  YearBuilt INT NOT NULL,
  NumFloors INT NOT NULL,
  NumUnits INT NOT NULL,
  HeatingFuel VARCHAR(100) NOT NULL COMMENT 'Gas, Oil #2, Oil #4, Dual, Electric',
  Latitude DECIMAL(10,2) NOT NULL,
  Longitude DECIMAL(10,2) NOT NULL,
  ManagedSince DATE NOT NULL,
  PRIMARY KEY (BuildingID),
  UNIQUE KEY ak_Building_BBL (BBL),
  UNIQUE KEY ak_Building_BIN (BIN),
  CONSTRAINT fk_Building_OwnerID FOREIGN KEY (OwnerID) REFERENCES Owner (OwnerID),
  CONSTRAINT fk_Building_SuperintendentID FOREIGN KEY (SuperintendentID) REFERENCES Staff (StaffID)
) ENGINE=InnoDB;

CREATE TABLE Unit (
  UnitID INT NOT NULL AUTO_INCREMENT,
  BuildingID INT NOT NULL COMMENT 'AK1 with UnitNumber',
  UnitNumber VARCHAR(100) NOT NULL COMMENT 'AK1 with BuildingID',
  Floor INT NOT NULL,
  Bedrooms INT NOT NULL,
  SquareFeet INT NOT NULL,
  RentRegulated BOOLEAN NOT NULL,
  OccupancyStatus VARCHAR(100) NOT NULL COMMENT 'Occupied, Vacant, Under renovation',
  PRIMARY KEY (UnitID),
  UNIQUE KEY ak1_Unit (BuildingID, UnitNumber),
  CONSTRAINT fk_Unit_BuildingID FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID)
) ENGINE=InnoDB;

CREATE TABLE Tenant (
  TenantID INT NOT NULL AUTO_INCREMENT,
  FirstName VARCHAR(100) NOT NULL,
  LastName VARCHAR(100) NOT NULL,
  Email VARCHAR(100) NOT NULL,
  Phone VARCHAR(100) NOT NULL,
  PreferredLanguage VARCHAR(100) NOT NULL,
  PortalUsername VARCHAR(100) NOT NULL,
  VulnerableOccupant BOOLEAN NOT NULL COMMENT 'elderly or medical need, raises priority',
  PRIMARY KEY (TenantID),
  UNIQUE KEY ak_Tenant_PortalUsername (PortalUsername)
) ENGINE=InnoDB;

CREATE TABLE Lease (
  LeaseID INT NOT NULL AUTO_INCREMENT,
  UnitID INT NOT NULL,
  StartDate DATE NOT NULL,
  EndDate DATE NOT NULL,
  MonthlyRent DECIMAL(10,2) NOT NULL,
  LeaseType VARCHAR(100) NOT NULL COMMENT 'Market, Rent-stabilized',
  LeaseStatus VARCHAR(100) NOT NULL COMMENT 'Active, Expired, Terminated',
  PRIMARY KEY (LeaseID),
  CONSTRAINT fk_Lease_UnitID FOREIGN KEY (UnitID) REFERENCES Unit (UnitID)
) ENGINE=InnoDB;

CREATE TABLE LeaseTenant (
  LeaseID INT NOT NULL,
  TenantID INT NOT NULL,
  TenantRole VARCHAR(100) NOT NULL COMMENT 'Primary, Co-tenant, Occupant',
  PRIMARY KEY (LeaseID, TenantID),
  CONSTRAINT fk_LeaseTenant_LeaseID FOREIGN KEY (LeaseID) REFERENCES Lease (LeaseID),
  CONSTRAINT fk_LeaseTenant_TenantID FOREIGN KEY (TenantID) REFERENCES Tenant (TenantID)
) ENGINE=InnoDB;

CREATE TABLE EquipmentType (
  EquipmentTypeID INT NOT NULL AUTO_INCREMENT,
  TypeName VARCHAR(100) NOT NULL COMMENT 'Boiler, Burner, Water heater, Circulator pump, ...',
  SystemCategory VARCHAR(100) NOT NULL COMMENT 'Heat, Hot water, Both',
  ExpectedLifeYears INT NOT NULL,
  DefaultPMIntervalDays INT NOT NULL,
  PRIMARY KEY (EquipmentTypeID),
  UNIQUE KEY ak_EquipmentType_TypeName (TypeName)
) ENGINE=InnoDB;

CREATE TABLE Equipment (
  EquipmentID INT NOT NULL AUTO_INCREMENT,
  BuildingID INT NOT NULL,
  UnitID INT NULL COMMENT 'null = building-wide equipment',
  EquipmentTypeID INT NOT NULL,
  DOBDeviceNumber VARCHAR(100) NULL COMMENT 'NYC DOB boiler device no., nullable',
  Manufacturer VARCHAR(100) NOT NULL,
  ModelNumber VARCHAR(100) NOT NULL,
  SerialNumber VARCHAR(100) NOT NULL,
  InstallDate DATE NOT NULL,
  WarrantyEndDate DATE NOT NULL,
  LocationDesc VARCHAR(100) NOT NULL,
  EquipmentStatus VARCHAR(100) NOT NULL COMMENT 'Active, Out of service, Retired',
  PRIMARY KEY (EquipmentID),
  UNIQUE KEY ak_Equipment_DOBDeviceNumber (DOBDeviceNumber),
  CONSTRAINT fk_Equipment_BuildingID FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_Equipment_UnitID FOREIGN KEY (UnitID) REFERENCES Unit (UnitID),
  CONSTRAINT fk_Equipment_EquipmentTypeID FOREIGN KEY (EquipmentTypeID) REFERENCES EquipmentType (EquipmentTypeID)
) ENGINE=InnoDB;

CREATE TABLE PMSchedule (
  PMScheduleID INT NOT NULL AUTO_INCREMENT,
  EquipmentID INT NOT NULL,
  TaskName VARCHAR(100) NOT NULL,
  IntervalDays INT NOT NULL,
  HeatSeasonOnly BOOLEAN NOT NULL,
  LastCompletedDate DATE NOT NULL,
  NextDueDate DATE NOT NULL,
  Active BOOLEAN NOT NULL,
  PRIMARY KEY (PMScheduleID),
  CONSTRAINT fk_PMSchedule_EquipmentID FOREIGN KEY (EquipmentID) REFERENCES Equipment (EquipmentID)
) ENGINE=InnoDB;

CREATE TABLE RepairRequest (
  RequestID INT NOT NULL AUTO_INCREMENT,
  UnitID INT NOT NULL,
  TenantID INT NULL COMMENT 'null if staff-reported',
  WorkOrderID INT NULL COMMENT 'null until linked',
  Channel VARCHAR(100) NOT NULL COMMENT 'Portal, Phone, Email, Staff',
  Category VARCHAR(100) NOT NULL COMMENT 'No heat, No hot water, Low heat, Leak, Other',
  Description TEXT NOT NULL,
  Urgency VARCHAR(100) NOT NULL COMMENT 'Emergency, Urgent, Routine',
  SubmittedAt DATETIME NOT NULL,
  RequestStatus VARCHAR(100) NOT NULL COMMENT 'New, Linked, Duplicate, Closed',
  PRIMARY KEY (RequestID),
  CONSTRAINT fk_RepairRequest_UnitID FOREIGN KEY (UnitID) REFERENCES Unit (UnitID),
  CONSTRAINT fk_RepairRequest_TenantID FOREIGN KEY (TenantID) REFERENCES Tenant (TenantID),
  CONSTRAINT fk_RepairRequest_WorkOrderID FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID)
) ENGINE=InnoDB;

CREATE TABLE WorkOrder (
  WorkOrderID INT NOT NULL AUTO_INCREMENT,
  BuildingID INT NOT NULL,
  UnitID INT NULL COMMENT 'nullable',
  EquipmentID INT NULL COMMENT 'nullable',
  PMScheduleID INT NULL COMMENT 'set when Origin = Preventive',
  ViolationID INT NULL COMMENT 'set when Origin = Violation',
  RiskScoreID INT NULL COMMENT 'set when Origin = Predictive',
  CreatedByStaffID INT NOT NULL COMMENT 'coordinator who created it, always set',
  Origin VARCHAR(100) NOT NULL COMMENT 'Repair request, Preventive, Predictive, Violation',
  WorkType VARCHAR(100) NOT NULL COMMENT 'Corrective, Preventive, Inspection',
  Priority VARCHAR(100) NOT NULL COMMENT 'Emergency, High, Normal, Low',
  WOStatus VARCHAR(100) NOT NULL COMMENT 'Open, Scheduled, In progress, On hold, Completed, Cancelled',
  ProblemSummary VARCHAR(100) NOT NULL,
  FailureCode VARCHAR(100) NOT NULL COMMENT 'what failed, e.g. LWCO trip, burner fault',
  CreatedAt DATETIME NOT NULL,
  ScheduledFor DATETIME NOT NULL,
  CompletedAt DATETIME NOT NULL,
  ResolutionNotes TEXT NOT NULL,
  PRIMARY KEY (WorkOrderID),
  CONSTRAINT fk_WorkOrder_BuildingID FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_WorkOrder_UnitID FOREIGN KEY (UnitID) REFERENCES Unit (UnitID),
  CONSTRAINT fk_WorkOrder_EquipmentID FOREIGN KEY (EquipmentID) REFERENCES Equipment (EquipmentID),
  CONSTRAINT fk_WorkOrder_PMScheduleID FOREIGN KEY (PMScheduleID) REFERENCES PMSchedule (PMScheduleID),
  CONSTRAINT fk_WorkOrder_ViolationID FOREIGN KEY (ViolationID) REFERENCES CityViolation (ViolationID),
  CONSTRAINT fk_WorkOrder_RiskScoreID FOREIGN KEY (RiskScoreID) REFERENCES RiskScore (RiskScoreID),
  CONSTRAINT fk_WorkOrder_CreatedByStaffID FOREIGN KEY (CreatedByStaffID) REFERENCES Staff (StaffID)
) ENGINE=InnoDB;

CREATE TABLE Technician (
  TechnicianID INT NOT NULL AUTO_INCREMENT,
  VendorID INT NULL COMMENT 'null = in-house',
  FirstName VARCHAR(100) NOT NULL,
  LastName VARCHAR(100) NOT NULL,
  Trade VARCHAR(100) NOT NULL COMMENT 'Boiler, Plumbing, HVAC, General',
  LicenseNumber VARCHAR(100) NOT NULL,
  HourlyRate DECIMAL(10,2) NOT NULL COMMENT 'labor cost per hour, in-house or vendor',
  Phone VARCHAR(100) NOT NULL,
  Active BOOLEAN NOT NULL,
  PRIMARY KEY (TechnicianID),
  CONSTRAINT fk_Technician_VendorID FOREIGN KEY (VendorID) REFERENCES Vendor (VendorID)
) ENGINE=InnoDB;

CREATE TABLE Vendor (
  VendorID INT NOT NULL AUTO_INCREMENT,
  VendorName VARCHAR(100) NOT NULL,
  Trade VARCHAR(100) NOT NULL,
  Phone VARCHAR(100) NOT NULL,
  Email VARCHAR(100) NOT NULL,
  InsuranceExpiry DATE NOT NULL,
  PRIMARY KEY (VendorID)
) ENGINE=InnoDB;

CREATE TABLE WorkOrderAssignment (
  WorkOrderID INT NOT NULL,
  TechnicianID INT NOT NULL,
  AssignmentRole VARCHAR(100) NOT NULL COMMENT 'Lead, Helper',
  AssignedAt DATETIME NOT NULL,
  HoursWorked DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (WorkOrderID, TechnicianID),
  CONSTRAINT fk_WorkOrderAssignment_WorkOrderID FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID),
  CONSTRAINT fk_WorkOrderAssignment_TechnicianID FOREIGN KEY (TechnicianID) REFERENCES Technician (TechnicianID)
) ENGINE=InnoDB;

CREATE TABLE Part (
  PartID INT NOT NULL AUTO_INCREMENT,
  PartNumber VARCHAR(100) NOT NULL,
  PartDescription VARCHAR(100) NOT NULL,
  UnitCost DECIMAL(10,2) NOT NULL,
  QtyOnHand INT NOT NULL,
  ReorderLevel INT NOT NULL,
  PRIMARY KEY (PartID),
  UNIQUE KEY ak_Part_PartNumber (PartNumber)
) ENGINE=InnoDB;

CREATE TABLE WorkOrderPart (
  WorkOrderID INT NOT NULL,
  PartID INT NOT NULL,
  Quantity INT NOT NULL,
  UnitCostAtUse DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (WorkOrderID, PartID),
  CONSTRAINT fk_WorkOrderPart_WorkOrderID FOREIGN KEY (WorkOrderID) REFERENCES WorkOrder (WorkOrderID),
  CONSTRAINT fk_WorkOrderPart_PartID FOREIGN KEY (PartID) REFERENCES Part (PartID)
) ENGINE=InnoDB;

CREATE TABLE CityViolation (
  ViolationID INT NOT NULL AUTO_INCREMENT,
  ExternalViolationID VARCHAR(100) NOT NULL COMMENT 'HPD or DOB violation number',
  BuildingID INT NOT NULL,
  UnitID INT NULL COMMENT 'nullable',
  Agency VARCHAR(100) NOT NULL COMMENT 'HPD, DOB',
  ViolationClass VARCHAR(100) NOT NULL COMMENT 'A, B, C',
  ViolationDescription TEXT NOT NULL,
  InspectionDate DATE NOT NULL,
  CorrectByDate DATE NOT NULL,
  ViolationStatus VARCHAR(100) NOT NULL COMMENT 'Open, Certified, Closed',
  PRIMARY KEY (ViolationID),
  UNIQUE KEY ak_CityViolation_ExternalViolationID (ExternalViolationID),
  CONSTRAINT fk_CityViolation_BuildingID FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_CityViolation_UnitID FOREIGN KEY (UnitID) REFERENCES Unit (UnitID)
) ENGINE=InnoDB;

CREATE TABLE PredictionModel (
  ModelID INT NOT NULL AUTO_INCREMENT,
  ModelName VARCHAR(100) NOT NULL COMMENT 'AK1 with ModelVersion',
  ModelVersion VARCHAR(100) NOT NULL COMMENT 'AK1 with ModelName',
  Algorithm VARCHAR(100) NOT NULL COMMENT 'e.g. Logistic regression',
  TrainedThrough DATE NOT NULL,
  RiskThreshold DECIMAL(10,2) NOT NULL,
  Active BOOLEAN NOT NULL,
  PRIMARY KEY (ModelID),
  UNIQUE KEY ak1_PredictionModel (ModelName, ModelVersion)
) ENGINE=InnoDB;

CREATE TABLE RiskScore (
  RiskScoreID INT NOT NULL AUTO_INCREMENT,
  BuildingID INT NOT NULL COMMENT 'AK1 with ModelID, ScoreDate',
  ModelID INT NOT NULL COMMENT 'AK1 with BuildingID, ScoreDate',
  ScoreDate DATE NOT NULL COMMENT 'AK1',
  HorizonDays INT NOT NULL,
  FailureProbability DECIMAL(10,2) NOT NULL,
  RiskLevel VARCHAR(100) NOT NULL COMMENT 'Low, Medium, High',
  ForecastMinTempF DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (RiskScoreID),
  UNIQUE KEY ak1_RiskScore (BuildingID, ModelID, ScoreDate),
  CONSTRAINT fk_RiskScore_BuildingID FOREIGN KEY (BuildingID) REFERENCES Building (BuildingID),
  CONSTRAINT fk_RiskScore_ModelID FOREIGN KEY (ModelID) REFERENCES PredictionModel (ModelID)
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;
