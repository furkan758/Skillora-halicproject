-- Five executable MySQL 8.4 business analytics queries. Run after installation and seeding.
-- Q1 availability is a Boolean flag, not bookable hours. Q2 averages exclude unassessed rows.
-- Q3 sums alternative proposals, not simultaneous committed work.
-- Q4 ranks available assessed people per skill. Gender and experience are not score inputs.
-- Q5 compares saved person-weighted snapshot scores, not predicted project success.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;
-- Q1: departments
SELECT d.DepartmentID,d.DepartmentName,COUNT(e.EmployeeID) AS EmployeeCount,
       COALESCE(SUM(e.IsAvailable),0) AS AvailableCount
FROM DEPARTMENTS d LEFT JOIN EMPLOYEES e ON e.DepartmentID=d.DepartmentID AND e.IsActive=1
GROUP BY d.DepartmentID,d.DepartmentName
ORDER BY DepartmentName,DepartmentID;

-- Q2: skills
SELECT s.SkillID,s.SkillName,f.FolderName,COUNT(e.EmployeeID) AS TeamMemberCount,
       COUNT(CASE WHEN e.EmployeeID IS NOT NULL THEN es.ProficiencyLevel END) AS AssessedCount,
       CAST(AVG(CASE WHEN e.EmployeeID IS NOT NULL THEN es.ProficiencyLevel END) AS DECIMAL(5,2)) AS AvgProficiency
FROM SKILLS s JOIN FOLDERS f ON f.FolderID=s.FolderID AND f.IsActive=1
LEFT JOIN EMPLOYEE_SKILLS es ON es.SkillID=s.SkillID AND es.IsActive=1
LEFT JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID AND e.IsActive=1
WHERE s.IsActive=1
GROUP BY s.SkillID,s.SkillName,f.FolderName
ORDER BY TeamMemberCount DESC,SkillName,SkillID;

-- Q3: demand
SELECT sk.SkillID,sk.SkillName,SUM(r.RequiredCount) AS RequestedPlaces,
       COUNT(DISTINCT r.ScenarioID) AS ScenarioCount
FROM SCENARIO_REQUIREMENTS r JOIN SCENARIOS s ON s.ScenarioID=r.ScenarioID
JOIN SKILLS sk ON sk.SkillID=r.SkillID WHERE s.Status IN ('SAVED','ARCHIVED')
GROUP BY sk.SkillID,sk.SkillName
ORDER BY RequestedPlaces DESC,SkillID;

-- Q4: candidates
WITH Eligible AS (
    SELECT es.SkillID,sk.SkillName,e.EmployeeID,e.FirstName,e.LastName,es.ProficiencyLevel
    FROM EMPLOYEE_SKILLS es JOIN EMPLOYEES e ON e.EmployeeID=es.EmployeeID
    JOIN SKILLS sk ON sk.SkillID=es.SkillID JOIN FOLDERS f ON f.FolderID=sk.FolderID
    WHERE es.IsActive=1 AND e.IsActive=1 AND e.IsAvailable=1 AND sk.IsActive=1 AND f.IsActive=1
      AND es.ProficiencyLevel BETWEEN 1 AND 5)
SELECT Eligible.*,ProficiencyLevel*20 AS Compatibility,
       ROW_NUMBER() OVER(PARTITION BY SkillID ORDER BY ProficiencyLevel DESC,FirstName,LastName,EmployeeID) AS CandidateRank
FROM Eligible
ORDER BY SkillID,CandidateRank;

-- Q5: scenarios
WITH Scores AS (
    SELECT ScenarioID,ProjectTitle,SelectedPeople,AverageCompatibility
    FROM vw_SCENARIO_SUMMARY WHERE Status IN ('SAVED','ARCHIVED'))
SELECT Scores.*,DENSE_RANK() OVER(ORDER BY AverageCompatibility DESC) AS ScoreRank FROM Scores
ORDER BY ScoreRank,ScenarioID;
