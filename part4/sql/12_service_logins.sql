-- Service logins for the web app: rename the Part 3 logins after the role
-- they serve (RENAME USER keeps the password and all grants), and add a
-- restricted login for the tenant pages. Run once as admin, then set a
-- real password with ALTER USER.
RENAME USER 'dreyes' @'%' TO 'app_coordinator' @'%',
'twalsh' @'%' TO 'app_technician' @'%';
GRANT pm_coordinator TO 'app_coordinator' @'%';
GRANT pm_technician TO 'app_technician' @'%';
SET DEFAULT ROLE ALL TO 'app_coordinator' @'%',
    'app_technician' @'%';
-- Tenant pages: read the tenant's lease, unit and building, and file requests
CREATE ROLE IF NOT EXISTS pm_tenant;
GRANT SELECT ON pm_ods.Building TO pm_tenant;
GRANT SELECT ON pm_ods.Unit TO pm_tenant;
GRANT SELECT ON pm_ods.Lease TO pm_tenant;
GRANT SELECT ON pm_ods.LeaseTenant TO pm_tenant;
GRANT SELECT ON pm_ods.Tenant TO pm_tenant;
GRANT SELECT,
    INSERT ON pm_ods.RepairRequest TO pm_tenant;
CREATE USER IF NOT EXISTS 'app_tenant' @'%' IDENTIFIED BY 'Tenant#ChangeMe1';
GRANT pm_tenant TO 'app_tenant' @'%';
SET DEFAULT ROLE ALL TO 'app_tenant' @'%';