# Business-rule traceability

Original BR-01 to BR-16 identifiers are retained. BR-17 documents the new issuance rule.

| Rule | Meaning | Enforcement |
|---|---|---|
| BR-01 | Canonical skill identity | SKILLS PK, generated NameKey UQ and nonblank CHECK |
| BR-02 | Folder ownership and Unsorted | SKILLS.FolderID FK; one-default expression UQ; protected-folder triggers; usp_DeleteFolder |
| BR-03 | Unique assessed skill pairs | EMPLOYEE_SKILLS UQ(EmployeeID,SkillID), optional 1..5 proficiency and nonnegative experience checks |
| BR-04 | Valid project and headcount | SCENARIOS checks; usp_SaveScenario validation |
| BR-05 | Unique quotas and exact total | SCENARIO_REQUIREMENTS composite PK; usp_SaveScenario sum validation |
| BR-06 | Eligible candidates only | usp_RankedCandidates; active records, assessed level and optional availability; gender excluded |
| BR-07 | Stable ranking before paging | ROW_NUMBER by proficiency DESC, names, EmployeeID; five positions per page |
| BR-08 | One person per scenario | SCENARIO_ASSIGNMENTS PK(ScenarioID,EmployeeID) and two composite FKs |
| BR-09 | Complete atomic save | usp_SaveScenario transaction, saved-state and child-protection triggers |
| BR-10 | Explainable historical scores | ProficiencyAtSelection; current totals/averages from views |
| BR-11 | Collision-safe display titles | TitleKey UQ and suffix loop under project row lock; not document numbering |
| BR-12 | Confirmed skill retirement | usp_DeleteSkill confirmation; IsActive retirement preserves historical FKs |
| BR-13 | Versioned updates | SCENARIOS.Version; EMPLOYEES.Revision and skill-change triggers; expected-version conflicts |
| BR-14 | Bounded employee profiles | EMPLOYEES checks and department FK; experience belongs to employee-skill pair |
| BR-15 | Consistent page sizes | API LIMIT/OFFSET: directories 15, candidates 5; people paged before skill joins |
| BR-16 | Controlled writes | skillora_app role SELECT/EXECUTE, no direct DML; localhost scope, no HTTP actor identity |
| BR-17 | Retained document numbers | DOCUMENT_COUNTERS FOR UPDATE, SCENARIO_DOCUMENTS PK; issue transaction, void/no-delete policy |
