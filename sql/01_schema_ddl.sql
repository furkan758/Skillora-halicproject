-- Skillora MySQL 8.4 standalone master DDL. Empty schema only.
-- Run this file, then 02_data_seed.sql. Regenerate with scripts.build_master_ddl.

-- BEGIN internal/01_tables.sql
-- MySQL 8.4 / InnoDB. Select the new project schema in Workbench first.
-- All eight project tables must be absent. DDL commits per statement in MySQL.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_install_schema$$
CREATE PROCEDURE skillora_install_schema()
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables
               WHERE table_schema = DATABASE() AND UPPER(table_name) IN
               ('DEPARTMENTS','FOLDERS','SKILLS','EMPLOYEES','EMPLOYEE_SKILLS',
                'SCENARIOS','SCENARIO_REQUIREMENTS','SCENARIO_ASSIGNMENTS',
                'SKILLORA_EMPLOYEE_CLOCK','DOCUMENT_COUNTERS','SCENARIO_DOCUMENTS')) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51001,
            MESSAGE_TEXT = 'Select an empty project schema. A project table already exists.';
    END IF;
    CREATE TABLE DEPARTMENTS (
        DepartmentID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        DepartmentName VARCHAR(100) NOT NULL,
        NameKey VARCHAR(100) GENERATED ALWAYS AS (LOWER(TRIM(DepartmentName))) STORED,
        CONSTRAINT CK_DEPARTMENTS_Name CHECK (CHAR_LENGTH(TRIM(DepartmentName)) > 0)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE UNIQUE INDEX UX_DEPARTMENTS_NameKey ON DEPARTMENTS(NameKey);

    CREATE TABLE FOLDERS (
        FolderID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        FolderName VARCHAR(100) NOT NULL,
        Description VARCHAR(500) NULL,
        IsDefault TINYINT UNSIGNED NOT NULL DEFAULT 0 CHECK (IsDefault IN (0, 1)),
        IsActive TINYINT UNSIGNED NOT NULL DEFAULT 1 CHECK (IsActive IN (0, 1)),
        CreatedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
        NameKey VARCHAR(100) GENERATED ALWAYS AS (LOWER(TRIM(FolderName))) STORED,
        CONSTRAINT CK_FOLDERS_Name CHECK (CHAR_LENGTH(TRIM(FolderName)) > 0),
        CONSTRAINT CK_FOLDERS_Default CHECK (IsDefault = 0 OR (CAST(FolderName AS BINARY) = CAST('Unsorted' AS BINARY) AND IsActive = 1))
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE UNIQUE INDEX UX_FOLDERS_NameKey ON FOLDERS(NameKey);
    CREATE UNIQUE INDEX UX_FOLDERS_OneDefault ON FOLDERS ((CASE WHEN IsDefault = 1 THEN 1 ELSE NULL END));

    -- Required structural records exist even when the optional demo catalog is skipped.
    INSERT INTO DEPARTMENTS (DepartmentName) VALUES ('Unassigned');
    INSERT INTO FOLDERS (FolderID, FolderName, IsDefault) VALUES (16, 'Unsorted', 1);

    CREATE TABLE SKILLS (
        SkillID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        FolderID INT NOT NULL,
        SkillName VARCHAR(100) NOT NULL,
        Description VARCHAR(500) NULL,
        IsActive TINYINT UNSIGNED NOT NULL DEFAULT 1 CHECK (IsActive IN (0, 1)),
        CreatedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
        NameKey VARCHAR(100) GENERATED ALWAYS AS (LOWER(TRIM(SkillName))) STORED,
        CONSTRAINT FK_SKILLS_FOLDERS FOREIGN KEY (FolderID) REFERENCES FOLDERS(FolderID),
        CONSTRAINT CK_SKILLS_Name CHECK (CHAR_LENGTH(TRIM(SkillName)) > 0)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE UNIQUE INDEX UX_SKILLS_NameKey ON SKILLS(NameKey);
    CREATE INDEX IX_SKILLS_FolderID ON SKILLS(FolderID);

    CREATE TABLE EMPLOYEES (
        EmployeeID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        Revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
        FirstName VARCHAR(100) NOT NULL,
        LastName VARCHAR(100) NOT NULL,
        Gender VARCHAR(30) NULL,
        DepartmentID INT NOT NULL,
        JobTitle VARCHAR(100) NOT NULL DEFAULT ('Team member'),
        IsAvailable TINYINT UNSIGNED NOT NULL DEFAULT 1 CHECK (IsAvailable IN (0, 1)),
        IsActive TINYINT UNSIGNED NOT NULL DEFAULT 1 CHECK (IsActive IN (0, 1)),
        CONSTRAINT FK_EMPLOYEES_DEPARTMENTS FOREIGN KEY (DepartmentID) REFERENCES DEPARTMENTS(DepartmentID),
        CONSTRAINT CK_EMPLOYEES_FirstName CHECK (CHAR_LENGTH(TRIM(FirstName)) > 0),
        CONSTRAINT CK_EMPLOYEES_LastName CHECK (CHAR_LENGTH(TRIM(LastName)) > 0),
        CONSTRAINT CK_EMPLOYEES_Gender CHECK (Gender IS NULL OR Gender IN ('Male', 'Female', 'Not specified', 'Prefer not to say'))
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE INDEX IX_EMPLOYEES_DepartmentID ON EMPLOYEES(DepartmentID);

    CREATE TABLE EMPLOYEE_SKILLS (
        EmployeeSkillID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        EmployeeID INT NOT NULL,
        SkillID INT NOT NULL,
        ExperienceYears DECIMAL(4,1) NULL,
        -- NULL explicitly means unassessed, and is excluded from candidate ranking.
        ProficiencyLevel TINYINT NULL,
        IsActive TINYINT UNSIGNED NOT NULL DEFAULT 1 CHECK (IsActive IN (0, 1)),
        CONSTRAINT FK_EMPLOYEE_SKILLS_EMPLOYEES FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEES(EmployeeID),
        CONSTRAINT FK_EMPLOYEE_SKILLS_SKILLS FOREIGN KEY (SkillID) REFERENCES SKILLS(SkillID),
        CONSTRAINT UQ_EMPLOYEE_SKILLS_EmployeeSkill UNIQUE (EmployeeID, SkillID),
        CONSTRAINT CK_EMPLOYEE_SKILLS_ExperienceYears CHECK (ExperienceYears IS NULL OR ExperienceYears >= 0),
        CONSTRAINT CK_EMPLOYEE_SKILLS_Proficiency CHECK (ProficiencyLevel IS NULL OR ProficiencyLevel BETWEEN 1 AND 5)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE INDEX IX_EMPLOYEE_SKILLS_SkillID ON EMPLOYEE_SKILLS(SkillID);

    CREATE TABLE SCENARIOS (
        ScenarioID INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        ClientName VARCHAR(150) NOT NULL,
        BaseTitle VARCHAR(200) NOT NULL,
        ProjectTitle VARCHAR(220) NOT NULL,
        TitleSequence INT NOT NULL DEFAULT (1),
        ProjectBrief LONGTEXT NOT NULL DEFAULT (''),
        RequiredPeople INT NOT NULL DEFAULT (1),
        OnlyAvailable TINYINT UNSIGNED NOT NULL DEFAULT 0 CHECK (OnlyAvailable IN (0, 1)),
        Status VARCHAR(12) NOT NULL DEFAULT ('DRAFT'),
        Version INT NOT NULL DEFAULT (1),
        CreatedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
        UpdatedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
        TitleKey VARCHAR(220) GENERATED ALWAYS AS (LOWER(TRIM(ProjectTitle))) STORED,
        CONSTRAINT CK_SCENARIOS_ClientName CHECK (CHAR_LENGTH(TRIM(ClientName)) > 0),
        CONSTRAINT CK_SCENARIOS_ProjectTitle CHECK (CHAR_LENGTH(TRIM(ProjectTitle)) > 0),
        CONSTRAINT CK_SCENARIOS_BaseTitle CHECK (CHAR_LENGTH(TRIM(BaseTitle)) > 0),
        CONSTRAINT CK_SCENARIOS_RequiredPeople CHECK (RequiredPeople BETWEEN 1 AND 100),
        CONSTRAINT CK_SCENARIOS_TitleSequence CHECK (TitleSequence >= 1),
        CONSTRAINT CK_SCENARIOS_Version CHECK (Version >= 1),
        CONSTRAINT CK_SCENARIOS_Status CHECK (Status IN ('DRAFT', 'SAVED', 'ARCHIVED'))
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE UNIQUE INDEX UX_SCENARIOS_TitleKey ON SCENARIOS(TitleKey);

    CREATE TABLE SCENARIO_REQUIREMENTS (
        ScenarioID INT NOT NULL,
        SkillID INT NOT NULL,
        RequiredCount INT NOT NULL,
        PRIMARY KEY (ScenarioID, SkillID),
        CONSTRAINT FK_SCENARIO_REQUIREMENTS_SCENARIOS FOREIGN KEY (ScenarioID) REFERENCES SCENARIOS(ScenarioID),
        CONSTRAINT FK_SCENARIO_REQUIREMENTS_SKILLS FOREIGN KEY (SkillID) REFERENCES SKILLS(SkillID),
        CONSTRAINT CK_SCENARIO_REQUIREMENTS_Count CHECK (RequiredCount BETWEEN 1 AND 100)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;

    CREATE TABLE SCENARIO_ASSIGNMENTS (
        ScenarioID INT NOT NULL,
        EmployeeID INT NOT NULL,
        SkillID INT NOT NULL,
        ProficiencyAtSelection TINYINT NOT NULL,
        SelectedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
        PRIMARY KEY (ScenarioID, EmployeeID),
        CONSTRAINT FK_SCENARIO_ASSIGNMENTS_REQUIREMENTS FOREIGN KEY (ScenarioID, SkillID) REFERENCES SCENARIO_REQUIREMENTS(ScenarioID, SkillID),
        CONSTRAINT FK_SCENARIO_ASSIGNMENTS_EMPLOYEE_SKILLS FOREIGN KEY (EmployeeID, SkillID) REFERENCES EMPLOYEE_SKILLS(EmployeeID, SkillID),
        CONSTRAINT CK_SCENARIO_ASSIGNMENTS_Proficiency CHECK (ProficiencyAtSelection BETWEEN 1 AND 5)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
    CREATE INDEX IX_SCENARIO_ASSIGNMENTS_Requirement ON SCENARIO_ASSIGNMENTS(ScenarioID, SkillID);
    CREATE INDEX IX_SCENARIO_ASSIGNMENTS_EmployeeSkill ON SCENARIO_ASSIGNMENTS(EmployeeID, SkillID);
END$$
CALL skillora_install_schema()$$
DROP PROCEDURE skillora_install_schema$$
DELIMITER ;

-- Auxiliary final-model tables. Operational triggers are installed by 09 and 10.
CREATE TABLE IF NOT EXISTS SKILLORA_EMPLOYEE_CLOCK (
    ClockID TINYINT UNSIGNED PRIMARY KEY CHECK (ClockID = 1),
    LastRevision BIGINT UNSIGNED NOT NULL
) ENGINE=InnoDB;
INSERT INTO SKILLORA_EMPLOYEE_CLOCK (ClockID,LastRevision)
SELECT 1,0 WHERE NOT EXISTS (SELECT 1 FROM SKILLORA_EMPLOYEE_CLOCK WHERE ClockID = 1);

CREATE TABLE IF NOT EXISTS DOCUMENT_COUNTERS (
    CounterKey VARCHAR(32) PRIMARY KEY,
    LastNumber BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
INSERT INTO DOCUMENT_COUNTERS(CounterKey,LastNumber)
SELECT 'SCENARIO',0 WHERE NOT EXISTS (SELECT 1 FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO');
CREATE TABLE IF NOT EXISTS SCENARIO_DOCUMENTS (
    DocumentNumber BIGINT UNSIGNED PRIMARY KEY,
    ScenarioID INT NULL,
    ScenarioVersion INT NOT NULL,
    ProjectTitle VARCHAR(220) NOT NULL,
    Snapshot JSON NOT NULL,
    IssuedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
    Status VARCHAR(10) NOT NULL DEFAULT 'ISSUED',
    VoidReason VARCHAR(500) NULL,
    VoidedAt DATETIME NULL,
    UNIQUE KEY UQ_DOCUMENT_ScenarioVersion(ScenarioID,ScenarioVersion),
    CONSTRAINT FK_DOCUMENT_SCENARIO FOREIGN KEY(ScenarioID) REFERENCES SCENARIOS(ScenarioID) ON DELETE SET NULL,
    CONSTRAINT CK_DOCUMENT_Status CHECK ((Status='ISSUED' AND VoidReason IS NULL AND VoidedAt IS NULL)
        OR (Status='VOID' AND VoidReason IS NOT NULL AND CHAR_LENGTH(TRIM(VoidReason))>0 AND VoidedAt IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
-- END internal/01_tables.sql

-- BEGIN 03_views.sql
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_EMPLOYEE_SKILLS
AS
SELECT e.EmployeeID AS ID, e.FirstName, e.LastName,
       COALESCE(e.Gender, 'Not specified') AS Gender,
       e.JobTitle, e.DepartmentID, d.DepartmentName AS Department,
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

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_SKILL_CATALOG
AS
SELECT s.SkillID, s.SkillName, s.FolderID, f.FolderName,
       s.Description, s.IsActive, s.CreatedAt,
       COUNT(e.EmployeeID) AS TeamMemberCount,
       CAST(AVG(CASE WHEN e.EmployeeID IS NOT NULL
                     THEN CAST(es.ProficiencyLevel AS DECIMAL(5,2)) END) AS DECIMAL(5,2)) AS AvgProficiency
FROM SKILLS s
JOIN FOLDERS f ON f.FolderID = s.FolderID
LEFT JOIN EMPLOYEE_SKILLS es ON es.SkillID = s.SkillID AND es.IsActive = 1
LEFT JOIN EMPLOYEES e ON e.EmployeeID = es.EmployeeID AND e.IsActive = 1
GROUP BY s.SkillID, s.SkillName, s.FolderID, f.FolderName,
         s.Description, s.IsActive, s.CreatedAt;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_FOLDER_CATALOG
AS
SELECT f.FolderID, f.FolderName, f.Description, f.IsDefault, f.IsActive,
       COUNT(s.SkillID) AS SkillCount
FROM FOLDERS f
LEFT JOIN SKILLS s ON s.FolderID = f.FolderID AND s.IsActive = 1
GROUP BY f.FolderID, f.FolderName, f.Description, f.IsDefault, f.IsActive;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_SCENARIO_SUMMARY
AS
SELECT s.ScenarioID, s.ClientName, s.BaseTitle, s.ProjectTitle,
       s.ProjectBrief, s.RequiredPeople, s.OnlyAvailable, s.Status,
       s.Version, s.CreatedAt, s.UpdatedAt,
       COUNT(a.EmployeeID) AS SelectedPeople,
       CAST(ROUND(AVG(a.ProficiencyAtSelection * 20.0), 0) AS SIGNED) AS AverageCompatibility
FROM SCENARIOS s
LEFT JOIN SCENARIO_ASSIGNMENTS a ON a.ScenarioID = s.ScenarioID
GROUP BY s.ScenarioID, s.ClientName, s.BaseTitle, s.ProjectTitle,
         s.ProjectBrief, s.RequiredPeople, s.OnlyAvailable, s.Status,
         s.Version, s.CreatedAt, s.UpdatedAt;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_SCENARIO_TEAM
AS
SELECT a.ScenarioID, a.SkillID, sk.SkillName, r.RequiredCount,
       a.EmployeeID, e.FirstName, e.LastName, d.DepartmentName,
       a.ProficiencyAtSelection, a.ProficiencyAtSelection * 20 AS Compatibility,
       a.SelectedAt
FROM SCENARIO_ASSIGNMENTS a
JOIN SCENARIO_REQUIREMENTS r ON r.ScenarioID = a.ScenarioID AND r.SkillID = a.SkillID
JOIN SKILLS sk ON sk.SkillID = a.SkillID
JOIN EMPLOYEES e ON e.EmployeeID = a.EmployeeID
JOIN DEPARTMENTS d ON d.DepartmentID = e.DepartmentID;
-- END 03_views.sql

-- BEGIN 04_operations.sql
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
-- END 04_operations.sql

-- BEGIN 07_api_operations.sql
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
-- END 07_api_operations.sql

-- BEGIN 08_lifecycle.sql
-- Scenario archive/restore/delete and skill restoration.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS usp_RestoreSkill$$
CREATE PROCEDURE usp_RestoreSkill(IN p_SkillID INT)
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
    UPDATE SKILLS SET IsActive = 1 WHERE SkillID = p_SkillID;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT p_SkillID AS SkillID;
END$$

DROP PROCEDURE IF EXISTS usp_ScenarioLifecycle$$
CREATE PROCEDURE usp_ScenarioLifecycle(IN p_ScenarioID INT, IN p_ExpectedVersion INT, IN p_Operation LONGTEXT)
BEGIN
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

    IF p_ExpectedVersion IS NULL OR p_ExpectedVersion < 1 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51045, MESSAGE_TEXT = 'A valid scenario version is required.';
    END IF;
    IF p_Operation IS NULL OR p_Operation NOT IN ('archive','restore','delete') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Invalid lifecycle operation.';
    END IF;
    SELECT Version, Status INTO v_version, v_status FROM SCENARIOS WHERE ScenarioID = p_ScenarioID FOR UPDATE;
    IF v_version IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51044, MESSAGE_TEXT = 'Scenario not found.';
    END IF;
    IF v_version <> p_ExpectedVersion THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51045, MESSAGE_TEXT = 'Stale scenario version.';
    END IF;
    IF p_Operation = 'archive' THEN
        IF v_status <> 'SAVED' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Only saved scenarios can be archived.';
        END IF;
        UPDATE SCENARIOS SET Status = 'ARCHIVED', Version = Version + 1, UpdatedAt = UTC_TIMESTAMP() WHERE ScenarioID = p_ScenarioID;
    ELSEIF p_Operation = 'restore' THEN
        IF v_status <> 'ARCHIVED' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Only archived scenarios can be restored.';
        END IF;
        UPDATE SCENARIOS SET Status = 'SAVED', Version = Version + 1, UpdatedAt = UTC_TIMESTAMP() WHERE ScenarioID = p_ScenarioID;
    ELSE
        IF v_status NOT IN ('ARCHIVED','DRAFT') THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51067, MESSAGE_TEXT = 'Archive this scenario before permanently deleting it.';
        END IF;
        UPDATE SCENARIOS SET Status = 'DRAFT' WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_ASSIGNMENTS WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_REQUIREMENTS WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIOS WHERE ScenarioID = p_ScenarioID;
    END IF;
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

DELIMITER ;
GRANT EXECUTE ON PROCEDURE usp_RestoreSkill TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_ScenarioLifecycle TO 'skillora_app'@'%';
-- END 08_lifecycle.sql

-- BEGIN 09_employee_versions.sql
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
-- END 09_employee_versions.sql

-- BEGIN 10_documents.sql
-- Issued scenario documents use a transactional counter, NOT AUTO_INCREMENT.
-- Numbers are retained after voiding and after the source scenario is removed.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;
CREATE TABLE IF NOT EXISTS DOCUMENT_COUNTERS (
    CounterKey VARCHAR(32) PRIMARY KEY,
    LastNumber BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
INSERT INTO DOCUMENT_COUNTERS(CounterKey,LastNumber)
SELECT 'SCENARIO',0 WHERE NOT EXISTS (SELECT 1 FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO');
CREATE TABLE IF NOT EXISTS SCENARIO_DOCUMENTS (
    DocumentNumber BIGINT UNSIGNED PRIMARY KEY,
    ScenarioID INT NULL,
    ScenarioVersion INT NOT NULL,
    ProjectTitle VARCHAR(220) NOT NULL,
    Snapshot JSON NOT NULL,
    IssuedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
    Status VARCHAR(10) NOT NULL DEFAULT 'ISSUED',
    VoidReason VARCHAR(500) NULL,
    VoidedAt DATETIME NULL,
    UNIQUE KEY UQ_DOCUMENT_ScenarioVersion(ScenarioID,ScenarioVersion),
    CONSTRAINT FK_DOCUMENT_SCENARIO FOREIGN KEY(ScenarioID) REFERENCES SCENARIOS(ScenarioID) ON DELETE SET NULL,
    CONSTRAINT CK_DOCUMENT_Status CHECK ((Status='ISSUED' AND VoidReason IS NULL AND VoidedAt IS NULL)
        OR (Status='VOID' AND VoidReason IS NOT NULL AND CHAR_LENGTH(TRIM(VoidReason))>0 AND VoidedAt IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;

DELIMITER $$
DROP TRIGGER IF EXISTS tr_DOCUMENT_NoDelete$$
CREATE TRIGGER tr_DOCUMENT_NoDelete BEFORE DELETE ON SCENARIO_DOCUMENTS FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070, MESSAGE_TEXT='Issued numbers must be retained. Void the document instead.';
END$$
DROP TRIGGER IF EXISTS tr_DOCUMENT_Immutable$$
CREATE TRIGGER tr_DOCUMENT_Immutable BEFORE UPDATE ON SCENARIO_DOCUMENTS FOR EACH ROW
BEGIN
    IF NOT (NEW.DocumentNumber <=> OLD.DocumentNumber) OR NOT (NEW.ScenarioID <=> OLD.ScenarioID)
       OR NOT (NEW.ScenarioVersion <=> OLD.ScenarioVersion) OR NOT (NEW.ProjectTitle <=> OLD.ProjectTitle)
       OR NOT (NEW.Snapshot <=> OLD.Snapshot) OR NOT (NEW.IssuedAt <=> OLD.IssuedAt)
       OR OLD.Status='VOID' OR NEW.Status<>'VOID' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070, MESSAGE_TEXT='Issued document facts are immutable; only voiding is allowed.';
    END IF;
END$$
DROP PROCEDURE IF EXISTS usp_IssueDocument$$
CREATE PROCEDURE usp_IssueDocument(IN p_ScenarioID INT, IN p_ExpectedVersion INT)
BEGIN
    DECLARE v_default INT;
    DECLARE v_version INT;
    DECLARE v_status VARCHAR(12);
    DECLARE v_number BIGINT UNSIGNED;
    DECLARE v_snapshot JSON;
    DECLARE v_people JSON;
    DECLARE v_title VARCHAR(220);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;
    BEGIN
        DECLARE EXIT HANDLER FOR 1568 SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51020,MESSAGE_TEXT='Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx=TRUE;
    CALL skillora_lock_project(v_default);
    SELECT Version,Status,ProjectTitle INTO v_version,v_status,v_title FROM SCENARIOS WHERE ScenarioID=p_ScenarioID FOR UPDATE;
    IF v_version IS NULL THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51044,MESSAGE_TEXT='Scenario not found.'; END IF;
    IF NOT (v_version <=> p_ExpectedVersion) THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51045,MESSAGE_TEXT='Scenario changed. Reload before issuing.'; END IF;
    IF v_status NOT IN ('SAVED','ARCHIVED') THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Save a complete scenario before issuing.'; END IF;
    SELECT MAX(DocumentNumber) INTO v_number FROM SCENARIO_DOCUMENTS WHERE ScenarioID=p_ScenarioID AND ScenarioVersion=v_version;
    IF v_number IS NULL THEN
        SELECT LastNumber+1 INTO v_number FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO' FOR UPDATE;
        SELECT COALESCE(JSON_ARRAYAGG(JSON_OBJECT('employeeId',EmployeeID,'firstName',FirstName,'lastName',LastName,
            'skillId',SkillID,'skillName',SkillName,'proficiency',ProficiencyAtSelection,'compatibility',Compatibility)),JSON_ARRAY())
        INTO v_people FROM vw_SCENARIO_TEAM WHERE ScenarioID=p_ScenarioID;
        SELECT JSON_OBJECT('scenarioId',ScenarioID,'version',Version,'projectTitle',ProjectTitle,
            'clientName',ClientName,'projectBrief',ProjectBrief,'requiredPeople',RequiredPeople,
            'averageCompatibility',AverageCompatibility,'team',v_people)
        INTO v_snapshot FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=p_ScenarioID;
        INSERT INTO SCENARIO_DOCUMENTS(DocumentNumber,ScenarioID,ScenarioVersion,ProjectTitle,Snapshot)
        VALUES(v_number,p_ScenarioID,v_version,v_title,v_snapshot);
        UPDATE DOCUMENT_COUNTERS SET LastNumber=v_number WHERE CounterKey='SCENARIO';
    END IF;
    COMMIT;
    SET v_owns_tx=FALSE;
    SELECT v_number AS DocumentNumber;
END$$
DROP PROCEDURE IF EXISTS usp_VoidDocument$$
CREATE PROCEDURE usp_VoidDocument(IN p_Number BIGINT UNSIGNED, IN p_Reason LONGTEXT)
BEGIN
    DECLARE v_default INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN IF v_owns_tx THEN ROLLBACK; END IF; RESIGNAL; END;
    BEGIN
        DECLARE EXIT HANDLER FOR 1568 SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51020,MESSAGE_TEXT='Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx=TRUE;
    CALL skillora_lock_project(v_default);
    SELECT Status INTO v_status FROM SCENARIO_DOCUMENTS WHERE DocumentNumber=p_Number FOR UPDATE;
    IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Document not found.'; END IF;
    IF v_status='VOID' THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51071,MESSAGE_TEXT='Document is already void.'; END IF;
    IF p_Reason IS NULL OR CHAR_LENGTH(TRIM(p_Reason)) NOT BETWEEN 1 AND 500 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Enter a void reason between 1 and 500 characters.';
    END IF;
    UPDATE SCENARIO_DOCUMENTS SET Status='VOID',VoidReason=TRIM(p_Reason),VoidedAt=UTC_TIMESTAMP() WHERE DocumentNumber=p_Number;
    COMMIT;
    SET v_owns_tx=FALSE;
END$$
DELIMITER ;
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_DOCUMENT_REGISTER AS
SELECT DocumentNumber,CONCAT('SKL-',LPAD(CAST(DocumentNumber AS CHAR),GREATEST(6,CHAR_LENGTH(CAST(DocumentNumber AS CHAR))),'0')) AS DisplayNumber,
       ScenarioID,ScenarioVersion,ProjectTitle,IssuedAt,Status,VoidReason,VoidedAt
FROM SCENARIO_DOCUMENTS;
GRANT SELECT ON vw_DOCUMENT_REGISTER TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_IssueDocument TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_VoidDocument TO 'skillora_app'@'%';
-- END 10_documents.sql

-- BEGIN 11_analytics.sql
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_ANALYTICS_DEPARTMENTS AS
SELECT d.DepartmentID,d.DepartmentName,COUNT(e.EmployeeID) AS EmployeeCount,
       COALESCE(SUM(e.IsAvailable),0) AS AvailableCount
FROM DEPARTMENTS d LEFT JOIN EMPLOYEES e ON e.DepartmentID=d.DepartmentID AND e.IsActive=1
GROUP BY d.DepartmentID,d.DepartmentName;
GRANT SELECT ON vw_ANALYTICS_DEPARTMENTS TO 'skillora_app'@'%';

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_ANALYTICS_SKILLS AS
SELECT s.SkillID,s.SkillName,f.FolderName,COUNT(e.EmployeeID) AS TeamMemberCount,
       COUNT(CASE WHEN e.EmployeeID IS NOT NULL THEN es.ProficiencyLevel END) AS AssessedCount,
       CAST(AVG(CASE WHEN e.EmployeeID IS NOT NULL THEN es.ProficiencyLevel END) AS DECIMAL(5,2)) AS AvgProficiency
FROM SKILLS s JOIN FOLDERS f ON f.FolderID=s.FolderID AND f.IsActive=1
LEFT JOIN EMPLOYEE_SKILLS es ON es.SkillID=s.SkillID AND es.IsActive=1
LEFT JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID AND e.IsActive=1
WHERE s.IsActive=1
GROUP BY s.SkillID,s.SkillName,f.FolderName;
GRANT SELECT ON vw_ANALYTICS_SKILLS TO 'skillora_app'@'%';

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_ANALYTICS_DEMAND AS
SELECT sk.SkillID,sk.SkillName,SUM(r.RequiredCount) AS RequestedPlaces,
       COUNT(DISTINCT r.ScenarioID) AS ScenarioCount
FROM SCENARIO_REQUIREMENTS r JOIN SCENARIOS s ON s.ScenarioID=r.ScenarioID
JOIN SKILLS sk ON sk.SkillID=r.SkillID WHERE s.Status IN ('SAVED','ARCHIVED')
GROUP BY sk.SkillID,sk.SkillName;
GRANT SELECT ON vw_ANALYTICS_DEMAND TO 'skillora_app'@'%';

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_ANALYTICS_CANDIDATES AS
WITH Eligible AS (
    SELECT es.SkillID,sk.SkillName,e.EmployeeID,e.FirstName,e.LastName,es.ProficiencyLevel
    FROM EMPLOYEE_SKILLS es JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID
    JOIN SKILLS sk ON sk.SkillID=es.SkillID JOIN FOLDERS f ON f.FolderID=sk.FolderID
    WHERE es.IsActive=1 AND e.IsActive=1 AND e.IsAvailable=1 AND sk.IsActive=1 AND f.IsActive=1
      AND es.ProficiencyLevel BETWEEN 1 AND 5)
SELECT Eligible.*,ProficiencyLevel*20 AS Compatibility,
       ROW_NUMBER() OVER(PARTITION BY SkillID ORDER BY ProficiencyLevel DESC,FirstName,LastName,EmployeeID) AS CandidateRank
FROM Eligible;
GRANT SELECT ON vw_ANALYTICS_CANDIDATES TO 'skillora_app'@'%';

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_ANALYTICS_SCENARIOS AS
WITH Scores AS (
    SELECT ScenarioID,ProjectTitle,SelectedPeople,AverageCompatibility
    FROM vw_SCENARIO_SUMMARY WHERE Status IN ('SAVED','ARCHIVED'))
SELECT Scores.*,DENSE_RANK() OVER(ORDER BY AverageCompatibility DESC) AS ScoreRank FROM Scores;
GRANT SELECT ON vw_ANALYTICS_SCENARIOS TO 'skillora_app'@'%';

-- Privacy export exposes initials instead of full employee names. No TCKN/card fields are collected.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_EMPLOYEE_PRIVACY AS
SELECT EmployeeID,CONCAT(LEFT(FirstName,1),'***') AS FirstNameMasked,
       CONCAT(LEFT(LastName,1),'***') AS LastNameMasked,DepartmentID,JobTitle,IsAvailable
FROM EMPLOYEES WHERE IsActive=1;
GRANT SELECT ON vw_EMPLOYEE_PRIVACY TO 'skillora_app'@'%';
-- END 11_analytics.sql

-- BEGIN 12_app_permissions.sql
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
-- END 12_app_permissions.sql
