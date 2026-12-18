-- =====================================================================
-- Part IV - demo data for the end-to-end walkthrough (run once, as admin)
-- The 10 Bronx buildings registered in Part III (08_register_bronx_buildings.sql)
-- carry real BBLs so the model can score them, but they have no units or
-- tenants. This adds a few, so a tenant of a scored building can report a
-- problem in the app. Names, usernames and phone numbers are made up.
-- =====================================================================
USE pm_ods;

-- 2179 Washington Avenue (BIN 2900001) and 1405 Walton Avenue (BIN 2900002)
SET @b1 = (SELECT BuildingID FROM Building WHERE BIN = '2900001');
SET @b2 = (SELECT BuildingID FROM Building WHERE BIN = '2900002');

INSERT INTO Unit (BuildingID, UnitNumber, Floor, Bedrooms, SquareFeet, OccupancyStatus)
VALUES (@b1, '3B', 3, 2, 780, 'Occupied');
SET @u1 = LAST_INSERT_ID();
INSERT INTO Unit (BuildingID, UnitNumber, Floor, Bedrooms, SquareFeet, OccupancyStatus)
VALUES (@b1, '5D', 5, 1, 610, 'Occupied');
SET @u2 = LAST_INSERT_ID();
INSERT INTO Unit (BuildingID, UnitNumber, Floor, Bedrooms, SquareFeet, OccupancyStatus)
VALUES (@b2, '2A', 2, 2, 820, 'Occupied');
SET @u3 = LAST_INSERT_ID();

INSERT INTO Tenant (FirstName, LastName, Email, Phone, PreferredLanguage, PortalUsername, VulnerableOccupant)
VALUES ('Rosa', 'Alvarez', 'r.alvarez@mail.example', '718-555-0411', 'Spanish', 'ralvarez', TRUE);
SET @t1 = LAST_INSERT_ID();
INSERT INTO Tenant (FirstName, LastName, Email, Phone, PreferredLanguage, PortalUsername, VulnerableOccupant)
VALUES ('Kofi', 'Mensah', 'k.mensah@mail.example', '718-555-0412', 'English', 'kmensah', FALSE);
SET @t2 = LAST_INSERT_ID();
INSERT INTO Tenant (FirstName, LastName, Email, Phone, PreferredLanguage, PortalUsername, VulnerableOccupant)
VALUES ('Nadia', 'Haddad', 'n.haddad@mail.example', '718-555-0413', 'Arabic', 'nhaddad', FALSE);
SET @t3 = LAST_INSERT_ID();

INSERT INTO Lease (UnitID, StartDate, EndDate, MonthlyRent, IsRentStabilized, LeaseStatus)
VALUES (@u1, '2026-08-01', '2027-07-31', 1650.00, TRUE, 'Active');
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole) VALUES (LAST_INSERT_ID(), @t1, 'Primary');
INSERT INTO Lease (UnitID, StartDate, EndDate, MonthlyRent, IsRentStabilized, LeaseStatus)
VALUES (@u2, '2026-09-01', '2027-08-31', 1480.00, TRUE, 'Active');
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole) VALUES (LAST_INSERT_ID(), @t2, 'Primary');
INSERT INTO Lease (UnitID, StartDate, EndDate, MonthlyRent, IsRentStabilized, LeaseStatus)
VALUES (@u3, '2026-07-01', '2027-06-30', 1720.00, FALSE, 'Active');
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole) VALUES (LAST_INSERT_ID(), @t3, 'Primary');

-- Check
SELECT t.PortalUsername, b.StreetAddress, u.UnitNumber, l.LeaseStatus
FROM Tenant t
JOIN LeaseTenant lt ON lt.TenantID = t.TenantID
JOIN Lease l ON l.LeaseID = lt.LeaseID
JOIN Unit u ON u.UnitID = l.UnitID
JOIN Building b ON b.BuildingID = u.BuildingID
WHERE b.BIN IN ('2900001', '2900002');
