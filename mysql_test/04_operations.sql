-- Core project operations. All writes lock the protected default folder until COMMIT.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
-- Match the project's 10-second write-lock timeout. InnoDB releases the row lock at commit or rollback.
DROP PROCEDURE IF EXISTS skillora_lock_project$$
CREATE PROCEDURE skillora_lock_project(OUT p_default_id INT)
BEGIN
    DECLARE v_old_timeout INT DEFAULT @@SESSION.innodb_lock_wait_timeout;
    DECLARE EXIT HANDLER FOR 1205
    BEGIN
        SET SESSION innodb_lock_wait_timeout = v_old_timeout;
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51021, MESSAGE_TEXT = 'Could not obtain the database write lock.';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET SESSION innodb_lock_wait_timeout = v_old_timeout;
        RESIGNAL;
    END;
    SET SESSION innodb_lock_wait_timeout = 10;
    SET p_default_id = NULL;
    SELECT FolderID INTO p_default_id FROM FOLDERS WHERE IsDefault = 1 FOR UPDATE;
    SET SESSION innodb_lock_wait_timeout = v_old_timeout;
    IF p_default_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51023, MESSAGE_TEXT = 'The Unsorted folder is missing.';
    END IF;
END$$

-- Parse integer text before MySQL can round or truncate JSON numbers.
DROP FUNCTION IF EXISTS skillora_int$$
CREATE FUNCTION skillora_int(p_value LONGTEXT) RETURNS INT
DETERMINISTIC NO SQL
BEGIN
    DECLARE v_digits LONGTEXT;
    DECLARE v_number BIGINT;
    SET p_value = TRIM(p_value);
    IF p_value IS NULL OR NOT REGEXP_LIKE(p_value, '^[+-]?[0-9]+$') THEN RETURN NULL; END IF;
    SET v_digits = TRIM(LEADING '0' FROM TRIM(LEADING '+' FROM TRIM(LEADING '-' FROM p_value)));
    IF CHAR_LENGTH(v_digits) > 10 THEN RETURN NULL; END IF;
    IF v_digits = '' THEN RETURN 0; END IF;
    SET v_number = CAST(v_digits AS SIGNED) * IF(LEFT(p_value, 1) = '-', -1, 1);
    IF v_number NOT BETWEEN -2147483648 AND 2147483647 THEN RETURN NULL; END IF;
    RETURN v_number;
END$$

DROP TRIGGER IF EXISTS tr_FOLDERS_ProtectUnsorted_Update$$
CREATE TRIGGER tr_FOLDERS_ProtectUnsorted_Update BEFORE UPDATE ON FOLDERS
FOR EACH ROW
BEGIN
    IF OLD.IsDefault = 1 AND (NEW.FolderID <> OLD.FolderID OR NEW.IsDefault <> 1 OR NEW.IsActive <> 1 OR CAST(NEW.FolderName AS BINARY) <> CAST('Unsorted' AS BINARY)) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51010, MESSAGE_TEXT = 'The Unsorted folder cannot be removed, renamed or disabled.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_FOLDERS_ProtectUnsorted_Delete$$
CREATE TRIGGER tr_FOLDERS_ProtectUnsorted_Delete BEFORE DELETE ON FOLDERS
FOR EACH ROW
BEGIN
    IF OLD.IsDefault = 1 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51010, MESSAGE_TEXT = 'The Unsorted folder cannot be removed.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_SCENARIOS_ValidateSaved_INSERT$$
CREATE TRIGGER tr_SCENARIOS_ValidateSaved_INSERT AFTER INSERT ON SCENARIOS
FOR EACH ROW
BEGIN
    IF NEW.Status IN ('SAVED', 'ARCHIVED') AND (
        COALESCE((SELECT SUM(r.RequiredCount) FROM SCENARIO_REQUIREMENTS r
                  WHERE r.ScenarioID = NEW.ScenarioID), 0) <> NEW.RequiredPeople
        OR (SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a
            WHERE a.ScenarioID = NEW.ScenarioID) <> NEW.RequiredPeople
        OR EXISTS (SELECT 1 FROM SCENARIO_REQUIREMENTS r
                   WHERE r.ScenarioID = NEW.ScenarioID AND r.RequiredCount <>
                       (SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a
                        WHERE a.ScenarioID = r.ScenarioID AND a.SkillID = r.SkillID))
    ) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51011, MESSAGE_TEXT = 'A saved scenario must fill every quota with distinct employees.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_SCENARIOS_ValidateSaved_UPDATE$$
CREATE TRIGGER tr_SCENARIOS_ValidateSaved_UPDATE AFTER UPDATE ON SCENARIOS
FOR EACH ROW
BEGIN
    IF NEW.Status IN ('SAVED', 'ARCHIVED') AND (
        COALESCE((SELECT SUM(r.RequiredCount) FROM SCENARIO_REQUIREMENTS r
                  WHERE r.ScenarioID = NEW.ScenarioID), 0) <> NEW.RequiredPeople
        OR (SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a
            WHERE a.ScenarioID = NEW.ScenarioID) <> NEW.RequiredPeople
        OR EXISTS (SELECT 1 FROM SCENARIO_REQUIREMENTS r
                   WHERE r.ScenarioID = NEW.ScenarioID AND r.RequiredCount <>
                       (SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a
                        WHERE a.ScenarioID = r.ScenarioID AND a.SkillID = r.SkillID))
    ) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51011, MESSAGE_TEXT = 'A saved scenario must fill every quota with distinct employees.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_REQUIREMENTS_ProtectSaved_INSERT$$
CREATE TRIGGER tr_REQUIREMENTS_ProtectSaved_INSERT BEFORE INSERT ON SCENARIO_REQUIREMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (NEW.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_REQUIREMENTS_ProtectSaved_UPDATE$$
CREATE TRIGGER tr_REQUIREMENTS_ProtectSaved_UPDATE BEFORE UPDATE ON SCENARIO_REQUIREMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (OLD.ScenarioID, NEW.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_REQUIREMENTS_ProtectSaved_DELETE$$
CREATE TRIGGER tr_REQUIREMENTS_ProtectSaved_DELETE BEFORE DELETE ON SCENARIO_REQUIREMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (OLD.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_ASSIGNMENTS_ProtectSaved_INSERT$$
CREATE TRIGGER tr_ASSIGNMENTS_ProtectSaved_INSERT BEFORE INSERT ON SCENARIO_ASSIGNMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (NEW.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_ASSIGNMENTS_ProtectSaved_UPDATE$$
CREATE TRIGGER tr_ASSIGNMENTS_ProtectSaved_UPDATE BEFORE UPDATE ON SCENARIO_ASSIGNMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (OLD.ScenarioID, NEW.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$
DROP TRIGGER IF EXISTS tr_ASSIGNMENTS_ProtectSaved_DELETE$$
CREATE TRIGGER tr_ASSIGNMENTS_ProtectSaved_DELETE BEFORE DELETE ON SCENARIO_ASSIGNMENTS
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID IN (OLD.ScenarioID) AND Status IN ('SAVED','ARCHIVED') FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51012, MESSAGE_TEXT = 'Use usp_SaveScenario to change a saved scenario.';
    END IF;
END$$

DROP PROCEDURE IF EXISTS usp_DeleteFolder$$
CREATE PROCEDURE usp_DeleteFolder(IN p_FolderID INT)
BEGIN
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE v_default_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR 1568
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51020, MESSAGE_TEXT = 'Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx = TRUE;
    CALL skillora_lock_project(v_default_id);

    IF NOT EXISTS (SELECT 1 FROM FOLDERS WHERE FolderID = p_FolderID) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51022, MESSAGE_TEXT = 'Folder not found.';
    END IF;
    IF p_FolderID = v_default_id THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51010, MESSAGE_TEXT = 'The Unsorted folder cannot be removed.';
    END IF;
    UPDATE SKILLS SET FolderID = v_default_id WHERE FolderID = p_FolderID;
    DELETE FROM FOLDERS WHERE FolderID = p_FolderID;
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

DROP PROCEDURE IF EXISTS usp_DeleteSkill$$
CREATE PROCEDURE usp_DeleteSkill(IN p_SkillID INT, IN p_ConfirmAssignedRemoval BOOLEAN)
BEGIN
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE v_default_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR 1568
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51020, MESSAGE_TEXT = 'Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx = TRUE;
    CALL skillora_lock_project(v_default_id);

    IF NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID = p_SkillID) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51024, MESSAGE_TEXT = 'Skill not found.';
    END IF;
    IF COALESCE(p_ConfirmAssignedRemoval, 0) = 0 AND EXISTS (
        SELECT 1 FROM EMPLOYEE_SKILLS WHERE SkillID = p_SkillID AND IsActive = 1
    ) THEN
        SELECT e.EmployeeID, e.FirstName, e.LastName FROM EMPLOYEE_SKILLS es
        JOIN EMPLOYEES e ON e.EmployeeID = es.EmployeeID
        WHERE es.SkillID = p_SkillID AND es.IsActive = 1;
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51030, MESSAGE_TEXT = 'Assigned skill: review affected employees and confirm removal.';
    END IF;
    UPDATE EMPLOYEE_SKILLS SET IsActive = 0 WHERE SkillID = p_SkillID;
    UPDATE SKILLS SET IsActive = 0 WHERE SkillID = p_SkillID;
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

DROP PROCEDURE IF EXISTS usp_SaveScenario$$
CREATE PROCEDURE usp_SaveScenario(
    IN p_ClientName LONGTEXT, IN p_ProjectTitle LONGTEXT, IN p_ProjectBrief LONGTEXT,
    IN p_RequiredPeople INT, IN p_OnlyAvailable BOOLEAN,
    IN p_RequirementsJson LONGTEXT, IN p_AssignmentsJson LONGTEXT,
    IN p_ScenarioID INT, IN p_ExpectedVersion INT
)
BEGIN
    DECLARE v_old_base VARCHAR(200);
    DECLARE v_title VARCHAR(220);
    DECLARE v_sequence INT DEFAULT 1;
    DECLARE v_version INT;
    DECLARE v_status VARCHAR(12);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE v_default_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR 1568
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51020, MESSAGE_TEXT = 'Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx = TRUE;
    CALL skillora_lock_project(v_default_id);

    SET p_ClientName = TRIM(p_ClientName);
    SET p_ProjectTitle = TRIM(p_ProjectTitle);
    IF p_ClientName IS NULL OR CHAR_LENGTH(p_ClientName) NOT BETWEEN 1 AND 150
       OR p_ProjectTitle IS NULL OR CHAR_LENGTH(p_ProjectTitle) NOT BETWEEN 1 AND 200
       OR p_RequiredPeople IS NULL OR p_RequiredPeople NOT BETWEEN 1 AND 100
       OR p_OnlyAvailable IS NULL OR p_OnlyAvailable NOT IN (0,1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51040, MESSAGE_TEXT = 'Invalid scenario title, client or headcount.';
    END IF;
    IF COALESCE(JSON_VALID(p_RequirementsJson),0) = 0 OR COALESCE(JSON_VALID(p_AssignmentsJson),0) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51041, MESSAGE_TEXT = 'Requirements and assignments must be JSON arrays.';
    END IF;
    IF JSON_TYPE(p_RequirementsJson) <> 'ARRAY' OR JSON_TYPE(p_AssignmentsJson) <> 'ARRAY' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51041, MESSAGE_TEXT = 'Requirements and assignments must be JSON arrays.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_RequirementsJson, '$[*]' COLUMNS (
            skill JSON PATH '$.skillId', quota JSON PATH '$.count')) AS j
               WHERE skillora_int(JSON_UNQUOTE(j.skill)) IS NULL
                  OR COALESCE(skillora_int(JSON_UNQUOTE(j.quota)),0) NOT BETWEEN 1 AND 100) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51042, MESSAGE_TEXT = 'Invalid skill ID or quota.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_RequirementsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', RequiredCount INT PATH '$.count')) AS r
               HAVING COUNT(*) <> COUNT(DISTINCT r.SkillID) OR COALESCE(SUM(r.RequiredCount),0) <> p_RequiredPeople) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51042, MESSAGE_TEXT = 'Unique skill quotas must total the requested headcount.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_AssignmentsJson, '$[*]' COLUMNS (
            employee JSON PATH '$.employeeId', skill JSON PATH '$.skillId')) AS j
               WHERE skillora_int(JSON_UNQUOTE(j.employee)) IS NULL OR skillora_int(JSON_UNQUOTE(j.skill)) IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51043, MESSAGE_TEXT = 'Invalid employee or skill ID.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_AssignmentsJson, '$[*]' COLUMNS (
            EmployeeID INT PATH '$.employeeId', SkillID INT PATH '$.skillId')) AS a
               HAVING COUNT(DISTINCT a.EmployeeID) <> COUNT(*) OR COUNT(*) <> p_RequiredPeople)
       OR EXISTS (SELECT 1 FROM JSON_TABLE(p_RequirementsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', RequiredCount INT PATH '$.count')) AS r
                  LEFT JOIN JSON_TABLE(p_AssignmentsJson, '$[*]' COLUMNS (
            EmployeeID INT PATH '$.employeeId', SkillID INT PATH '$.skillId')) AS a ON a.SkillID = r.SkillID
                  GROUP BY r.SkillID, r.RequiredCount HAVING COUNT(a.EmployeeID) <> r.RequiredCount) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51043, MESSAGE_TEXT = 'Every quota requires distinct, fully selected employees.';
    END IF;

    IF p_ScenarioID IS NOT NULL THEN
        SELECT BaseTitle, ProjectTitle, TitleSequence, Version, Status
        INTO v_old_base, v_title, v_sequence, v_version, v_status
        FROM SCENARIOS WHERE ScenarioID = p_ScenarioID FOR UPDATE;
        IF v_version IS NULL THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51044, MESSAGE_TEXT = 'Scenario not found.'; END IF;
        IF NOT (p_ExpectedVersion <=> v_version) THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51045, MESSAGE_TEXT = 'Scenario changed. Reload before saving again.'; END IF;
        IF v_status = 'ARCHIVED' THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51046, MESSAGE_TEXT = 'Archived scenarios cannot be edited.'; END IF;
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_RequirementsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', RequiredCount INT PATH '$.count')) AS r
               LEFT JOIN SKILLS s ON s.SkillID = r.SkillID AND s.IsActive = 1
               LEFT JOIN FOLDERS f ON f.FolderID = s.FolderID AND f.IsActive = 1
               WHERE f.FolderID IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51047, MESSAGE_TEXT = 'A required skill is missing or inactive.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_AssignmentsJson, '$[*]' COLUMNS (
            EmployeeID INT PATH '$.employeeId', SkillID INT PATH '$.skillId')) AS a
               LEFT JOIN EMPLOYEE_SKILLS es ON es.EmployeeID = a.EmployeeID AND es.SkillID = a.SkillID
               LEFT JOIN EMPLOYEES e ON e.EmployeeID = a.EmployeeID
               WHERE es.EmployeeSkillID IS NULL OR es.IsActive = 0 OR es.ProficiencyLevel IS NULL
                  OR e.IsActive = 0 OR (p_OnlyAvailable = 1 AND e.IsAvailable = 0)) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51048, MESSAGE_TEXT = 'A selected employee is unavailable, unassessed or ineligible.';
    END IF;

    IF p_ScenarioID IS NULL OR CAST(v_old_base AS BINARY) <> CAST(p_ProjectTitle AS BINARY) THEN
        SET v_sequence = 1;
        SET v_title = p_ProjectTitle;
        WHILE EXISTS (SELECT 1 FROM SCENARIOS WHERE TitleKey = LOWER(v_title) COLLATE utf8mb4_0900_as_ci
                      AND (p_ScenarioID IS NULL OR ScenarioID <> p_ScenarioID)) DO
            SET v_sequence = v_sequence + 1;
            SET v_title = CONCAT(p_ProjectTitle, ' (', v_sequence, ')');
        END WHILE;
    END IF;
    IF p_ScenarioID IS NULL THEN
        INSERT INTO SCENARIOS (ClientName, BaseTitle, ProjectTitle, TitleSequence, ProjectBrief, RequiredPeople, OnlyAvailable)
        VALUES (p_ClientName, p_ProjectTitle, v_title, v_sequence, COALESCE(p_ProjectBrief,''), p_RequiredPeople, p_OnlyAvailable);
        SET p_ScenarioID = LAST_INSERT_ID();
    ELSE
        UPDATE SCENARIOS SET Status = 'DRAFT' WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_ASSIGNMENTS WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_REQUIREMENTS WHERE ScenarioID = p_ScenarioID;
        UPDATE SCENARIOS SET ClientName = p_ClientName, BaseTitle = p_ProjectTitle, ProjectTitle = v_title,
            TitleSequence = v_sequence, ProjectBrief = COALESCE(p_ProjectBrief,''), RequiredPeople = p_RequiredPeople,
            OnlyAvailable = p_OnlyAvailable, Version = Version + 1, UpdatedAt = UTC_TIMESTAMP()
        WHERE ScenarioID = p_ScenarioID;
    END IF;
    INSERT INTO SCENARIO_REQUIREMENTS (ScenarioID, SkillID, RequiredCount)
    SELECT p_ScenarioID, r.SkillID, r.RequiredCount FROM JSON_TABLE(p_RequirementsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', RequiredCount INT PATH '$.count')) AS r;
    INSERT INTO SCENARIO_ASSIGNMENTS (ScenarioID, EmployeeID, SkillID, ProficiencyAtSelection)
    SELECT p_ScenarioID, a.EmployeeID, a.SkillID, es.ProficiencyLevel FROM JSON_TABLE(p_AssignmentsJson, '$[*]' COLUMNS (
            EmployeeID INT PATH '$.employeeId', SkillID INT PATH '$.skillId')) AS a
    JOIN EMPLOYEE_SKILLS es ON es.EmployeeID = a.EmployeeID AND es.SkillID = a.SkillID;

    UPDATE SCENARIOS SET Status = 'SAVED' WHERE ScenarioID = p_ScenarioID;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT * FROM vw_SCENARIO_SUMMARY WHERE ScenarioID = p_ScenarioID;
END$$

DROP PROCEDURE IF EXISTS skillora_candidate_page$$
CREATE PROCEDURE skillora_candidate_page(
    IN p_SkillID INT, IN p_OnlyAvailable BOOLEAN, IN p_Page INT,
    IN p_ExcludedEmployeeIDsJson LONGTEXT, OUT p_rows JSON
)
BEGIN
    IF p_Page IS NULL OR p_Page < 1 OR p_OnlyAvailable IS NULL OR p_OnlyAvailable NOT IN (0,1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51050, MESSAGE_TEXT = 'Invalid page or availability filter.';
    END IF;
    IF COALESCE(JSON_VALID(p_ExcludedEmployeeIDsJson),0) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51051, MESSAGE_TEXT = 'Excluded employee IDs must be a JSON array.';
    END IF;
    IF JSON_TYPE(p_ExcludedEmployeeIDsJson) <> 'ARRAY'
       OR EXISTS (SELECT 1 FROM JSON_TABLE(p_ExcludedEmployeeIDsJson, '$[*]' COLUMNS (raw_id JSON PATH '$')) AS x
                  WHERE skillora_int(JSON_UNQUOTE(x.raw_id)) IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51051, MESSAGE_TEXT = 'Excluded employee IDs must be integers in an array.';
    END IF;
    WITH ranked_people AS (
        SELECT e.EmployeeID, e.FirstName, e.LastName, e.IsAvailable,
               es.ProficiencyLevel, es.ProficiencyLevel * 20 AS Compatibility,
               ROW_NUMBER() OVER (ORDER BY es.ProficiencyLevel DESC, e.FirstName, e.LastName, e.EmployeeID) AS SortPosition,
               COUNT(*) OVER () AS TotalCandidates
        FROM EMPLOYEE_SKILLS es
        JOIN EMPLOYEES e ON e.EmployeeID = es.EmployeeID AND e.IsActive = 1
        JOIN SKILLS s ON s.SkillID = es.SkillID AND s.IsActive = 1
        JOIN FOLDERS f ON f.FolderID = s.FolderID AND f.IsActive = 1
        WHERE es.SkillID = p_SkillID AND es.IsActive = 1 AND es.ProficiencyLevel BETWEEN 1 AND 5
          AND (p_OnlyAvailable = 0 OR e.IsAvailable = 1)
          AND NOT EXISTS (SELECT 1 FROM JSON_TABLE(p_ExcludedEmployeeIDsJson, '$[*]' COLUMNS (ID INT PATH '$')) AS x
                          WHERE x.ID = e.EmployeeID)
    )
    SELECT COALESCE(JSON_ARRAYAGG(JSON_OBJECT(
        'EmployeeID', EmployeeID, 'FirstName', FirstName, 'LastName', LastName,
        'IsAvailable', IsAvailable, 'ProficiencyLevel', ProficiencyLevel, 'Compatibility', Compatibility,
        'Position', SortPosition, 'TotalCandidates', TotalCandidates)), JSON_ARRAY())
    INTO p_rows FROM ranked_people
    WHERE SortPosition BETWEEN (p_Page - 1) * 5 + 1 AND p_Page * 5;
END$$

DROP PROCEDURE IF EXISTS usp_RankedCandidates$$
CREATE PROCEDURE usp_RankedCandidates(
    IN p_SkillID INT, IN p_OnlyAvailable BOOLEAN, IN p_Page INT,
    IN p_ExcludedEmployeeIDsJson LONGTEXT
)
BEGIN
    DECLARE v_rows JSON;
    CALL skillora_candidate_page(p_SkillID, p_OnlyAvailable, p_Page, p_ExcludedEmployeeIDsJson, v_rows);
    SELECT c.* FROM JSON_TABLE(v_rows, '$[*]' COLUMNS (
        `EmployeeID` INT PATH '$.EmployeeID',
        `FirstName` VARCHAR(100) PATH '$.FirstName',
        `LastName` VARCHAR(100) PATH '$.LastName',
        `IsAvailable` INT PATH '$.IsAvailable',
        `ProficiencyLevel` INT PATH '$.ProficiencyLevel',
        `Compatibility` INT PATH '$.Compatibility',
        `Position` BIGINT PATH '$.Position',
        `TotalCandidates` BIGINT PATH '$.TotalCandidates'
    )) AS c ORDER BY c.`Position`;
END$$

DELIMITER ;

CREATE ROLE IF NOT EXISTS 'skillora_app'@'%';
GRANT SELECT ON vw_EMPLOYEE_SKILLS TO 'skillora_app'@'%';
GRANT SELECT ON vw_SKILL_CATALOG TO 'skillora_app'@'%';
GRANT SELECT ON vw_FOLDER_CATALOG TO 'skillora_app'@'%';
GRANT SELECT ON vw_SCENARIO_SUMMARY TO 'skillora_app'@'%';
GRANT SELECT ON vw_SCENARIO_TEAM TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_SaveScenario TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_DeleteFolder TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_DeleteSkill TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_RankedCandidates TO 'skillora_app'@'%';
