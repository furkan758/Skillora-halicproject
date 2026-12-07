-- Read-only invariant audit; does not create, change or delete fixtures.
SELECT 'invalid_skill_pair' AS Issue,COUNT(*) AS Failures FROM (
  SELECT EmployeeID,SkillID FROM EMPLOYEE_SKILLS GROUP BY EmployeeID,SkillID HAVING COUNT(*)>1
) q;
SELECT 'invalid_saved_quota' AS Issue,COUNT(*) AS Failures FROM SCENARIOS s
WHERE s.Status IN ('SAVED','ARCHIVED') AND (
  s.RequiredPeople<>(SELECT COALESCE(SUM(RequiredCount),0) FROM SCENARIO_REQUIREMENTS r WHERE r.ScenarioID=s.ScenarioID)
  OR s.RequiredPeople<>(SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a WHERE a.ScenarioID=s.ScenarioID));
SELECT 'invalid_group_quota' AS Issue,COUNT(*) AS Failures FROM SCENARIO_REQUIREMENTS r
JOIN SCENARIOS s ON s.ScenarioID=r.ScenarioID
WHERE s.Status IN ('SAVED','ARCHIVED') AND r.RequiredCount<>(
 SELECT COUNT(*) FROM SCENARIO_ASSIGNMENTS a WHERE a.ScenarioID=r.ScenarioID AND a.SkillID=r.SkillID);
SELECT 'default_folder' AS CheckName,COUNT(*) AS ExpectedOne FROM FOLDERS WHERE IsDefault=1 AND IsActive=1 AND FolderName='Unsorted';
SELECT 'gapless_document_register' AS CheckName,COUNT(*) AS RetainedNumbers,COALESCE(MAX(DocumentNumber),0) AS LastNumber FROM SCENARIO_DOCUMENTS;
SELECT 'counter_matches_register' AS CheckName,LastNumber=(SELECT COALESCE(MAX(DocumentNumber),0) FROM SCENARIO_DOCUMENTS) AS ExpectedOne FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO';
SELECT 'EMPLOYEES' AS Entity,COUNT(*) AS RowCount FROM EMPLOYEES
UNION ALL SELECT 'EMPLOYEE_SKILLS',COUNT(*) FROM EMPLOYEE_SKILLS
UNION ALL SELECT 'SKILLS',COUNT(*) FROM SKILLS
UNION ALL SELECT 'SCENARIOS',COUNT(*) FROM SCENARIOS;
