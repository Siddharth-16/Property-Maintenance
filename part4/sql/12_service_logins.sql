-- Renaming the application logins to service accounts
RENAME USER 'dreyes' @'%' TO 'app_coordinator' @'%',
'twalsh' @'%' TO 'app_technician' @'%';
GRANT pm_coordinator TO 'app_coordinator' @'%';
GRANT pm_technician TO 'app_technician' @'%';
SET DEFAULT ROLE ALL TO 'app_coordinator' @'%',
    'app_technician' @'%';