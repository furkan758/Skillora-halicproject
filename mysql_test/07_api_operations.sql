-- API views and data entry procedures. Apply 09 to enable employee version checks.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_SCENARIO_REQUIREMENTS
AS
SELECT r.ScenarioID, r.SkillID, s.SkillName, r.RequiredCount,
       s.IsActive AS SkillIsActive
FROM SCENARIO_REQUIREMENTS r
JOIN SKILLS s ON s.SkillID = r.SkillID;


CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_SCENARIO_TEAM_API
AS
SELECT t.*, e.JobTitle
FROM vw_SCENARIO_TEAM t
JOIN EMPLOYEES e ON e.EmployeeID = t.EmployeeID;

DELIMITER $$
DROP PROCEDURE IF EXISTS usp_SaveFolder$$
CREATE PROCEDURE usp_SaveFolder(IN p_FolderName LONGTEXT, IN p_Description LONGTEXT, IN p_FolderID INT)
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

    SET p_FolderName = TRIM(p_FolderName);
    IF p_FolderName IS NULL OR CHAR_LENGTH(p_FolderName) NOT BETWEEN 1 AND 100 OR CHAR_LENGTH(p_Description) > 500 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51060, MESSAGE_TEXT = 'Invalid folder fields.';
    END IF;
    IF p_FolderID IS NULL THEN
        INSERT INTO FOLDERS (FolderName, Description) VALUES (p_FolderName, p_Description);
        SET p_FolderID = LAST_INSERT_ID();
    ELSE
        IF NOT EXISTS (SELECT 1 FROM FOLDERS WHERE FolderID = p_FolderID AND IsActive = 1) THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51022, MESSAGE_TEXT = 'Folder not found.';
        END IF;
        UPDATE FOLDERS SET FolderName = p_FolderName, Description = p_Description WHERE FolderID = p_FolderID;
    END IF;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT p_FolderID AS FolderID;
END$$

DROP PROCEDURE IF EXISTS usp_SaveSkill$$
CREATE PROCEDURE usp_SaveSkill(IN p_SkillName LONGTEXT, IN p_FolderID INT, IN p_Description LONGTEXT, IN p_SkillID INT)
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

    SET p_SkillName = TRIM(p_SkillName);
    IF p_SkillName IS NULL OR CHAR_LENGTH(p_SkillName) NOT BETWEEN 1 AND 100 OR CHAR_LENGTH(p_Description) > 500 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51061, MESSAGE_TEXT = 'Invalid skill fields.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM FOLDERS WHERE FolderID = p_FolderID AND IsActive = 1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51022, MESSAGE_TEXT = 'Folder not found.';
    END IF;
    IF p_SkillID IS NULL THEN
        INSERT INTO SKILLS (SkillName,FolderID,Description) VALUES (p_SkillName,p_FolderID,p_Description);
        SET p_SkillID = LAST_INSERT_ID();
    ELSE
        IF NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID = p_SkillID AND IsActive = 1) THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51024, MESSAGE_TEXT = 'Skill not found.';
        END IF;
        UPDATE SKILLS SET SkillName = p_SkillName, FolderID = p_FolderID, Description = p_Description WHERE SkillID = p_SkillID;
    END IF;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT p_SkillID AS SkillID;
END$$

DROP PROCEDURE IF EXISTS usp_SaveEmployee$$
CREATE PROCEDURE usp_SaveEmployee(
    IN p_FirstName LONGTEXT, IN p_LastName LONGTEXT, IN p_DepartmentID INT,
    IN p_JobTitle LONGTEXT, IN p_Gender LONGTEXT, IN p_IsAvailable BOOLEAN,
    IN p_SkillsJson LONGTEXT, IN p_EmployeeID INT
)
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

    SET p_FirstName = TRIM(p_FirstName);
    SET p_LastName = TRIM(p_LastName);
    SET p_JobTitle = TRIM(p_JobTitle);
    IF p_FirstName IS NULL OR CHAR_LENGTH(p_FirstName) NOT BETWEEN 1 AND 100
       OR p_LastName IS NULL OR CHAR_LENGTH(p_LastName) NOT BETWEEN 1 AND 100
       OR p_JobTitle IS NULL OR CHAR_LENGTH(p_JobTitle) NOT BETWEEN 1 AND 100
       OR p_IsAvailable IS NULL OR p_IsAvailable NOT IN (0,1)
       OR (p_Gender IS NOT NULL AND p_Gender NOT IN ('Male','Female','Not specified','Prefer not to say')) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51062, MESSAGE_TEXT = 'Invalid employee fields.';
    END IF;
    IF COALESCE(JSON_VALID(p_SkillsJson),0) = 0 THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51063, MESSAGE_TEXT = 'Skills must be a JSON array.'; END IF;
    IF JSON_TYPE(p_SkillsJson) <> 'ARRAY' THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51063, MESSAGE_TEXT = 'Skills must be a JSON array.'; END IF;
    IF EXISTS (
        SELECT 1 FROM JSON_TABLE(p_SkillsJson, '$[*]' COLUMNS (
            raw_skill JSON PATH '$.skillId', raw_rating JSON PATH '$.proficiencyLevel',
            raw_years JSON PATH '$.experienceYears')) AS j
        WHERE skillora_int(JSON_UNQUOTE(j.raw_skill)) IS NULL
           OR (j.raw_rating IS NOT NULL AND COALESCE(skillora_int(JSON_UNQUOTE(j.raw_rating)),0) NOT BETWEEN 1 AND 5)
           OR (j.raw_years IS NOT NULL AND NOT REGEXP_LIKE(TRIM(JSON_UNQUOTE(j.raw_years)),
               '^[+]?0*([0-9]{1,3}([.][0-9]0*|[.])?|[.][0-9]0*)$'))
    ) THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51063, MESSAGE_TEXT = 'Invalid employee skill assessments.'; END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_SkillsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', Experience DECIMAL(4,1) PATH '$.experienceYears',
            Rating INT PATH '$.proficiencyLevel')) AS incoming GROUP BY incoming.SkillID HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51063, MESSAGE_TEXT = 'A skill appears more than once.';
    END IF;
    IF p_EmployeeID IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM EMPLOYEES WHERE EmployeeID = p_EmployeeID AND IsActive = 1) THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51064, MESSAGE_TEXT = 'Employee not found.';
        END IF;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM DEPARTMENTS WHERE DepartmentID = p_DepartmentID) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51062, MESSAGE_TEXT = 'Department not found.';
    END IF;
    IF EXISTS (SELECT 1 FROM JSON_TABLE(p_SkillsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', Experience DECIMAL(4,1) PATH '$.experienceYears',
            Rating INT PATH '$.proficiencyLevel')) AS incoming
               LEFT JOIN SKILLS s ON s.SkillID = incoming.SkillID AND s.IsActive = 1
               LEFT JOIN FOLDERS f ON f.FolderID = s.FolderID AND f.IsActive = 1 WHERE f.FolderID IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51063, MESSAGE_TEXT = 'An assigned skill is missing or inactive.';
    END IF;
    IF p_EmployeeID IS NULL THEN
        INSERT INTO EMPLOYEES (FirstName,LastName,Gender,DepartmentID,JobTitle,IsAvailable)
        VALUES (p_FirstName,p_LastName,p_Gender,p_DepartmentID,p_JobTitle,p_IsAvailable);
        SET p_EmployeeID = LAST_INSERT_ID();
    ELSE
        UPDATE EMPLOYEES SET FirstName = p_FirstName, LastName = p_LastName, Gender = p_Gender,
            DepartmentID = p_DepartmentID, JobTitle = p_JobTitle, IsAvailable = p_IsAvailable
        WHERE EmployeeID = p_EmployeeID;
    END IF;
    -- Keep every junction ID used by saved scenarios. Retire removed links and reactivate incoming links.
    UPDATE EMPLOYEE_SKILLS SET IsActive = 0 WHERE EmployeeID = p_EmployeeID;
    UPDATE EMPLOYEE_SKILLS es JOIN JSON_TABLE(p_SkillsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', Experience DECIMAL(4,1) PATH '$.experienceYears',
            Rating INT PATH '$.proficiencyLevel')) AS incoming ON incoming.SkillID = es.SkillID
    SET es.ExperienceYears = incoming.Experience, es.ProficiencyLevel = incoming.Rating, es.IsActive = 1
    WHERE es.EmployeeID = p_EmployeeID;
    INSERT INTO EMPLOYEE_SKILLS (EmployeeID, SkillID, ExperienceYears, ProficiencyLevel)
    SELECT p_EmployeeID, incoming.SkillID, incoming.Experience, incoming.Rating FROM JSON_TABLE(p_SkillsJson, '$[*]' COLUMNS (
            SkillID INT PATH '$.skillId', Experience DECIMAL(4,1) PATH '$.experienceYears',
            Rating INT PATH '$.proficiencyLevel')) AS incoming
    WHERE NOT EXISTS (SELECT 1 FROM EMPLOYEE_SKILLS es WHERE es.EmployeeID = p_EmployeeID AND es.SkillID = incoming.SkillID);
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT p_EmployeeID AS EmployeeID;
END$$

DROP PROCEDURE IF EXISTS usp_DeleteEmployee$$
CREATE PROCEDURE usp_DeleteEmployee(IN p_EmployeeID INT)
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

    IF NOT EXISTS (SELECT 1 FROM EMPLOYEES WHERE EmployeeID = p_EmployeeID AND IsActive = 1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51064, MESSAGE_TEXT = 'Employee not found.';
    END IF;
    UPDATE EMPLOYEE_SKILLS SET IsActive = 0 WHERE EmployeeID = p_EmployeeID;
    UPDATE EMPLOYEES SET IsActive = 0 WHERE EmployeeID = p_EmployeeID;
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

DELIMITER ;
GRANT SELECT ON DEPARTMENTS TO 'skillora_app'@'%';
GRANT SELECT ON vw_SCENARIO_REQUIREMENTS TO 'skillora_app'@'%';
GRANT SELECT ON vw_SCENARIO_TEAM_API TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_SaveFolder TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_SaveSkill TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_SaveEmployee TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_DeleteEmployee TO 'skillora_app'@'%';
