-- Apply after 08 while application writes are paused. Repeatable, including for existing employees.
-- A transactional sequence gives each employee change an opaque 8-byte token.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

CREATE TABLE IF NOT EXISTS SKILLORA_EMPLOYEE_CLOCK (
    ClockID TINYINT UNSIGNED PRIMARY KEY CHECK (ClockID = 1),
    LastRevision BIGINT UNSIGNED NOT NULL
) ENGINE=InnoDB;
INSERT INTO SKILLORA_EMPLOYEE_CLOCK (ClockID,LastRevision)
SELECT 1,0 WHERE NOT EXISTS (SELECT 1 FROM SKILLORA_EMPLOYEE_CLOCK WHERE ClockID = 1);

DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_add_revision$$
CREATE PROCEDURE skillora_add_revision()
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE()
                   AND UPPER(table_name) = 'EMPLOYEES' AND LOWER(column_name) = 'revision') THEN
        ALTER TABLE EMPLOYEES ADD COLUMN Revision BIGINT UNSIGNED NOT NULL DEFAULT 0;
    END IF;
END$$
CALL skillora_add_revision()$$
DROP PROCEDURE skillora_add_revision$$

DROP TRIGGER IF EXISTS tr_EMPLOYEES_Revision_INSERT$$
CREATE TRIGGER tr_EMPLOYEES_Revision_INSERT BEFORE INSERT ON EMPLOYEES
FOR EACH ROW
BEGIN
    DECLARE v_revision BIGINT UNSIGNED;
    UPDATE SKILLORA_EMPLOYEE_CLOCK SET LastRevision = LastRevision + 1 WHERE ClockID = 1;
    SELECT LastRevision INTO v_revision FROM SKILLORA_EMPLOYEE_CLOCK WHERE ClockID = 1;
    SET NEW.Revision = v_revision;
END$$
DROP TRIGGER IF EXISTS tr_EMPLOYEES_Revision_UPDATE$$
CREATE TRIGGER tr_EMPLOYEES_Revision_UPDATE BEFORE UPDATE ON EMPLOYEES
FOR EACH ROW
BEGIN
    DECLARE v_revision BIGINT UNSIGNED;
    UPDATE SKILLORA_EMPLOYEE_CLOCK SET LastRevision = LastRevision + 1 WHERE ClockID = 1;
    SELECT LastRevision INTO v_revision FROM SKILLORA_EMPLOYEE_CLOCK WHERE ClockID = 1;
    SET NEW.Revision = v_revision;
END$$
DROP TRIGGER IF EXISTS tr_EMPLOYEE_SKILLS_Revision_INSERT$$
CREATE TRIGGER tr_EMPLOYEE_SKILLS_Revision_INSERT AFTER INSERT ON EMPLOYEE_SKILLS
FOR EACH ROW
BEGIN
    UPDATE EMPLOYEES SET Revision = Revision WHERE EmployeeID = NEW.EmployeeID;
END$$
DROP TRIGGER IF EXISTS tr_EMPLOYEE_SKILLS_Revision_UPDATE$$
CREATE TRIGGER tr_EMPLOYEE_SKILLS_Revision_UPDATE AFTER UPDATE ON EMPLOYEE_SKILLS
FOR EACH ROW
BEGIN
    UPDATE EMPLOYEES SET Revision = Revision WHERE EmployeeID IN (OLD.EmployeeID, NEW.EmployeeID);
END$$
DROP TRIGGER IF EXISTS tr_EMPLOYEE_SKILLS_Revision_DELETE$$
CREATE TRIGGER tr_EMPLOYEE_SKILLS_Revision_DELETE AFTER DELETE ON EMPLOYEE_SKILLS
FOR EACH ROW
BEGIN
    UPDATE EMPLOYEES SET Revision = Revision WHERE EmployeeID = OLD.EmployeeID;
END$$

-- Backfill only pre-existing rows, using the primary key for Workbench safe-update sessions.
DROP PROCEDURE IF EXISTS skillora_backfill_revisions$$
CREATE PROCEDURE skillora_backfill_revisions()
BEGIN
    DECLARE v_id INT;
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE employee_ids CURSOR FOR SELECT EmployeeID FROM EMPLOYEES WHERE Revision = 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    OPEN employee_ids;
    backfill: LOOP
        FETCH employee_ids INTO v_id;
        IF v_done THEN LEAVE backfill; END IF;
        UPDATE EMPLOYEES SET Revision = Revision WHERE EmployeeID = v_id AND Revision = 0;
    END LOOP;
    CLOSE employee_ids;
END$$
CALL skillora_backfill_revisions()$$
DROP PROCEDURE skillora_backfill_revisions$$
DELIMITER ;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_EMPLOYEE_SKILLS
AS
SELECT e.EmployeeID AS ID, e.FirstName, e.LastName,
       COALESCE(e.Gender, 'Not specified') AS Gender,
       e.JobTitle, e.DepartmentID, d.DepartmentName AS Department,
       CONCAT('0x', LPAD(HEX(e.Revision),16,'0')) AS EmployeeVersion,
       e.IsAvailable, e.IsActive AS EmployeeIsActive,
       es.EmployeeSkillID, s.SkillID, s.SkillName AS Skill,
       es.ExperienceYears AS Experience, es.ProficiencyLevel,
       es.IsActive AS AssignmentIsActive, s.IsActive AS SkillIsActive,
       f.FolderID, f.FolderName
FROM EMPLOYEES e
JOIN DEPARTMENTS d ON d.DepartmentID = e.DepartmentID
LEFT JOIN EMPLOYEE_SKILLS es ON es.EmployeeID = e.EmployeeID
LEFT JOIN SKILLS s ON s.SkillID = es.SkillID
LEFT JOIN FOLDERS f ON f.FolderID = s.FolderID;

DELIMITER $$
DROP PROCEDURE IF EXISTS usp_SaveEmployee$$
CREATE PROCEDURE usp_SaveEmployee(
    IN p_FirstName LONGTEXT, IN p_LastName LONGTEXT, IN p_DepartmentID INT,
    IN p_JobTitle LONGTEXT, IN p_Gender LONGTEXT, IN p_IsAvailable BOOLEAN,
    IN p_SkillsJson LONGTEXT, IN p_EmployeeID INT, IN p_ExpectedVersion LONGTEXT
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
        IF p_ExpectedVersion IS NULL OR CHAR_LENGTH(p_ExpectedVersion) <> 18
           OR NOT REGEXP_LIKE(p_ExpectedVersion, '^0x[0-9A-Fa-f]{16}$', 'c')
           OR NOT EXISTS (SELECT 1 FROM EMPLOYEES WHERE EmployeeID = p_EmployeeID
                          AND Revision = CAST(CONV(SUBSTRING(p_ExpectedVersion,3),16,10) AS UNSIGNED)) THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51069, MESSAGE_TEXT = 'Stale employee version. Reload before saving.';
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

DELIMITER ;
GRANT EXECUTE ON PROCEDURE usp_SaveEmployee TO 'skillora_app'@'%';
