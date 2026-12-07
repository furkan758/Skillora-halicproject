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



DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_seed_extra_catalog$$
CREATE PROCEDURE skillora_seed_extra_catalog()
BEGIN
    DECLARE v_data JSON;
    DECLARE i,j,v_folder INT;
    DECLARE v_folder_name,v_skill_name VARCHAR(100);
    DECLARE v_skills JSON;
    SET v_data='[{"folder": "Frontend", "skills": ["Vue.js", "Sass", "Web Performance", "Web Components", "Responsive Design", "Storybook", "HTML Semantics", "Browser APIs", "State Management"]}, {"folder": "Backend", "skills": ["Next.js", "REST API Design", "API Documentation", "Background Jobs", "Authentication Design", "Python Testing"]}, {"folder": "Design", "skills": ["Prototyping", "User Research", "Design Systems", "Interaction Design"]}, {"folder": "Management", "skills": ["Scrum", "Risk Management", "Stakeholder Communication"]}, {"folder": "DevOps", "skills": ["Git", "Kubernetes", "Release Management"]}, {"folder": "Mobile", "skills": ["Kotlin", "Swift", "Mobile Testing"]}, {"folder": "Data & Analytics", "skills": ["Data Visualization", "Data Modeling", "ETL"]}, {"folder": "AI & Machine Learning", "skills": ["Model Evaluation", "Natural Language Processing"]}, {"folder": "Cloud", "skills": ["Azure Functions", "Cloud Architecture"]}, {"folder": "Quality Assurance", "skills": ["Playwright", "API Testing", "Regression Testing"]}, {"folder": "Security", "skills": ["Application Security", "Security Review"]}, {"folder": "Databases", "skills": ["MySQL", "SQL", "Database Design", "Query Optimization", "MySQL Indexing"]}, {"folder": "Business Analysis", "skills": ["Business Process Mapping", "Acceptance Criteria"]}, {"folder": "Digital Marketing", "skills": ["Campaign Analytics", "Email Marketing"]}, {"folder": "Customer Success", "skills": ["Customer Training", "Support Operations"]}, {"folder": "Architecture", "skills": ["System Design", "Integration Architecture"]}, {"folder": "Documentation", "skills": ["Technical Writing", "Knowledge Management"]}, {"folder": "Product", "skills": ["Product Discovery", "Roadmap Planning"]}, {"folder": "Finance", "skills": ["Budget Planning", "Cost Estimation"]}]';
    SET i=0;
    WHILE i<JSON_LENGTH(v_data) DO
        SET v_folder_name=JSON_UNQUOTE(JSON_EXTRACT(v_data,CONCAT('$[',i,'].folder')));
        SELECT MIN(FolderID) INTO v_folder FROM FOLDERS WHERE NameKey=LOWER(v_folder_name);
        IF v_folder IS NULL THEN
            CALL usp_SaveFolder(v_folder_name,'Fictional presentation category.',NULL);
            SELECT FolderID INTO v_folder FROM FOLDERS WHERE NameKey=LOWER(v_folder_name);
        END IF;
        SET v_skills=JSON_EXTRACT(v_data,CONCAT('$[',i,'].skills'));
        SET j=0;
        WHILE j<JSON_LENGTH(v_skills) DO
            SET v_skill_name=JSON_UNQUOTE(JSON_EXTRACT(v_skills,CONCAT('$[',j,']')));
            IF NOT EXISTS(SELECT 1 FROM SKILLS WHERE NameKey=LOWER(v_skill_name)) THEN
                CALL usp_SaveSkill(v_skill_name,v_folder,NULL,NULL);
            END IF;
            SET j=j+1;
        END WHILE;
        SET i=i+1;
    END WHILE;
END$$
CALL skillora_seed_extra_catalog()$$
DROP PROCEDURE skillora_seed_extra_catalog$$
DELIMITER ;

-- Presentation fixture. Install 01/03/04/07/08/09/10/11 before running this complete seed.
-- Individual saves are atomic; rerunning resumes a partial fixture without resetting existing data.
DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_seed_presentation$$
CREATE PROCEDURE skillora_seed_presentation()
BEGIN
    DECLARE i,j,person_id,department_id,scenario_id INT;
    DECLARE first_name,last_name VARCHAR(100);
    DECLARE v_people JSON;
    DECLARE skills_json,requirements_json,assignments_json JSON;
    DECLARE chosen_skill,chosen_person INT;
    SET v_people='[["Alex", "Morgan"], ["Emma", "Carter"], ["Liam", "Brooks"], ["Olivia", "Reed"], ["Noah", "Bennett"], ["Ava", "Hayes"], ["Ethan", "Parker"], ["Mia", "Collins"], ["Sam", "Rivera"], ["Lucas", "Walker"], ["Sophia", "Mitchell"], ["Mason", "Turner"], ["Isabella", "Scott"], ["James", "Cooper"], ["Amelia", "Bailey"], ["Benjamin", "Foster"], ["Harper", "Price"], ["Taylor", "Quinn"], ["Henry", "Sanders"], ["Evelyn", "Ross"], ["Daniel", "Powell"], ["Abigail", "Hughes"], ["Jack", "Griffin"], ["Ella", "Ward"], ["Oliver", "Russell"], ["Scarlett", "Bell"], ["William", "Diaz"], ["Grace", "Cole"], ["Leo", "Stone"], ["Chloe", "Wood"], ["David", "West"], ["Lily", "Green"], ["Gabriel", "Morris"], ["Zoe", "Hart"], ["Aria", "Lane"], ["Robin", "Fox"], ["Nathan", "King"], ["Nora", "Adams"], ["Isaac", "Hill"], ["Layla", "Shaw"], ["Owen", "Wells"], ["Jamie", "Blair"], ["Dylan", "Harvey"], ["Alice", "Bishop"], ["Caleb", "Young"], ["Sofia", "Harris"], ["Ryan", "Clark"], ["Hazel", "Lewis"], ["Logan", "Roberts"], ["Stella", "Hall"], ["Luke", "Allen"], ["Violet", "Wright"], ["Adam", "Lee"], ["Lucy", "Turner"], ["Aaron", "Evans"], ["Naomi", "White"], ["Jordan", "Mills"], ["Casey", "Grant"], ["Riley", "Cruz"], ["Avery", "Reed"]]';
    SET i=1;
    WHILE i<=60 DO
        SET first_name=JSON_UNQUOTE(JSON_EXTRACT(v_people,CONCAT('$[',i-1,'][0]')));
        SET last_name=JSON_UNQUOTE(JSON_EXTRACT(v_people,CONCAT('$[',i-1,'][1]')));
        SELECT MIN(EmployeeID) INTO person_id FROM EMPLOYEES WHERE FirstName=first_name AND LastName=last_name;
        IF person_id IS NULL THEN
            SELECT MIN(DepartmentID) INTO department_id FROM DEPARTMENTS
            WHERE DepartmentName=CASE MOD(i-1,3) WHEN 0 THEN 'Engineering' WHEN 1 THEN 'Design' ELSE 'Data & AI' END;
            SET skills_json=CASE MOD(i-1,3)
                WHEN 0 THEN JSON_ARRAY(JSON_OBJECT('skillId',21,'proficiencyLevel',3+MOD(FLOOR((i-1)/3),3),'experienceYears',1+MOD(i,8)),
                    JSON_OBJECT('skillId',20,'proficiencyLevel',3+MOD(FLOOR((i-1)/3)+1,3),'experienceYears',1+MOD(i,8)),
                    JSON_OBJECT('skillId',25,'proficiencyLevel',3+MOD(FLOOR((i-1)/3)+2,3),'experienceYears',1+MOD(i,6)),
                    JSON_OBJECT('skillId',18,'proficiencyLevel',4,'experienceYears',2.5))
                WHEN 1 THEN JSON_ARRAY(JSON_OBJECT('skillId',29,'proficiencyLevel',3+MOD(FLOOR((i-1)/3),3),'experienceYears',1+MOD(i,8)),
                    JSON_OBJECT('skillId',30,'proficiencyLevel',4,'experienceYears',2.5),
                    JSON_OBJECT('skillId',16,'proficiencyLevel',4,'experienceYears',1.5),
                    JSON_OBJECT('skillId',26,'proficiencyLevel',3,'experienceYears',2.0))
                ELSE JSON_ARRAY(JSON_OBJECT('skillId',27,'proficiencyLevel',3+MOD(FLOOR((i-1)/3),3),'experienceYears',1+MOD(i,8)),
                    JSON_OBJECT('skillId',28,'proficiencyLevel',4,'experienceYears',2.5),
                    JSON_OBJECT('skillId',37,'proficiencyLevel',4,'experienceYears',1.5),
                    JSON_OBJECT('skillId',38,'proficiencyLevel',3,'experienceYears',2.0)) END;
            CALL usp_SaveEmployee(first_name,last_name,department_id,
                CASE MOD(i-1,3) WHEN 0 THEN 'Frontend Developer' WHEN 1 THEN 'Product Designer' ELSE 'Backend Analyst' END,
                CASE MOD(i,3) WHEN 0 THEN 'Not specified' WHEN 1 THEN 'Male' ELSE 'Female' END,
                IF(MOD(i,7)=0,0,1),skills_json,NULL,NULL);
        END IF;
        SET i=i+1;
    END WHILE;
    SET i=1;
    WHILE i<=25 DO
        SELECT MIN(ScenarioID) INTO scenario_id FROM SCENARIOS WHERE ProjectBrief=CONCAT('Fictional classroom fixture ',i,'. No real client data.');
        IF scenario_id IS NULL THEN
            SET requirements_json=JSON_ARRAY(JSON_OBJECT('skillId',21,'count',IF(MOD(i,4)=0,2,1)),
                JSON_OBJECT('skillId',29,'count',1),JSON_OBJECT('skillId',27,'count',1));
            SET assignments_json=JSON_ARRAY();
            SET j=0;
            WHILE j<3 DO
                SET chosen_skill=CASE j WHEN 0 THEN 21 WHEN 1 THEN 29 ELSE 27 END;
                SELECT es.EmployeeID INTO chosen_person FROM EMPLOYEE_SKILLS es
                JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID
                WHERE es.SkillID=chosen_skill AND es.IsActive=1 AND e.IsActive=1 AND e.IsAvailable=1
                ORDER BY MOD(e.EmployeeID+i*7,61),e.EmployeeID LIMIT 1;
                SET assignments_json=JSON_ARRAY_APPEND(assignments_json,'$',JSON_OBJECT('employeeId',chosen_person,'skillId',chosen_skill));
                IF j=0 AND MOD(i,4)=0 THEN
                    SELECT es.EmployeeID INTO chosen_person FROM EMPLOYEE_SKILLS es
                    JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID
                    WHERE es.SkillID=21 AND es.IsActive=1 AND e.IsActive=1 AND e.IsAvailable=1 AND es.EmployeeID<>chosen_person
                    ORDER BY MOD(e.EmployeeID+i*7,61),e.EmployeeID LIMIT 1;
                    SET assignments_json=JSON_ARRAY_APPEND(assignments_json,'$',JSON_OBJECT('employeeId',chosen_person,'skillId',21));
                END IF;
                SET j=j+1;
            END WHILE;
            CALL usp_SaveScenario(CONCAT('Demo Client ',1+MOD(i,5)),
                CASE MOD(i,5) WHEN 0 THEN 'Customer portal' WHEN 1 THEN 'Corporate website' WHEN 2 THEN 'Analytics workspace'
                     WHEN 3 THEN 'Design delivery' ELSE 'Team platform' END,
                CONCAT('Fictional classroom fixture ',i,'. No real client data.'),
                IF(MOD(i,4)=0,4,3),1,requirements_json,assignments_json,NULL,NULL);
            SELECT MIN(ScenarioID) INTO scenario_id FROM SCENARIOS WHERE ProjectBrief=CONCAT('Fictional classroom fixture ',i,'. No real client data.');
            IF MOD(i,5)=0 THEN CALL usp_ScenarioLifecycle(scenario_id,1,'archive'); END IF;
        END IF;
        SET i=i+1;
    END WHILE;
END$$
CALL skillora_seed_presentation()$$
DROP PROCEDURE skillora_seed_presentation$$
DELIMITER ;
SELECT 'EMPLOYEES' AS Entity,COUNT(*) AS RowCount FROM EMPLOYEES
UNION ALL SELECT 'EMPLOYEE_SKILLS',COUNT(*) FROM EMPLOYEE_SKILLS
UNION ALL SELECT 'SKILLS',COUNT(*) FROM SKILLS
UNION ALL SELECT 'SCENARIOS',COUNT(*) FROM SCENARIOS
UNION ALL SELECT 'SCENARIO_REQUIREMENTS',COUNT(*) FROM SCENARIO_REQUIREMENTS
UNION ALL SELECT 'SCENARIO_ASSIGNMENTS',COUNT(*) FROM SCENARIO_ASSIGNMENTS;
