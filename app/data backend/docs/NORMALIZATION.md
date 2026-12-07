# Mathematical normalization of three core relations

Dependencies below follow declared business rules, not coincidences in example data.
Optional NULL assessments mean unassessed; skills are rows, not a list in an employee column.

## 1. EMPLOYEES
E={EmployeeID,FirstName,LastName,Gender,DepartmentID,JobTitle,IsAvailable,IsActive,Revision}.
Declared candidate key K={EmployeeID}. FD: EmployeeID -> E. Thus K+=E and no proper subset determines E.
1NF: one employee and scalar attributes per row; skill assessments are in EMPLOYEE_SKILLS.
2NF: no proper subset of the one-attribute key can determine a non-key attribute.
3NF: DepartmentName is held in DEPARTMENTS; DepartmentID -> DepartmentName does not create a stored transitive dependency inside E.
BCNF: under the declared FD set, each nontrivial determinant is a superkey.
No uniqueness of personal names or job titles is assumed. Revision is operational metadata, not experience or a timestamp.

## 2. EMPLOYEE_SKILLS
A={EmployeeSkillID,EmployeeID,SkillID,ExperienceYears,ProficiencyLevel,IsActive}.
Candidate keys K1={EmployeeSkillID}, K2={EmployeeID,SkillID}, enforced by PK and UQ.
FDs: EmployeeSkillID -> A; (EmployeeID,SkillID) -> A. Both closures equal A.
Neither EmployeeID nor SkillID alone determines a person's assessment.
1NF: each row has one pair and scalar experience/proficiency values.
2NF: assessment facts depend on the complete pair, not either component.
3NF: no additional non-key-to-non-key dependency is declared.
BCNF: both stated nontrivial determinants are candidate keys.
The surrogate ID does not remove the need for UQ(EmployeeID,SkillID).

## 3. SCENARIO_REQUIREMENTS
Q={ScenarioID,SkillID,RequiredCount}. Candidate key K={ScenarioID,SkillID}.
FD: (ScenarioID,SkillID) -> RequiredCount. K+=Q.
ScenarioID alone is insufficient because a scenario can need multiple skills; SkillID alone is insufficient across different scenarios.
1NF: one positive integer quota per scenario-skill row.
2NF: the quota depends on the complete pair.
3NF: the only non-key attribute has no declared non-key determinant.
BCNF: each stated nontrivial determinant is K.

## Integrity beyond normalization
Quota sums, distinct selected people, current eligibility and complete saves require constraints, transactions and procedural checks.
EMPLOYEE_SKILLS resolves Employee M:N Skill. SCENARIO_REQUIREMENTS resolves Scenario M:N Skill requirements.
SCENARIO_ASSIGNMENTS links a selected employee-skill pair to a required scenario-skill pair with composite FKs.
ProficiencyAtSelection is a historical fact; compatibility percentages and team means are derived in views.
Document Snapshot JSON deliberately preserves a frozen issued artifact; it is not used as a substitute for normalized operational tables.
