-- Sample data for the scored Bronx buildings: units, tenants and active
-- leases, completed work orders with the requests they resolved, and a few
-- open requests. Names and contact details are fictional.
USE pm_ods;
-- Tenants used by the sign-in page 
-- 2179 Washington Avenue (BIN 2900001) and 1405 Walton Avenue (BIN 2900002)
SET @b1 = (
        SELECT BuildingID
        FROM Building
        WHERE BIN = '2900001'
    );
SET @b2 = (
        SELECT BuildingID
        FROM Building
        WHERE BIN = '2900002'
    );
INSERT INTO Unit (
        BuildingID,
        UnitNumber,
        Floor,
        Bedrooms,
        SquareFeet,
        OccupancyStatus
    )
VALUES (@b1, '3B', 3, 2, 780, 'Occupied');
SET @u1 = LAST_INSERT_ID();
INSERT INTO Unit (
        BuildingID,
        UnitNumber,
        Floor,
        Bedrooms,
        SquareFeet,
        OccupancyStatus
    )
VALUES (@b1, '5D', 5, 1, 610, 'Occupied');
SET @u2 = LAST_INSERT_ID();
INSERT INTO Unit (
        BuildingID,
        UnitNumber,
        Floor,
        Bedrooms,
        SquareFeet,
        OccupancyStatus
    )
VALUES (@b2, '2A', 2, 2, 820, 'Occupied');
SET @u3 = LAST_INSERT_ID();
INSERT INTO Tenant (
        FirstName,
        LastName,
        Email,
        Phone,
        PreferredLanguage,
        PortalUsername,
        VulnerableOccupant
    )
VALUES (
        'Rosa',
        'Alvarez',
        'r.alvarez@mail.example',
        '718-555-0411',
        'Spanish',
        'ralvarez',
        TRUE
    );
SET @t1 = LAST_INSERT_ID();
INSERT INTO Tenant (
        FirstName,
        LastName,
        Email,
        Phone,
        PreferredLanguage,
        PortalUsername,
        VulnerableOccupant
    )
VALUES (
        'Kofi',
        'Mensah',
        'k.mensah@mail.example',
        '718-555-0412',
        'English',
        'kmensah',
        FALSE
    );
SET @t2 = LAST_INSERT_ID();
INSERT INTO Tenant (
        FirstName,
        LastName,
        Email,
        Phone,
        PreferredLanguage,
        PortalUsername,
        VulnerableOccupant
    )
VALUES (
        'Nadia',
        'Haddad',
        'n.haddad@mail.example',
        '718-555-0413',
        'Arabic',
        'nhaddad',
        FALSE
    );
SET @t3 = LAST_INSERT_ID();
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        @u1,
        '2026-08-01',
        '2027-07-31',
        1650.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (LAST_INSERT_ID(), @t1, 'Primary');
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        @u2,
        '2026-09-01',
        '2027-08-31',
        1480.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (LAST_INSERT_ID(), @t2, 'Primary');
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        @u3,
        '2026-07-01',
        '2027-06-30',
        1720.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (LAST_INSERT_ID(), @t3, 'Primary');
-- Units
INSERT INTO Unit (
        BuildingID,
        UnitNumber,
        Floor,
        Bedrooms,
        SquareFeet,
        OccupancyStatus
    )
SELECT b.BuildingID,
    u.UnitNumber,
    u.Floor,
    u.Bedrooms,
    u.SquareFeet,
    'Occupied'
FROM Building b
    JOIN (
        SELECT '1A' AS UnitNumber,
            1 AS Floor,
            1 AS Bedrooms,
            560 AS SquareFeet
        UNION ALL
        SELECT '2B',
            2,
            2,
            740
        UNION ALL
        SELECT '4C',
            4,
            3,
            910
    ) u
WHERE b.BIN BETWEEN '2900001' AND '2900010';
-- Tenants
INSERT INTO Tenant (
        FirstName,
        LastName,
        Email,
        Phone,
        PreferredLanguage,
        PortalUsername,
        VulnerableOccupant
    )
VALUES (
        'Marisol',
        'Vega',
        'm.vega@mail.example',
        '718-555-1500',
        'Spanish',
        'mvega',
        FALSE
    ),
    (
        'Darnell',
        'Brooks',
        'd.brooks@mail.example',
        '718-555-1501',
        'English',
        'dbrooks',
        FALSE
    ),
    (
        'Fatoumata',
        'Diallo',
        'f.diallo@mail.example',
        '718-555-1502',
        'French',
        'fdiallo',
        FALSE
    ),
    (
        'Hector',
        'Ramirez',
        'h.ramirez@mail.example',
        '718-555-1503',
        'Spanish',
        'hramirez',
        TRUE
    ),
    (
        'Grace',
        'Owusu',
        'g.owusu@mail.example',
        '718-555-1504',
        'English',
        'gowusu',
        FALSE
    ),
    (
        'Luis',
        'Fernandez',
        'l.fernandez@mail.example',
        '718-555-1505',
        'Spanish',
        'lfernandez',
        FALSE
    ),
    (
        'Aisha',
        'Rahman',
        'a.rahman@mail.example',
        '718-555-1506',
        'Bengali',
        'arahman',
        FALSE
    ),
    (
        'Victor',
        'Morales',
        'v.morales@mail.example',
        '718-555-1507',
        'Spanish',
        'vmorales',
        FALSE
    ),
    (
        'Keisha',
        'Johnson',
        'k.johnson@mail.example',
        '718-555-1508',
        'English',
        'kjohnson',
        FALSE
    ),
    (
        'Samuel',
        'Mensah',
        's.mensah@mail.example',
        '718-555-1509',
        'English',
        'smensah',
        FALSE
    ),
    (
        'Yolanda',
        'Cruz',
        'y.cruz@mail.example',
        '718-555-1510',
        'Spanish',
        'ycruz',
        TRUE
    ),
    (
        'Ibrahim',
        'Toure',
        'i.toure@mail.example',
        '718-555-1511',
        'French',
        'itoure',
        FALSE
    ),
    (
        'Carmen',
        'Ortega',
        'c.ortega@mail.example',
        '718-555-1512',
        'Spanish',
        'cortega',
        FALSE
    ),
    (
        'Andre',
        'Williams',
        'a.williams@mail.example',
        '718-555-1513',
        'English',
        'awilliams',
        FALSE
    ),
    (
        'Mei',
        'Lin',
        'm.lin@mail.example',
        '718-555-1514',
        'Chinese',
        'mlin',
        FALSE
    ),
    (
        'Jose',
        'Santiago',
        'j.santiago@mail.example',
        '718-555-1515',
        'Spanish',
        'jsantiago',
        FALSE
    ),
    (
        'Precious',
        'Adeyemi',
        'p.adeyemi@mail.example',
        '718-555-1516',
        'English',
        'padeyemi',
        FALSE
    ),
    (
        'Ricardo',
        'Pena',
        'r.pena@mail.example',
        '718-555-1517',
        'Spanish',
        'rpena',
        TRUE
    ),
    (
        'Tanya',
        'Freeman',
        't.freeman@mail.example',
        '718-555-1518',
        'English',
        'tfreeman',
        FALSE
    ),
    (
        'Omar',
        'Khalil',
        'o.khalil@mail.example',
        '718-555-1519',
        'Arabic',
        'okhalil',
        FALSE
    ),
    (
        'Lucia',
        'Reyes',
        'l.reyes@mail.example',
        '718-555-1520',
        'Spanish',
        'lreyes',
        FALSE
    ),
    (
        'Kwame',
        'Asante',
        'k.asante@mail.example',
        '718-555-1521',
        'English',
        'kasante',
        FALSE
    ),
    (
        'Elena',
        'Rosario',
        'e.rosario@mail.example',
        '718-555-1522',
        'Spanish',
        'erosario',
        FALSE
    ),
    (
        'Malik',
        'Harris',
        'm.harris@mail.example',
        '718-555-1523',
        'English',
        'mharris',
        FALSE
    ),
    (
        'Ana',
        'Batista',
        'a.batista@mail.example',
        '718-555-1524',
        'Spanish',
        'abatista',
        TRUE
    ),
    (
        'Jamal',
        'Carter',
        'j.carter@mail.example',
        '718-555-1525',
        'English',
        'jcarter',
        FALSE
    ),
    (
        'Rosa',
        'Delgado',
        'r.delgado@mail.example',
        '718-555-1526',
        'Spanish',
        'rdelgado',
        FALSE
    ),
    (
        'Ming',
        'Zhao',
        'm.zhao@mail.example',
        '718-555-1527',
        'Chinese',
        'mzhao',
        FALSE
    ),
    (
        'Patricia',
        'Nunez',
        'p.nunez@mail.example',
        '718-555-1528',
        'Spanish',
        'pnunez',
        FALSE
    ),
    (
        'Dwayne',
        'Mitchell',
        'd.mitchell@mail.example',
        '718-555-1529',
        'English',
        'dmitchell',
        FALSE
    );
-- Active leases, one tenant each 
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '1A'
        ),
        '2026-03-01',
        '2027-02-28',
        1350.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mvega'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '2B'
        ),
        '2026-04-01',
        '2027-03-28',
        1387.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'dbrooks'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '4C'
        ),
        '2026-05-01',
        '2027-04-28',
        1424.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'fdiallo'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '1A'
        ),
        '2026-06-01',
        '2027-05-28',
        1461.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'hramirez'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '2B'
        ),
        '2026-07-01',
        '2027-06-28',
        1498.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'gowusu'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '4C'
        ),
        '2026-08-01',
        '2027-07-28',
        1535.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'lfernandez'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '1A'
        ),
        '2026-03-01',
        '2027-02-28',
        1572.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'arahman'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '2B'
        ),
        '2026-04-01',
        '2027-03-28',
        1609.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'vmorales'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '4C'
        ),
        '2026-05-01',
        '2027-04-28',
        1646.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'kjohnson'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '1A'
        ),
        '2026-06-01',
        '2027-05-28',
        1683.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'smensah'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '2B'
        ),
        '2026-07-01',
        '2027-06-28',
        1720.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'ycruz'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '4C'
        ),
        '2026-08-01',
        '2027-07-28',
        1757.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'itoure'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '1A'
        ),
        '2026-03-01',
        '2027-02-28',
        1794.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'cortega'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '2B'
        ),
        '2026-04-01',
        '2027-03-28',
        1831.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'awilliams'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '4C'
        ),
        '2026-05-01',
        '2027-04-28',
        1868.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mlin'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '1A'
        ),
        '2026-06-01',
        '2027-05-28',
        1905.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'jsantiago'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '2B'
        ),
        '2026-07-01',
        '2027-06-28',
        1942.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'padeyemi'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '4C'
        ),
        '2026-08-01',
        '2027-07-28',
        1379.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'rpena'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '1A'
        ),
        '2026-03-01',
        '2027-02-28',
        1416.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'tfreeman'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '2B'
        ),
        '2026-04-01',
        '2027-03-28',
        1453.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'okhalil'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '4C'
        ),
        '2026-05-01',
        '2027-04-28',
        1490.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'lreyes'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '1A'
        ),
        '2026-06-01',
        '2027-05-28',
        1527.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'kasante'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '2B'
        ),
        '2026-07-01',
        '2027-06-28',
        1564.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'erosario'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '4C'
        ),
        '2026-08-01',
        '2027-07-28',
        1601.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mharris'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '1A'
        ),
        '2026-03-01',
        '2027-02-28',
        1638.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'abatista'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '2B'
        ),
        '2026-04-01',
        '2027-03-28',
        1675.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'jcarter'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '4C'
        ),
        '2026-05-01',
        '2027-04-28',
        1712.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'rdelgado'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '1A'
        ),
        '2026-06-01',
        '2027-05-28',
        1749.00,
        FALSE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mzhao'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '2B'
        ),
        '2026-07-01',
        '2027-06-28',
        1786.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'pnunez'
        ),
        'Primary'
    );
INSERT INTO Lease (
        UnitID,
        StartDate,
        EndDate,
        MonthlyRent,
        IsRentStabilized,
        LeaseStatus
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '4C'
        ),
        '2026-08-01',
        '2027-07-28',
        1823.00,
        TRUE,
        'Active'
    );
INSERT INTO LeaseTenant (LeaseID, TenantID, TenantRole)
VALUES (
        LAST_INSERT_ID(),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'dmitchell'
        ),
        'Primary'
    );
-- Completed work orders with the requests they resolved 
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900001'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 1A',
        'BURNER_FAIL',
        '2026-10-03 08:00:00',
        '2026-10-03 08:00:00',
        '2026-10-03 15:00:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mvega'
        ),
        @wo,
        'Portal',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-03 08:00:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-03 08:00:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900001'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 2B',
        'DHW_FAIL',
        '2026-11-14 08:01:00',
        '2026-11-14 08:01:00',
        '2026-11-14 15:01:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'dbrooks'
        ),
        @wo,
        'Phone',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-14 08:01:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-14 08:01:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900001'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 4C',
        'LWCO_TRIP',
        '2026-10-25 08:02:00',
        '2026-10-25 08:02:00',
        '2026-10-25 15:02:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900001'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'fdiallo'
        ),
        @wo,
        'Portal',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-25 08:02:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-25 08:02:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900002'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 2B',
        'DHW_FAIL',
        '2026-11-08 08:07:00',
        '2026-11-08 08:07:00',
        '2026-11-08 15:03:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'gowusu'
        ),
        @wo,
        'Portal',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-08 08:07:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-08 08:07:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900002'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 4C',
        'LWCO_TRIP',
        '2026-10-19 08:08:00',
        '2026-10-19 08:08:00',
        '2026-10-19 15:04:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900002'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'lfernandez'
        ),
        @wo,
        'Phone',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-19 08:08:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-19 08:08:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900003'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 4C',
        'LWCO_TRIP',
        '2026-10-13 08:14:00',
        '2026-10-13 08:14:00',
        '2026-10-13 15:06:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'kjohnson'
        ),
        @wo,
        'Portal',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-13 08:14:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-13 08:14:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900003'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 1A',
        'NO_FUEL',
        '2026-11-24 08:15:00',
        '2026-11-24 08:15:00',
        '2026-11-24 15:07:00',
        'Fuel delivery missed; tank refilled and boiler restarted.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'arahman'
        ),
        @wo,
        'Phone',
        'No heat',
        'Boiler not running, building cold.',
        'Emergency',
        DATE_SUB('2026-11-24 08:15:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-24 08:15:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900004'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 1A',
        'NO_FUEL',
        '2026-11-18 08:21:00',
        '2026-11-18 08:21:00',
        '2026-11-18 15:09:00',
        'Fuel delivery missed; tank refilled and boiler restarted.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'smensah'
        ),
        @wo,
        'Portal',
        'No heat',
        'Boiler not running, building cold.',
        'Emergency',
        DATE_SUB('2026-11-18 08:21:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-18 08:21:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900004'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 2B',
        'BURNER_FAIL',
        '2026-10-05 08:22:00',
        '2026-10-05 08:22:00',
        '2026-10-05 15:10:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'ycruz'
        ),
        @wo,
        'Phone',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-05 08:22:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-05 08:22:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900004'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 4C',
        'DHW_FAIL',
        '2026-11-16 08:23:00',
        '2026-11-16 08:23:00',
        '2026-11-16 15:11:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'itoure'
        ),
        @wo,
        'Portal',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-16 08:23:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-16 08:23:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900005'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 2B',
        'BURNER_FAIL',
        '2026-10-23 08:28:00',
        '2026-10-23 08:28:00',
        '2026-10-23 15:12:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'awilliams'
        ),
        @wo,
        'Portal',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-23 08:28:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-23 08:28:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900005'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 4C',
        'DHW_FAIL',
        '2026-11-10 08:29:00',
        '2026-11-10 08:29:00',
        '2026-11-10 15:13:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900005'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mlin'
        ),
        @wo,
        'Phone',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-10 08:29:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-10 08:29:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900006'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 4C',
        'DHW_FAIL',
        '2026-11-04 08:35:00',
        '2026-11-04 08:35:00',
        '2026-11-04 15:15:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'rpena'
        ),
        @wo,
        'Portal',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-04 08:35:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-04 08:35:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900006'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 1A',
        'LWCO_TRIP',
        '2026-10-15 08:36:00',
        '2026-10-15 08:36:00',
        '2026-10-15 15:16:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'jsantiago'
        ),
        @wo,
        'Phone',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-15 08:36:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-15 08:36:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900007'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 1A',
        'LWCO_TRIP',
        '2026-10-09 08:42:00',
        '2026-10-09 08:42:00',
        '2026-10-09 15:18:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'tfreeman'
        ),
        @wo,
        'Portal',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-09 08:42:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-09 08:42:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900007'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 2B',
        'NO_FUEL',
        '2026-11-20 08:43:00',
        '2026-11-20 08:43:00',
        '2026-11-20 15:19:00',
        'Fuel delivery missed; tank refilled and boiler restarted.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'okhalil'
        ),
        @wo,
        'Phone',
        'No heat',
        'Boiler not running, building cold.',
        'Emergency',
        DATE_SUB('2026-11-20 08:43:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-20 08:43:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900007'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 4C',
        'BURNER_FAIL',
        '2026-10-07 08:44:00',
        '2026-10-07 08:44:00',
        '2026-10-07 15:20:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'lreyes'
        ),
        @wo,
        'Portal',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-07 08:44:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-07 08:44:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900008'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 2B',
        'NO_FUEL',
        '2026-11-14 08:49:00',
        '2026-11-14 08:49:00',
        '2026-11-14 15:21:00',
        'Fuel delivery missed; tank refilled and boiler restarted.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'erosario'
        ),
        @wo,
        'Portal',
        'No heat',
        'Boiler not running, building cold.',
        'Emergency',
        DATE_SUB('2026-11-14 08:49:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-14 08:49:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900008'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 4C',
        'BURNER_FAIL',
        '2026-10-25 08:50:00',
        '2026-10-25 08:50:00',
        '2026-10-25 15:22:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900008'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mharris'
        ),
        @wo,
        'Phone',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-25 08:50:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-25 08:50:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900009'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 4C',
        'BURNER_FAIL',
        '2026-10-19 08:56:00',
        '2026-10-19 08:56:00',
        '2026-10-19 15:24:00',
        'Burner locked out; cleaned flame sensor and reset.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'rdelgado'
        ),
        @wo,
        'Portal',
        'No heat',
        'Radiators cold in the whole apartment since this morning.',
        'Emergency',
        DATE_SUB('2026-10-19 08:56:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-19 08:56:00', 4.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900009'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 1A',
        'DHW_FAIL',
        '2026-11-06 08:57:00',
        '2026-11-06 08:57:00',
        '2026-11-06 15:25:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'abatista'
        ),
        @wo,
        'Phone',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-06 08:57:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-06 08:57:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900010'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '1A'
        ),
        'Repair request',
        1,
        'Corrective',
        'High',
        'Completed',
        'No hot water - unit 1A',
        'DHW_FAIL',
        '2026-11-24 08:03:00',
        '2026-11-24 08:03:00',
        '2026-11-24 15:27:00',
        'Replaced faulty aquastat on the hot-water coil.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'mzhao'
        ),
        @wo,
        'Portal',
        'No hot water',
        'No hot water in kitchen or bathroom.',
        'Urgent',
        DATE_SUB('2026-11-24 08:03:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-24 08:03:00', 2.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900010'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '2B'
        ),
        'Repair request',
        1,
        'Corrective',
        'Normal',
        'Completed',
        'Low heat - unit 2B',
        'LWCO_TRIP',
        '2026-10-11 08:04:00',
        '2026-10-11 08:04:00',
        '2026-10-11 15:28:00',
        'Low-water cutoff tripping; flushed and refilled boiler.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'pnunez'
        ),
        @wo,
        'Phone',
        'Low heat',
        'Heat comes on but rooms stay cold at night.',
        'Routine',
        DATE_SUB('2026-10-11 08:04:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 2, 'Lead', '2026-10-11 08:04:00', 3.50);
INSERT INTO WorkOrder (
        BuildingID,
        UnitID,
        Origin,
        CreatedByStaffID,
        WorkType,
        Priority,
        WOStatus,
        ProblemSummary,
        FailureCode,
        CreatedAt,
        ScheduledFor,
        CompletedAt,
        ResolutionNotes
    )
VALUES (
        (
            SELECT BuildingID
            FROM Building
            WHERE BIN = '2900010'
        ),
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '4C'
        ),
        'Repair request',
        1,
        'Corrective',
        'Emergency',
        'Completed',
        'No heat - unit 4C',
        'NO_FUEL',
        '2026-11-22 08:05:00',
        '2026-11-22 08:05:00',
        '2026-11-22 15:29:00',
        'Fuel delivery missed; tank refilled and boiler restarted.'
    );
SET @wo = LAST_INSERT_ID();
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
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900010'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'dmitchell'
        ),
        @wo,
        'Portal',
        'No heat',
        'Boiler not running, building cold.',
        'Emergency',
        DATE_SUB('2026-11-22 08:05:00', INTERVAL 2 HOUR),
        'Closed'
    );
INSERT INTO WorkOrderAssignment (
        WorkOrderID,
        TechnicianID,
        AssignmentRole,
        AssignedAt,
        HoursWorked
    )
VALUES (@wo, 1, 'Lead', '2026-11-22 08:05:00', 4.50);
-- Open requests not yet on a work order 
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'smensah'
        ),
        'Portal',
        'No heat',
        'No heat in the apartment since last night, radiators are cold.',
        'Emergency',
        '2026-12-17 22:40:00'
    );
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900004'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'itoure'
        ),
        'Portal',
        'Low heat',
        'Heat is very weak on the top floor.',
        'Urgent',
        '2026-12-18 07:15:00'
    );
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900003'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'vmorales'
        ),
        'Portal',
        'No hot water',
        'Only cold water in the shower this morning.',
        'Urgent',
        '2026-12-18 06:50:00'
    );
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900007'
                AND u.UnitNumber = '1A'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'tfreeman'
        ),
        'Portal',
        'Low heat',
        'Bedroom radiator barely warm.',
        'Routine',
        '2026-12-16 19:05:00'
    );
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900009'
                AND u.UnitNumber = '2B'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'jcarter'
        ),
        'Portal',
        'Leak',
        'Water leaking from the radiator valve.',
        'Routine',
        '2026-12-15 10:30:00'
    );
INSERT INTO RepairRequest (
        UnitID,
        TenantID,
        Channel,
        Category,
        Description,
        Urgency,
        SubmittedAt
    )
VALUES (
        (
            SELECT u.UnitID
            FROM Unit u
                JOIN Building b ON b.BuildingID = u.BuildingID
            WHERE b.BIN = '2900006'
                AND u.UnitNumber = '4C'
        ),
        (
            SELECT TenantID
            FROM Tenant
            WHERE PortalUsername = 'rpena'
        ),
        'Portal',
        'No heat',
        'Radiators cold since this afternoon.',
        'Urgent',
        '2026-12-17 16:20:00'
    );
CALL sp_refresh_building_risk_summary();