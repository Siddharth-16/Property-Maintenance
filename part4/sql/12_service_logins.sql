-- =====================================================================
-- Part IV - app logins become service accounts (run once, as admin)
-- Part III created the app's logins under people's names (dreyes, twalsh).
-- The app holds these credentials, not the people, so Part IV renames them
-- after the role they serve. RENAME USER keeps the password, the role
-- grants and every privilege. The pipeline logins (ml_job, etl_loader)
-- already follow this pattern and stay as they are.
-- =====================================================================
RENAME USER 'dreyes'@'%' TO 'app_coordinator'@'%',
            'twalsh'@'%' TO 'app_technician'@'%';

-- Repeat the role grants and default roles; harmless if RENAME USER already
-- carried them over
GRANT pm_coordinator TO 'app_coordinator'@'%';
GRANT pm_technician  TO 'app_technician'@'%';
SET DEFAULT ROLE ALL TO 'app_coordinator'@'%', 'app_technician'@'%';

-- Checks (take a screenshot)
SELECT user, host FROM mysql.user
WHERE user IN ('app_coordinator', 'app_technician', 'ml_job', 'etl_loader', 'dreyes', 'twalsh')
ORDER BY user;
SHOW GRANTS FOR 'app_coordinator'@'%';
SHOW GRANTS FOR 'app_technician'@'%';
