-- Disposable project schema only, after validate.sql. Run as the installation administrator.
-- The locked application role acts as the test routine's definer. No test login or password is created.
-- Setting a different DEFINER requires the MySQL administration privilege SET_ANY_DEFINER.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS test_SkilloraRole$$
CREATE DEFINER = 'skillora_app'@'%' PROCEDURE test_SkilloraRole()
SQL SECURITY DEFINER
BEGIN
    DECLARE v_denied BOOLEAN DEFAULT FALSE;
    DECLARE v_employee INT;
    SELECT SkillID, TeamMemberCount FROM vw_SKILL_CATALOG WHERE SkillID=29;
    CALL usp_RankedCandidates(29,1,1,'[]');
    SELECT MIN(ID) INTO v_employee FROM vw_EMPLOYEE_SKILLS
    WHERE SkillID=29 AND FirstName='Alpha' AND LastName='Test' AND IsAvailable=1
          AND EmployeeIsActive=1 AND AssignmentIsActive=1 AND SkillIsActive=1 AND ProficiencyLevel IS NOT NULL;
    IF v_employee IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51991, MESSAGE_TEXT = 'Missing permission fixture. Run validate.sql in the test schema first.';
    END IF;
    CALL usp_SaveScenario('Permission test','Permission test','',1,1,
         '[{"skillId":29,"count":1}]', JSON_ARRAY(JSON_OBJECT('employeeId',v_employee,'skillId',29)),NULL,NULL);
    SET v_denied = FALSE;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1142, 1143 SET v_denied = TRUE;
        UPDATE SCENARIOS SET RequiredPeople = RequiredPeople WHERE 1 = 0;
    END;
    IF NOT v_denied THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51990, MESSAGE_TEXT = 'App role unexpectedly has direct UPDATE on SCENARIOS.';
    END IF;
    SET v_denied = FALSE;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1142, 1143 SET v_denied = TRUE;
        UPDATE SCENARIO_REQUIREMENTS SET RequiredCount = RequiredCount WHERE 1 = 0;
    END;
    IF NOT v_denied THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51990, MESSAGE_TEXT = 'App role unexpectedly has direct UPDATE on SCENARIO_REQUIREMENTS.';
    END IF;
    SET v_denied = FALSE;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1142, 1143 SET v_denied = TRUE;
        UPDATE SCENARIO_ASSIGNMENTS SET ProficiencyAtSelection = ProficiencyAtSelection WHERE 1 = 0;
    END;
    IF NOT v_denied THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51990, MESSAGE_TEXT = 'App role unexpectedly has direct UPDATE on SCENARIO_ASSIGNMENTS.';
    END IF;
    SELECT 'PASS: view reads, ranking and scenario save allowed. Direct updates to three scenario tables denied.' AS Result;
END$$
DELIMITER ;
GRANT EXECUTE ON PROCEDURE test_SkilloraRole TO 'skillora_app'@'%';
CALL test_SkilloraRole();
REVOKE EXECUTE ON PROCEDURE test_SkilloraRole FROM 'skillora_app'@'%';
DROP PROCEDURE test_SkilloraRole;
