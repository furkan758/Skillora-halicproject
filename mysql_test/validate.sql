-- Disposable database only. Run after 01,02,03,04,07,08,09. Fixtures remain for permissions.sql.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS test_ExpectError$$
CREATE PROCEDURE test_ExpectError(IN p_sql LONGTEXT, IN p_expected INT)
BEGIN
    DECLARE v_seen BOOLEAN DEFAULT FALSE;
    DECLARE v_errno INT;
    SET @skillora_test_sql = p_sql;
    PREPARE skillora_check FROM @skillora_test_sql;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET STACKED DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO;
            IF v_errno <> p_expected THEN RESIGNAL; END IF;
            SET v_seen = TRUE;
        END;
        EXECUTE skillora_check;
    END;
    DEALLOCATE PREPARE skillora_check;
    IF NOT v_seen THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51900, MESSAGE_TEXT = 'Expected error was not raised.'; END IF;
END$$

DROP PROCEDURE IF EXISTS test_ValidateSkillora$$
CREATE PROCEDURE test_ValidateSkillora()
BEGIN
    DECLARE v_page JSON;
    DECLARE v_dept, v_lifecycle_id INT;
    DECLARE v_created DATETIME;
    DECLARE v_before, v_after CHAR(18);
    IF EXISTS (SELECT 1 FROM EMPLOYEES) OR EXISTS (SELECT 1 FROM SCENARIOS)
       OR (SELECT COUNT(*) FROM FOLDERS) <> 16 OR (SELECT COUNT(*) FROM SKILLS) <> 39
       OR NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID = 21 AND SkillName = 'React')
       OR NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID = 29 AND SkillName = 'Figma') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51901, MESSAGE_TEXT = 'Validation needs a freshly seeded, disposable project database.';
    END IF;
    IF EXISTS (SELECT 1 FROM vw_SKILL_CATALOG WHERE TeamMemberCount <> 0 OR AvgProficiency IS NOT NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51902, MESSAGE_TEXT = 'Initial catalog aggregates are incorrect.';
    END IF;
    SELECT DepartmentID INTO v_dept FROM DEPARTMENTS WHERE NameKey = 'engineering';
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Alpha','Test',v_dept,1);
    SET @alpha = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Beta','Test',v_dept,1);
    SET @beta = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Charlie','Test',v_dept,1);
    SET @charlie = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Delta','Test',v_dept,1);
    SET @delta = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Echo','Test',v_dept,1);
    SET @echo = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Foxtrot','Test',v_dept,0);
    SET @foxtrot = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('Golf','Test',v_dept,1);
    SET @golf = LAST_INSERT_ID();
    INSERT INTO EMPLOYEES (FirstName,LastName,DepartmentID,IsAvailable) VALUES ('No skills','Test',v_dept,1);
    SET @empty_employee = LAST_INSERT_ID();
    INSERT INTO EMPLOYEE_SKILLS (EmployeeID,SkillID,ExperienceYears,ProficiencyLevel) VALUES
        (@alpha,21,2.5,5),(@beta,21,2.5,4),(@charlie,21,2.5,3),(@delta,21,2.5,2),
        (@echo,21,2.5,1),(@foxtrot,21,2.5,5),(@golf,21,2.5,NULL),(@alpha,29,NULL,5),(@charlie,29,NULL,5);
    IF NOT EXISTS (SELECT 1 FROM vw_EMPLOYEE_SKILLS WHERE ID = @empty_employee AND SkillID IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51903, MESSAGE_TEXT = 'Employee without skills is missing.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM vw_SKILL_CATALOG WHERE SkillID=21 AND TeamMemberCount=7 AND AvgProficiency=3.33) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51904, MESSAGE_TEXT = 'Catalog counts or averages are incorrect.';
    END IF;
    CALL test_ExpectError('INSERT INTO EMPLOYEE_SKILLS(EmployeeID,SkillID,ProficiencyLevel) VALUES (@alpha,21,5)', 1062);
    CALL test_ExpectError('UPDATE EMPLOYEE_SKILLS SET ProficiencyLevel=6 WHERE EmployeeID=@alpha AND SkillID=21', 3819);
    CALL test_ExpectError('INSERT INTO SKILLS(FolderID,SkillName) VALUES (2,'' react '')', 1062);
    CALL test_ExpectError('INSERT INTO EMPLOYEE_SKILLS(EmployeeID,SkillID) VALUES (999999,21)', 1452);
    CALL test_ExpectError('UPDATE EMPLOYEES SET Gender=''Non-binary'' WHERE EmployeeID=@alpha', 3819);

    -- This is the same page calculation used by the public ranked-candidate procedure.
    CALL skillora_candidate_page(21,0,1,'[]',v_page);
    IF JSON_LENGTH(v_page) <> 5 OR (SELECT COUNT(*) FROM JSON_TABLE(v_page,'$[*]' COLUMNS (
                FirstName VARCHAR(100) PATH '$.FirstName', pos INT PATH '$.Position', total INT PATH '$.TotalCandidates')) AS c
            WHERE c.total=6 AND ((c.FirstName='Alpha' AND c.pos=1) OR (c.FirstName='Foxtrot' AND c.pos=2))) <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51905, MESSAGE_TEXT = 'First-page ranking or stable ties failed.';
    END IF;
    CALL skillora_candidate_page(21,0,2,'[]',v_page);
    IF JSON_LENGTH(v_page) <> 1 OR NOT EXISTS (SELECT 1 FROM JSON_TABLE(v_page,'$[*]' COLUMNS (
                FirstName VARCHAR(100) PATH '$.FirstName', pos INT PATH '$.Position', total INT PATH '$.TotalCandidates')) AS c WHERE FirstName='Echo' AND pos=6) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51906, MESSAGE_TEXT = 'Second candidate page is incorrect.';
    END IF;
    CALL skillora_candidate_page(21,1,1,JSON_ARRAY(@alpha),v_page);
    IF JSON_LENGTH(v_page) <> 4 OR EXISTS (SELECT 1 FROM JSON_TABLE(v_page,'$[*]' COLUMNS (
                FirstName VARCHAR(100) PATH '$.FirstName', pos INT PATH '$.Position', total INT PATH '$.TotalCandidates')) AS c WHERE FirstName IN ('Alpha','Foxtrot','Golf')) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51907, MESSAGE_TEXT = 'Availability or exclusion filter failed.';
    END IF;

    SET @req = '[{"skillId":21,"count":2},{"skillId":29,"count":1}]';
    SET @one = '[{"skillId":21,"count":1}]';
    SET @team = JSON_ARRAY(JSON_OBJECT('employeeId',@alpha,'skillId',21),JSON_OBJECT('employeeId',@beta,'skillId',21),
                           JSON_OBJECT('employeeId',@charlie,'skillId',29));
    CALL usp_SaveScenario('Client','Website','',3,1,@req,@team,NULL,NULL);
    CALL usp_SaveScenario('Client','Website','',3,1,@req,@team,NULL,NULL);
    CALL usp_SaveScenario('Client','Website (2)','',3,1,@req,@team,NULL,NULL);
    CALL usp_SaveScenario('Client','Website','',3,1,@req,@team,NULL,NULL);
    IF NOT EXISTS (SELECT 1 FROM SCENARIOS WHERE ProjectTitle='Website (2) (2)')
       OR NOT EXISTS (SELECT 1 FROM SCENARIOS WHERE ProjectTitle='Website (3)')
       OR EXISTS (SELECT 1 FROM vw_SCENARIO_SUMMARY WHERE NOT (AverageCompatibility <=> 93) OR SelectedPeople<>3) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51908, MESSAGE_TEXT = 'Collision suffixes or person-weighted compatibility failed.';
    END IF;
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',4,1,@req,''[]'',NULL,NULL)', 51042);
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',2,1,''[{"skillId":21,"count":1},{"skillId":29,"count":1}]'',JSON_ARRAY(JSON_OBJECT(''employeeId'',@alpha,''skillId'',21),JSON_OBJECT(''employeeId'',@alpha,''skillId'',29)),NULL,NULL)', 51043);
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',1,1,@one,JSON_ARRAY(JSON_OBJECT(''employeeId'',@foxtrot,''skillId'',21)),NULL,NULL)', 51048);
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',1,1,@one,JSON_ARRAY(JSON_OBJECT(''employeeId'',@golf,''skillId'',21)),NULL,NULL)', 51048);
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',1,1,''[{"skillId":999999,"count":1}]'',JSON_ARRAY(JSON_OBJECT(''employeeId'',@alpha,''skillId'',999999)),NULL,NULL)', 51047);
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Bad'','''',1,1,''[{"skillId":21,"count":1.5}]'',JSON_ARRAY(JSON_OBJECT(''employeeId'',@alpha,''skillId'',21)),NULL,NULL)', 51042);
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE BaseTitle='Bad') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51909, MESSAGE_TEXT = 'An invalid save leaked data.';
    END IF;

    SELECT ScenarioID, CreatedAt INTO @scenario,v_created FROM SCENARIOS WHERE ProjectTitle='Website';
    UPDATE EMPLOYEE_SKILLS SET ProficiencyLevel=1 WHERE EmployeeID=@alpha AND SkillID=21;
    IF NOT EXISTS (SELECT 1 FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=@scenario AND AverageCompatibility=93) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51910, MESSAGE_TEXT = 'Saved proficiency changed after a profile edit.';
    END IF;
    UPDATE EMPLOYEE_SKILLS SET ProficiencyLevel=5 WHERE EmployeeID=@alpha AND SkillID=21;
    CALL usp_SaveScenario('Updated client','Website','Updated brief',3,1,@req,@team,@scenario,1);
    IF NOT EXISTS (SELECT 1 FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=@scenario AND Version=2
                   AND CreatedAt=v_created AND ProjectTitle='Website' AND SelectedPeople=3) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51911, MESSAGE_TEXT = 'An edit changed scenario identity, creation time or title.';
    END IF;
    CALL test_ExpectError('CALL usp_SaveScenario(''Client'',''Website'','''',3,1,@req,@team,@scenario,1)', 51045);
    CALL test_ExpectError('DELETE FROM SCENARIO_ASSIGNMENTS WHERE ScenarioID=@scenario AND EmployeeID=@alpha', 51012);
    CALL test_ExpectError('UPDATE SCENARIOS SET RequiredPeople=4 WHERE ScenarioID=@scenario', 51011);
    IF NOT EXISTS (SELECT 1 FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=@scenario AND Version=2 AND SelectedPeople=3) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51912, MESSAGE_TEXT = 'A rejected edit modified the saved scenario.';
    END IF;

    CALL usp_SaveFolder('Temporary folder',NULL,NULL);
    SELECT FolderID INTO @folder FROM FOLDERS WHERE NameKey='temporary folder';
    CALL usp_SaveSkill('Temporary skill',@folder,NULL,NULL);
    SELECT SkillID INTO @skill FROM SKILLS WHERE NameKey='temporary skill';
    INSERT INTO EMPLOYEE_SKILLS (EmployeeID,SkillID,ProficiencyLevel) VALUES (@delta,@skill,3);
    CALL usp_DeleteFolder(@folder);
    IF NOT EXISTS (SELECT 1 FROM SKILLS s JOIN FOLDERS f ON s.FolderID=f.FolderID WHERE s.SkillID=@skill AND f.IsDefault=1)
       OR NOT EXISTS (SELECT 1 FROM EMPLOYEE_SKILLS WHERE EmployeeID=@delta AND SkillID=@skill) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51913, MESSAGE_TEXT = 'Folder removal lost skill links.';
    END IF;
    SELECT FolderID INTO @unsorted FROM FOLDERS WHERE IsDefault=1;
    CALL test_ExpectError('DELETE FROM FOLDERS WHERE FolderID=@unsorted', 51010);
    CALL test_ExpectError('CALL usp_DeleteFolder(@unsorted)', 51010);
    CALL test_ExpectError('UPDATE FOLDERS SET FolderName=''Renamed'' WHERE FolderID=@unsorted', 51010);
    CALL test_ExpectError('CALL usp_DeleteSkill(21,0)', 51030);
    IF NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID=21 AND IsActive=1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51914, MESSAGE_TEXT = 'Unconfirmed retirement changed the skill.';
    END IF;
    SELECT EmployeeVersion INTO v_before FROM vw_EMPLOYEE_SKILLS WHERE ID=@alpha LIMIT 1;
    CALL usp_DeleteSkill(21,1);
    IF EXISTS (SELECT 1 FROM EMPLOYEE_SKILLS WHERE SkillID=21 AND IsActive=1)
       OR NOT EXISTS (SELECT 1 FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=@scenario AND AverageCompatibility=93) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51915, MESSAGE_TEXT = 'Retirement changed historical data or left active links.';
    END IF;
    CALL skillora_candidate_page(21,0,1,'[]',v_page);
    IF JSON_LENGTH(v_page) <> 0 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51916, MESSAGE_TEXT = 'A retired skill still returned candidates.';
    END IF;
    SELECT EmployeeVersion INTO v_after FROM vw_EMPLOYEE_SKILLS WHERE ID=@alpha LIMIT 1;
    IF v_before <=> v_after THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51917, MESSAGE_TEXT = 'A skill-only change did not invalidate the employee token.';
    END IF;
    SET @old_version = v_before, @dept = v_dept;
    CALL test_ExpectError('CALL usp_SaveEmployee(''Alpha'',''Test'',@dept,''Team member'',NULL,1,''[]'',@alpha,@old_version)', 51069);
    CALL usp_RestoreSkill(21);
    IF EXISTS (SELECT 1 FROM EMPLOYEE_SKILLS WHERE SkillID=21 AND IsActive=1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51918, MESSAGE_TEXT = 'Skill restore reactivated employee links.';
    END IF;
    CALL usp_SaveEmployee('API','Fixture',v_dept,'Analyst',NULL,1,'[{"skillId":29,"experienceYears":1.5,"proficiencyLevel":4}]',NULL,NULL);
    SELECT ID,EmployeeVersion INTO @api_id,@api_version FROM vw_EMPLOYEE_SKILLS WHERE FirstName='API' AND SkillID=29;
    CALL usp_SaveEmployee('API','Fixture',v_dept,'Senior analyst',NULL,0,'[]',@api_id,@api_version);
    IF NOT EXISTS (SELECT 1 FROM vw_EMPLOYEE_SKILLS WHERE ID=@api_id AND NOT (EmployeeVersion <=> @api_version)
                    AND JobTitle='Senior analyst' AND AssignmentIsActive=0) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51919, MESSAGE_TEXT = 'Versioned employee update failed.';
    END IF;
    CALL usp_DeleteEmployee(@api_id);
    IF EXISTS (SELECT 1 FROM EMPLOYEES WHERE EmployeeID=@api_id AND IsActive=1) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51920, MESSAGE_TEXT = 'Employee retirement failed.';
    END IF;
    SELECT ScenarioID INTO v_lifecycle_id FROM SCENARIOS WHERE ProjectTitle='Website (3)';
    CALL usp_ScenarioLifecycle(v_lifecycle_id,1,'archive');
    CALL usp_ScenarioLifecycle(v_lifecycle_id,2,'restore');
    CALL usp_ScenarioLifecycle(v_lifecycle_id,3,'archive');
    CALL usp_ScenarioLifecycle(v_lifecycle_id,4,'delete');
    IF EXISTS (SELECT 1 FROM SCENARIOS WHERE ScenarioID=v_lifecycle_id) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51921, MESSAGE_TEXT = 'Scenario lifecycle deletion failed.';
    END IF;
    SELECT 'ALL DATABASE BEHAVIOR CHECKS PASSED' AS Result;
END$$
CALL test_ValidateSkillora()$$
DROP PROCEDURE test_ValidateSkillora$$
DROP PROCEDURE test_ExpectError$$
DELIMITER ;
