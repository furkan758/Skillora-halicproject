-- Read-only examples. The short-lived routine supports variable LIMIT offsets in Workbench.
-- Run with the installation account. Pass existing IDs to see one employee and one scenario.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS skillora_query_examples$$
CREATE PROCEDURE skillora_query_examples(IN p_Page INT, IN p_EmployeeID INT, IN p_ScenarioID INT)
BEGIN
    DECLARE v_offset BIGINT UNSIGNED;
    IF p_Page IS NULL OR p_Page < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Page numbers start at 1.';
    END IF;
    SET v_offset = (p_Page - 1) * 15;

    SELECT e.EmployeeID, e.FirstName, e.LastName, e.JobTitle,
           COALESCE(e.Gender, 'Not specified') AS Gender,
           d.DepartmentName, e.IsAvailable
    FROM EMPLOYEES e
    JOIN DEPARTMENTS d ON d.DepartmentID = e.DepartmentID
    WHERE e.IsActive = 1
    ORDER BY e.FirstName, e.LastName, e.EmployeeID
    LIMIT 15 OFFSET v_offset;

    SELECT * FROM vw_SKILL_CATALOG WHERE IsActive = 1
    ORDER BY SkillName, SkillID LIMIT 15 OFFSET v_offset;

    SELECT * FROM vw_FOLDER_CATALOG WHERE IsActive = 1
    ORDER BY IsDefault DESC, FolderName, FolderID
    LIMIT 15 OFFSET v_offset;

    -- Fetch an employee's active skills independently; never count skill rows as people.
    SELECT es.EmployeeSkillID, s.SkillID, s.SkillName, f.FolderID, f.FolderName,
           es.ExperienceYears, es.ProficiencyLevel
    FROM EMPLOYEE_SKILLS es
    JOIN SKILLS s ON s.SkillID = es.SkillID AND s.IsActive = 1
    JOIN FOLDERS f ON f.FolderID = s.FolderID AND f.IsActive = 1
    WHERE es.EmployeeID = p_EmployeeID AND es.IsActive = 1
    ORDER BY s.SkillName;

    -- Reopen all three scenario steps using these three result sets.
    SELECT * FROM vw_SCENARIO_SUMMARY WHERE ScenarioID = p_ScenarioID;
    SELECT r.SkillID, s.SkillName, r.RequiredCount
    FROM SCENARIO_REQUIREMENTS r
    JOIN SKILLS s ON s.SkillID = r.SkillID
    WHERE r.ScenarioID = p_ScenarioID ORDER BY s.SkillName;
    SELECT * FROM vw_SCENARIO_TEAM WHERE ScenarioID = p_ScenarioID ORDER BY SkillName, EmployeeID;
END$$

DELIMITER ;
CALL skillora_query_examples(1, NULL, NULL);
CALL usp_RankedCandidates(21, 1, 1, '[]');
DROP PROCEDURE skillora_query_examples;
