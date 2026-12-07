-- Installation administrator only. Runtime role has SELECT and procedure EXECUTE, no table DML.
CREATE ROLE IF NOT EXISTS 'skillora_app'@'%';
GRANT SELECT ON DEPARTMENTS TO 'skillora_app'@'%';
GRANT SELECT ON FOLDERS TO 'skillora_app'@'%';
GRANT SELECT ON SKILLS TO 'skillora_app'@'%';
GRANT SELECT ON EMPLOYEES TO 'skillora_app'@'%';
GRANT SELECT ON EMPLOYEE_SKILLS TO 'skillora_app'@'%';
GRANT SELECT ON SCENARIOS TO 'skillora_app'@'%';
GRANT SELECT ON SCENARIO_REQUIREMENTS TO 'skillora_app'@'%';
GRANT SELECT ON SCENARIO_ASSIGNMENTS TO 'skillora_app'@'%';
GRANT SELECT ON SCENARIO_DOCUMENTS TO 'skillora_app'@'%';
GRANT SELECT ON DOCUMENT_COUNTERS TO 'skillora_app'@'%';
GRANT SELECT ON SKILLORA_EMPLOYEE_CLOCK TO 'skillora_app'@'%';
-- Prior scripts grant view SELECT and procedure EXECUTE. Assign the role with scripts.create_app_user.


-- Application roles can execute routines without seeing their INFORMATION_SCHEMA rows.
-- A definer-scoped read-only probe checks metadata without granting SHOW_ROUTINE globally.
DELIMITER $$
DROP PROCEDURE IF EXISTS usp_ApplicationReadiness$$
CREATE PROCEDURE usp_ApplicationReadiness()
SQL SECURITY DEFINER
READS SQL DATA
BEGIN
    SELECT CASE WHEN
      (SELECT COUNT(*) FROM information_schema.VIEWS WHERE TABLE_SCHEMA=DATABASE()
        AND LOWER(TABLE_NAME) IN ('vw_employee_skills','vw_skill_catalog','vw_folder_catalog',
          'vw_scenario_summary','vw_scenario_team_api','vw_document_register',
          'vw_analytics_departments','vw_analytics_skills','vw_analytics_demand',
          'vw_analytics_candidates','vw_analytics_scenarios'))=11
      AND (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE()
        AND LOWER(ROUTINE_NAME) IN ('usp_saveemployee','usp_scenariolifecycle','usp_issuedocument'))=3
      AND EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE()
        AND LOWER(TABLE_NAME)='employees' AND LOWER(COLUMN_NAME)='revision')
      AND EXISTS(SELECT 1 FROM information_schema.PARAMETERS WHERE SPECIFIC_SCHEMA=DATABASE()
        AND LOWER(SPECIFIC_NAME)='usp_saveemployee' AND LOWER(PARAMETER_NAME)='p_expectedversion')
    THEN 1 ELSE 0 END AS Ready;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE usp_ApplicationReadiness TO 'skillora_app'@'%';
