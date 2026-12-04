-- Optional and repeatable. The catalog keeps all original IDs.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_seed$$
CREATE PROCEDURE skillora_seed()
BEGIN
    DECLARE v_folders JSON;
    DECLARE v_skills JSON;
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
    SELECT FolderID INTO v_default_id FROM FOLDERS WHERE IsDefault = 1 FOR UPDATE;

    SET v_folders = '[
        [1,"Frontend"],
        [2,"Backend"],
        [3,"Design"],
        [4,"Management"],
        [5,"DevOps"],
        [6,"Mobile"],
        [7,"Data & Analytics"],
        [8,"AI & Machine Learning"],
        [9,"Cloud"],
        [10,"Quality Assurance"],
        [11,"Security"],
        [12,"Databases"],
        [13,"Business Analysis"],
        [14,"Digital Marketing"],
        [15,"Customer Success"]
    ]';
    SET v_skills = '[
        [16,1,"Accessibility"],
        [17,1,"Angular"],
        [18,1,"CSS"],
        [19,1,"HTML"],
        [20,1,"JavaScript"],
        [21,1,"React"],
        [22,1,"Redux Toolkit"],
        [23,1,"Svelte"],
        [24,1,"Tailwind CSS"],
        [25,1,"TypeScript"],
        [26,1,"UI Development"],
        [27,2,"Python"],
        [28,2,"FastAPI"],
        [29,3,"Figma"],
        [30,3,"UX Design"],
        [31,4,"Project Management"],
        [32,4,"Agile"],
        [33,5,"Docker"],
        [34,5,"CI/CD"],
        [35,6,"Flutter"],
        [36,6,"React Native"],
        [37,7,"Data Analysis"],
        [38,7,"Power BI"],
        [39,8,"Machine Learning"],
        [40,8,"Deep Learning"],
        [41,9,"Microsoft Azure"],
        [42,9,"AWS"],
        [43,10,"Manual Testing"],
        [44,10,"Test Automation"],
        [45,11,"Network Security"],
        [46,11,"Penetration Testing"],
        [47,12,"Microsoft SQL Server"],
        [48,12,"PostgreSQL"],
        [49,13,"Requirements Analysis"],
        [50,13,"Process Modeling"],
        [51,14,"SEO"],
        [52,14,"Content Marketing"],
        [53,15,"Customer Onboarding"],
        [54,15,"Account Management"]
    ]';

    IF EXISTS (SELECT 1 FROM JSON_TABLE(v_folders, '$[*]' COLUMNS (
        ID INT PATH '$[0]', FolderName VARCHAR(100) PATH '$[1]')) AS x
               JOIN FOLDERS f ON f.FolderID = x.ID
               WHERE f.NameKey <> LOWER(x.FolderName) COLLATE utf8mb4_0900_as_ci)
       OR EXISTS (SELECT 1 FROM JSON_TABLE(v_skills, '$[*]' COLUMNS (
        ID INT PATH '$[0]', FolderID INT PATH '$[1]', SkillName VARCHAR(100) PATH '$[2]')) AS x
                  JOIN SKILLS s ON s.SkillID = x.ID
                  WHERE s.NameKey <> LOWER(x.SkillName) COLLATE utf8mb4_0900_as_ci) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51002, MESSAGE_TEXT = 'Seed ID conflicts with an existing name.';
    END IF;
    INSERT INTO FOLDERS (FolderID, FolderName)
    SELECT x.ID, x.FolderName FROM JSON_TABLE(v_folders, '$[*]' COLUMNS (
        ID INT PATH '$[0]', FolderName VARCHAR(100) PATH '$[1]')) AS x
    WHERE NOT EXISTS (SELECT 1 FROM FOLDERS f WHERE f.FolderID = x.ID);

    IF v_default_id IS NULL THEN
        IF EXISTS (SELECT 1 FROM FOLDERS WHERE NameKey = 'unsorted') THEN
            UPDATE FOLDERS SET FolderName = 'Unsorted', IsDefault = 1, IsActive = 1 WHERE NameKey = 'unsorted';
        ELSE
            INSERT INTO FOLDERS (FolderName, IsDefault) VALUES ('Unsorted', 1);
        END IF;
    END IF;

    INSERT INTO SKILLS (SkillID, FolderID, SkillName)
    SELECT x.ID, x.FolderID, x.SkillName FROM JSON_TABLE(v_skills, '$[*]' COLUMNS (
        ID INT PATH '$[0]', FolderID INT PATH '$[1]', SkillName VARCHAR(100) PATH '$[2]')) AS x
    WHERE NOT EXISTS (SELECT 1 FROM SKILLS s WHERE s.SkillID = x.ID);

    INSERT INTO DEPARTMENTS (DepartmentName)
    SELECT x.DepartmentName FROM JSON_TABLE(
        '["Unassigned","Engineering","Design","Management","Data & AI","Operations","Quality Assurance","Security","Marketing","Customer Success"]',
        '$[*]' COLUMNS (DepartmentName VARCHAR(100) PATH '$')) AS x
    WHERE NOT EXISTS (SELECT 1 FROM DEPARTMENTS d WHERE d.NameKey = LOWER(x.DepartmentName) COLLATE utf8mb4_0900_as_ci);
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

CALL skillora_seed()$$
DROP PROCEDURE skillora_seed$$
DELIMITER ;
