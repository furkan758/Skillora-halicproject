-- Run with the installation administrator. Runtime login must have only the app role.
SHOW GRANTS FOR 'skillora_app'@'%';
SELECT GRANTEE,TABLE_NAME,PRIVILEGE_TYPE FROM information_schema.TABLE_PRIVILEGES
WHERE GRANTEE="'skillora_app'@'%'" ORDER BY TABLE_NAME,PRIVILEGE_TYPE;
-- Automated live proof: tests/test_sql_api.py creates a temporary runtime login,
-- writes through usp_SaveFolder, verifies direct SCENARIOS UPDATE is denied, then removes that login.
