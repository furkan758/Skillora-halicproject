-- Optional legacy migration. Run 01 in a NEW target schema, then run this file there BEFORE 02/03/04.
-- Stage the original five tables (including IDs and timestamps) in a separate MySQL schema named skillora_legacy.
-- Pause writes to staging during import. Only data in the fresh target is changed, in a single transaction.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_import_legacy$$
CREATE PROCEDURE skillora_import_legacy()
BEGIN
    DECLARE v_dept INT;
    DECLARE v_new_default_id INT;
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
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

    IF LOWER(DATABASE()) = 'skillora_legacy'
       OR (SELECT COUNT(*) FROM information_schema.tables
           WHERE table_schema = 'skillora_legacy' AND UPPER(table_name) IN
           ('FOLDERS','SKILLS','EMPLOYEES','EMPLOYEE_SKILLS','SCENARIOS') AND table_type = 'BASE TABLE') <> 5 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51003, MESSAGE_TEXT = 'Import the five original MySQL tables into skillora_legacy first.';
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'skillora_legacy'
               AND UPPER(table_name) = 'EMPLOYEE_SKILLS' AND LOWER(column_name) = 'proficiencylevel')
       OR EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'skillora_legacy'
                  AND UPPER(table_name) IN ('DEPARTMENTS','SCENARIO_REQUIREMENTS','SCENARIO_ASSIGNMENTS')) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51004, MESSAGE_TEXT = 'Source is already upgraded or partially upgraded.';
    END IF;
    IF (SELECT COUNT(*) FROM FOLDERS) <> 1 OR NOT EXISTS (SELECT 1 FROM FOLDERS WHERE IsDefault = 1)
       OR (SELECT COUNT(*) FROM DEPARTMENTS) <> 1 OR NOT EXISTS (SELECT 1 FROM DEPARTMENTS WHERE NameKey = 'unassigned')
       OR EXISTS (SELECT 1 FROM SKILLS) OR EXISTS (SELECT 1 FROM EMPLOYEES) OR EXISTS (SELECT 1 FROM SCENARIOS) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51004, MESSAGE_TEXT = 'Target must contain only the structural records from 01.';
    END IF;
    IF EXISTS (SELECT 1 FROM skillora_legacy.SKILLS
               GROUP BY LOWER(TRIM(CONVERT(SkillName USING utf8mb4))) COLLATE utf8mb4_0900_as_ci HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51005, MESSAGE_TEXT = 'Duplicate normalized skill names in source.';
    END IF;
    IF EXISTS (SELECT 1 FROM skillora_legacy.FOLDERS
               GROUP BY LOWER(TRIM(CONVERT(FolderName USING utf8mb4))) COLLATE utf8mb4_0900_as_ci HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51006, MESSAGE_TEXT = 'Duplicate normalized folder names in source.';
    END IF;
    IF EXISTS (SELECT 1 FROM skillora_legacy.SCENARIOS WHERE RequiredPeople IS NULL OR RequiredPeople NOT BETWEEN 1 AND 100
               OR ProjectTitle IS NULL OR CHAR_LENGTH(TRIM(ProjectTitle)) NOT BETWEEN 1 AND 200) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51007, MESSAGE_TEXT = 'Review legacy scenario titles and headcounts.';
    END IF;
    IF EXISTS (SELECT 1 FROM skillora_legacy.EMPLOYEES WHERE Gender IS NOT NULL
               AND CONVERT(Gender USING utf8mb4) COLLATE utf8mb4_0900_as_ci NOT IN ('Male','Female','Not specified','Prefer not to say')) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51008, MESSAGE_TEXT = 'Unsupported legacy gender value.';
    END IF;

    -- The newly created target contains only its seed placeholder. Reuse the source folder ID, if present.
    DELETE FROM FOLDERS WHERE IsDefault = 1;
    INSERT INTO FOLDERS (FolderID, FolderName, Description, IsDefault, IsActive, CreatedAt)
    SELECT FolderID, IF(is_unsorted, 'Unsorted', FolderName), Description, is_unsorted, IF(is_unsorted, 1, IsActive), CreatedAt
    FROM (SELECT f.*, LOWER(TRIM(CONVERT(FolderName USING utf8mb4))) COLLATE utf8mb4_0900_as_ci = 'unsorted' AS is_unsorted
          FROM skillora_legacy.FOLDERS f) AS source_folders;
    IF NOT EXISTS (SELECT 1 FROM FOLDERS WHERE IsDefault = 1) THEN
        SELECT COALESCE(MAX(FolderID),0) + 1 INTO v_new_default_id FROM FOLDERS;
        INSERT INTO FOLDERS (FolderID,FolderName,IsDefault) VALUES (v_new_default_id,'Unsorted',1);
    END IF;
    INSERT INTO SKILLS (SkillID,FolderID,SkillName,Description,IsActive,CreatedAt)
    SELECT SkillID,FolderID,SkillName,Description,IsActive,CreatedAt FROM skillora_legacy.SKILLS;
    SELECT DepartmentID INTO v_dept FROM DEPARTMENTS WHERE NameKey = 'unassigned';
    INSERT INTO EMPLOYEES (EmployeeID,FirstName,LastName,Gender,DepartmentID,JobTitle,IsAvailable,IsActive)
    SELECT EmployeeID,FirstName,LastName,Gender,v_dept,'Team member',0,1 FROM skillora_legacy.EMPLOYEES;
    INSERT INTO EMPLOYEE_SKILLS (EmployeeSkillID,EmployeeID,SkillID,ExperienceYears,ProficiencyLevel,IsActive)
    SELECT EmployeeSkillID,EmployeeID,SkillID,ExperienceYears,NULL,1 FROM skillora_legacy.EMPLOYEE_SKILLS;

    -- Reserve titles in source ID order, including literal names such as "Website (2)".
    BEGIN
        DECLARE v_done BOOLEAN DEFAULT FALSE;
        DECLARE v_id, v_sequence, v_people INT;
        DECLARE v_client VARCHAR(150);
        DECLARE v_base VARCHAR(200);
        DECLARE v_display VARCHAR(220);
        DECLARE v_brief LONGTEXT;
        DECLARE v_created DATETIME;
        DECLARE source_scenarios CURSOR FOR
            SELECT ScenarioID, ClientName, TRIM(ProjectTitle), ProjectBrief, RequiredPeople, CreatedAt
            FROM skillora_legacy.SCENARIOS ORDER BY ScenarioID;
        DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
        OPEN source_scenarios;
        copy_titles: LOOP
            FETCH source_scenarios INTO v_id,v_client,v_base,v_brief,v_people,v_created;
            IF v_done THEN LEAVE copy_titles; END IF;
            SET v_sequence = 1;
            SET v_display = v_base;
            WHILE EXISTS (SELECT 1 FROM SCENARIOS WHERE TitleKey = LOWER(v_display) COLLATE utf8mb4_0900_as_ci) DO
                SET v_sequence = v_sequence + 1;
                SET v_display = CONCAT(v_base,' (',v_sequence,')');
            END WHILE;
            INSERT INTO SCENARIOS (ScenarioID,ClientName,BaseTitle,ProjectTitle,TitleSequence,ProjectBrief,
                                   RequiredPeople,OnlyAvailable,Status,Version,CreatedAt,UpdatedAt)
            VALUES (v_id,v_client,v_base,v_display,v_sequence,COALESCE(v_brief,''),v_people,0,'DRAFT',1,v_created,v_created);
        END LOOP;
        CLOSE source_scenarios;
    END;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT 'Legacy data copied. Review employee availability and proficiency.' AS Result;
END$$

CALL skillora_import_legacy()$$
DROP PROCEDURE skillora_import_legacy$$
DELIMITER ;
