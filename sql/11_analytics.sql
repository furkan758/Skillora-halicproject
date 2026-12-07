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
