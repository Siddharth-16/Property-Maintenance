USE pm_ods;

-- Tenant pages: read the tenant's lease, unit and building, and file requests
CREATE ROLE IF NOT EXISTS pm_tenant;
GRANT SELECT ON pm_ods.Building    TO pm_tenant;
GRANT SELECT ON pm_ods.Unit        TO pm_tenant;
GRANT SELECT ON pm_ods.Lease       TO pm_tenant;
GRANT SELECT ON pm_ods.LeaseTenant TO pm_tenant;
GRANT SELECT ON pm_ods.Tenant      TO pm_tenant;
GRANT SELECT, INSERT ON pm_ods.RepairRequest TO pm_tenant;

CREATE USER IF NOT EXISTS 'app_tenant'@'%' IDENTIFIED BY 'Tenant#ChangeMe1';
GRANT pm_tenant TO 'app_tenant'@'%';
SET DEFAULT ROLE ALL TO 'app_tenant'@'%';
