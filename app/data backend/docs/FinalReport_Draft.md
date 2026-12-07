> Historical working draft. The completed submission is `/docs/Squad_10_FinalReport.pdf`; all four reflections are included there. Setup paths in this old draft refer to the earlier desktop layout.

# Skillora final report - working source

GitHub: https://github.com/furkan758/Skillora-halicproject

Squad 10 | Database Systems I, Fall 2026 | 7 December 2026.
Employee Skills & Scenario-Based Project Matching System.
The MySQL changes in this ZIP have not been pushed by the assistant. Confirm the final repository branch and instructor access before submission.

| Role | Member | Student ID | University email |
|---|---|---|---|
| BO | Oğuzhan Şalcıoğlu | 23091390046 | 23091390046@ogr.halic.edu.tr |
| DD | Fatih Burak Turhan | 24352505073 | 24352505073@ogr.halic.edu.tr |
| AID | Miraç Emir Korkmaz | 23091390025 | 23091390025@ogr.halic.edu.tr |
| CED | Furkan Bulut | 23091390078 | 23091390078@ogr.halic.edu.tr |

This is editable report source, not the final submission PDF. Combine the final material into
Squad_10_FinalReport.pdf with Calibri or Times New Roman, 11-12 pt, 1.15 spacing and bold section headings.
The final deadline is 14 December 2026 at 09:00. Each member must supply their own personal audit-reflection paragraph.

## Purpose and market position
Skillora converts a customer project brief into skill quotas, lets a planner select distinct assessed employees,
and records explainable team scores. Its classroom scope is a transparent quota-to-person workflow enforced in the database.
Skills Base already supports assessments/gap analysis, and Float supports resource planning; no claim is made that either lacks equivalent features.
Skillora does not reserve hours or predict project success. Any ROI claim needs a measured comparison of planning time and correction effort;
no financial improvement or market-wide novelty has been invented.
References: https://www.skills-base.com/skills-assessment-tool ; https://www.float.com/resources/float-kickstart-guide .

## Current architecture
React/TypeScript/SCSS -> Axios/Redux Toolkit -> FastAPI -> parameterized PyMySQL queries and stored procedures -> MySQL 8.4/InnoDB.
The frontend prototype came first to explain the workflow, followed by SQL, then backend and integration.
MySQL is mandatory for the final milestone, so SQL Server was replaced in this package.


# Evolution from Lab 1 and Lab 2

## Actual development order
1. Furkan prepared the React interface and fictional in-browser prototype to explain the workflow to the team.
2. The team implemented the relational SQL model and business operations.
3. FastAPI was implemented and the interface was connected to persistent SQL records.
4. The instructor confirmed MySQL is mandatory; this package converts the SQL Server implementation to MySQL 8.4.

## Changes in this MySQL package
- Replace SQL Server ODBC settings, EXEC, CHARINDEX, OPENJSON, and OFFSET/FETCH with PyMySQL and MySQL syntax.
- Convert the previously unchanged view script to MySQL, retaining dynamic aggregate calculations.
- Replace ROWVERSION with an unsigned transactional clock and opaque hexadecimal employee versions.
- Use an InnoDB FOR UPDATE lock on the protected default folder to coordinate approved writes.
- Map native MySQL duplicate/FK errors into readable interface alerts.
- Publish a standalone master DDL and a coherent repeatable SQL fixture.
- Add five advanced analytics queries, shared live views and an Insights interface.
- Add a document counter and immutable issued snapshots, retention on void/source deletion, and masked exports.
- Keep the familiar `data backend` / `data ui` working layout, with MySQL scripts in `data backend/database` and documents in `data backend/docs`.

## Explicit model decisions
The Lab 2 optional SCENARIO_BRIEFS split is withdrawn: a brief has no independent lifecycle in this prototype.
ProjectBrief stays in SCENARIOS. This is not represented as an implemented ninth business entity.
ClientName identifies the scenario's stated client label; reusable customer/contact management remains outside scope.
Eight core business tables remain, with three support tables: SKILLORA_EMPLOYEE_CLOCK, DOCUMENT_COUNTERS, SCENARIO_DOCUMENTS.
No production authentication, hour reservations, trained prediction model or legal certification is claimed.

Execution evidence belongs in TEST_STATUS.md after tests have actually been run.

- Live verification found signed custom-error decoding in PyMySQL; normalize 16-bit errno values before API mapping.
- Final verification: 55 backend checks, 22 frontend checks and the production build passed.


---

# Physical model dictionary

![Physical Crow’s Foot source model](ERD.svg)

The SVG and Mermaid source describe the final source DDL. The complete table/column/type set was compared with live MySQL 8.4.13 metadata and passed; see TEST_STATUS.md.

## DEPARTMENTS

| Column | MySQL type | Key / purpose |
|---|---|---|
| DepartmentID | INT | PK |
| DepartmentName | VARCHAR(100) | Stored fact |
| NameKey | VARCHAR(100) | C/UQ |

## FOLDERS

| Column | MySQL type | Key / purpose |
|---|---|---|
| FolderID | INT | PK |
| FolderName | VARCHAR(100) | Stored fact |
| Description | VARCHAR(500) NULL | Stored fact |
| IsDefault | TINYINT UNSIGNED | Stored fact |
| IsActive | TINYINT UNSIGNED | Stored fact |
| CreatedAt | DATETIME | Stored fact |
| NameKey | VARCHAR(100) | C/UQ |

## SKILLS

| Column | MySQL type | Key / purpose |
|---|---|---|
| SkillID | INT | PK |
| FolderID | INT | FK |
| SkillName | VARCHAR(100) | Stored fact |
| Description | VARCHAR(500) NULL | Stored fact |
| IsActive | TINYINT UNSIGNED | Stored fact |
| CreatedAt | DATETIME | Stored fact |
| NameKey | VARCHAR(100) | C/UQ |

## EMPLOYEES

| Column | MySQL type | Key / purpose |
|---|---|---|
| EmployeeID | INT | PK |
| Revision | BIGINT UNSIGNED | TOKEN |
| FirstName | VARCHAR(100) | Stored fact |
| LastName | VARCHAR(100) | Stored fact |
| Gender | VARCHAR(30) NULL | Stored fact |
| DepartmentID | INT | FK |
| JobTitle | VARCHAR(100) | Stored fact |
| IsAvailable | TINYINT UNSIGNED | Stored fact |
| IsActive | TINYINT UNSIGNED | Stored fact |

## EMPLOYEE_SKILLS

| Column | MySQL type | Key / purpose |
|---|---|---|
| EmployeeSkillID | INT | PK |
| EmployeeID | INT | FK |
| SkillID | INT | FK |
| ExperienceYears | DECIMAL(4,1) NULL | Stored fact |
| ProficiencyLevel | TINYINT NULL | Stored fact |
| IsActive | TINYINT UNSIGNED | Stored fact |

## SCENARIOS

| Column | MySQL type | Key / purpose |
|---|---|---|
| ScenarioID | INT | PK |
| ClientName | VARCHAR(150) | Stored fact |
| BaseTitle | VARCHAR(200) | Stored fact |
| ProjectTitle | VARCHAR(220) | Stored fact |
| TitleSequence | INT | Stored fact |
| ProjectBrief | LONGTEXT | Stored fact |
| RequiredPeople | INT | Stored fact |
| OnlyAvailable | TINYINT UNSIGNED | Stored fact |
| Status | VARCHAR(12) | Stored fact |
| Version | INT | Stored fact |
| CreatedAt | DATETIME | Stored fact |
| UpdatedAt | DATETIME | Stored fact |
| TitleKey | VARCHAR(220) | C/UQ |

## SCENARIO_REQUIREMENTS

| Column | MySQL type | Key / purpose |
|---|---|---|
| ScenarioID | INT | PK,FK |
| SkillID | INT | PK,FK |
| RequiredCount | INT | Stored fact |

## SCENARIO_ASSIGNMENTS

| Column | MySQL type | Key / purpose |
|---|---|---|
| ScenarioID | INT | PK,FK |
| EmployeeID | INT | PK,FK |
| SkillID | INT | FK |
| ProficiencyAtSelection | TINYINT | Stored fact |
| SelectedAt | DATETIME | Stored fact |

## SKILLORA_EMPLOYEE_CLOCK

| Column | MySQL type | Key / purpose |
|---|---|---|
| ClockID | TINYINT UNSIGNED | PK |
| LastRevision | BIGINT UNSIGNED | Stored fact |

## DOCUMENT_COUNTERS

| Column | MySQL type | Key / purpose |
|---|---|---|
| CounterKey | VARCHAR(32) | PK |
| LastNumber | BIGINT UNSIGNED | Stored fact |

## SCENARIO_DOCUMENTS

| Column | MySQL type | Key / purpose |
|---|---|---|
| DocumentNumber | BIGINT UNSIGNED | PK |
| ScenarioID | INT NULL | FK |
| ScenarioVersion | INT | Stored fact |
| ProjectTitle | VARCHAR(220) | Stored fact |
| Snapshot | JSON | Stored fact |
| IssuedAt | DATETIME | Stored fact |
| Status | VARCHAR(10) | Stored fact |
| VoidReason | VARCHAR(500) NULL | Stored fact |
| VoidedAt | DATETIME NULL | Stored fact |


---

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


---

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


---

# Privacy boundaries and sequential document numbers

## Data minimization and presentation exports
The schema contains employee names, optional gender and project/client text. It does not collect TCKN, payment cards or salaries.
The supplied seed uses fictional records. There is no reason to introduce real national IDs or card numbers merely for a masking demonstration.
The analytics shortlist displays initials, and document downloads mask names and omit client briefs by default.
An explicit local checkbox enables unmasked exports. Stable employee IDs and other metadata can still identify a person;
masking is not anonymization and this local prototype does not claim general KVKK/GDPR certification.
Do not include passwords, real personnel records or client briefs in screenshots, GitHub or classroom exports.
Soft retirement retains records and is not erasure. Issued snapshots intentionally retain historical facts.
Production deployment would need an agreed retention policy, access controls, rights workflows and a separate privacy review.

## Issuance rule
Document numbers form one global sequence starting at 1; display numbers are SKL-000001, etc.
Numbers are assigned only by usp_IssueDocument in the same InnoDB transaction as the snapshot and counter update.
The procedure locks the default project row and the SCENARIO counter FOR UPDATE.
Failure rolls back both the document and the counter; AUTO_INCREMENT and display-title suffixes do not allocate document numbers.
Repeated requests for the same scenario/version return the original number, including after voiding; a new version can issue a new document.
Voiding requires a reason and retains the original number and immutable snapshot.
Deleting the source scenario sets the optional document FK to NULL; it does not remove the issued artifact.
Direct document deletion is blocked, and the runtime role has no table DML.
Continuity assumes the database is not reset and administrators do not bypass these controls.
This is a classroom scenario-document issuance policy, not a claim that these documents are statutory invoices.

## Workbench audit
Run `data backend/database/validate.sql`: retained document COUNT should equal MAX(DocumentNumber), and LastNumber should equal that MAX.
Demonstrate a failed issue, repeat request and void; verify that no committed number disappears.


---

# AI-assisted review and decisions - MySQL implementation

Reviewer assistance: ChatGPT/Codex. This section evaluates source design. Separate executed evidence is recorded in TEST_STATUS.md; the source review alone is not a test pass.
Review input: the final SQL components and FastAPI/React integration in this package.
Audit brief: examine keys, dependencies, MySQL compatibility, concurrent writes, history, privacy and reproducible delivery;
separate implementation from runtime evidence, and do not invent successful tests or competitor omissions.

## Strengths
- Canonical skills, unique employee-skill pairs and composite assignment FKs make selection identities explicit.
- Complete saves are atomic; candidate ranking excludes unassessed or inactive records.
- Assessed levels are saved as decision facts; changing totals and averages are computed in views.
- FOR UPDATE coordinates protected writers; expected versions reject stale employee/scenario forms.
- Issued snapshots use a transactional counter, idempotent version-based issuance and retention after voiding.
- The single master DDL, SQL seed and documented setup can be checked from a clean MySQL schema.

## Weaknesses and limits
- A single project row lock serializes writes; this is simple for a classroom demo but throughput has not been benchmarked.
- Employee version triggers can create additional clock contention; every writer must respect a consistent lock order.
- Scores transform 1..5 assessments; they are not calibrated predictions. Current labels can change in live scenario views.
- Issued snapshots intentionally duplicate some historical facts in JSON; their retention needs a production privacy policy.
- Localhost-only operation has no HTTP login or per-person audit identity.
- Client labels do not implement reusable customer account/contact management, and availability does not reserve hours.
- The 55 backend checks and browser flow passed on isolated MySQL 8.4.13; the final presentation laptop still needs its own setup rehearsal.

## Response to suggestions (addresses the instructor's earlier criticism)
| Suggestion | Decision and reason | Implementation / evidence still required |
|---|---|---|
| Use MySQL instead of SQL Server | Accepted: instructor requirement | PyMySQL, converted SQL, MySQL setup; live test passed; see TEST_STATUS.md |
| Keep canonical skill IDs and junctions | Retained: saved selections reference them | PK/UQ/FKs and retirement procedures |
| Store average team score as a field | Rejected: duplicates a changing aggregate | Summary/analytics views compute it |
| Treat Website (2) as gapless legal numbering | Rejected: display collision handling is a different rule | Separate transactional document ledger added |
| Add final advanced queries and charts | Accepted | Five-query pack and Insights page; live queries and browser checks passed; see TEST_STATUS.md |
| Split SCENARIO_BRIEFS automatically | Withdrawn: no independent brief lifecycle | ProjectBrief remains in SCENARIOS; ERD/documents aligned |
| Add CUSTOMERS solely to increase table count | Rejected: no independent customer-maintenance requirement | ClientName remains a scenario fact |
| Add production login now | Deferred: agreed local classroom scope | Scope is explicit; no production security claim |
| Replace the global lock with finer locks | Deferred until measured need | No performance improvement is claimed |
| Add sensitive national/card IDs to demonstrate masking | Rejected: unnecessary collection | Mask collected name/client fields; fictional fixture only |

## Four individual reflections - prompts for personal completion
These are not approved statements and must not be submitted as if each member already wrote them.
- Oğuzhan Şalcıoğlu (BO): explain which audit findings affect business value, privacy and issuance rules; state what you accept/reject and why.
- Fatih Burak Turhan (DD): evaluate keys, the 11-table final model, normalization and the intentional snapshot boundary.
- Miraç Emir Korkmaz (AID): critique the seed distribution, five query interpretations, concurrency and limitations of the AI review.
- Furkan Bulut (CED): evaluate real MySQL CRUD, readable native errors, stale drafts, chart refresh and reproducible setup.
Each member should write one personal paragraph and be able to defend the entire system.


---

# Verified results - 7 December 2026

Verification used a separate, temporary MySQL 8.4.13 instance bound to 127.0.0.1:33079.
No Windows service was installed and no pre-existing user database was changed. The temporary servers have been stopped.

| Check | Actual result |
|---|---|
| Clean frontend dependency installation from package-lock | Passed: npm ci |
| TypeScript and production build | Passed |
| Frontend request/state checks | 22 passed; simulated API responses |
| Complete backend suite on real MySQL | 55 passed, 0 failed, 0 skipped; 20.41 seconds |
| Clean master DDL and seed installation | Passed |
| Repeatable seed | Passed |
| Native MySQL 1062, 1451 and 1452 handling | Passed against real constraints |
| CRUD, confirmation, retirement, ranking and paging | Passed |
| Employee/scenario stale forms and concurrent writers | Passed |
| FOR UPDATE writer waiting and release | Passed |
| Document idempotency, failed issuance, retained void/source deletion and masking | Passed |
| Five standalone business-query results versus shared live views | Passed |
| All 11 physical tables, columns and MySQL types versus ERD source | Passed |
| SQL integrity audit | Passed |
| Browser live chart loading and React shortlist | Verified |
| Browser issue -> register -> void -> masked JSON download | Verified; SKL-000001 retained |
| Browser console errors during the checked flow | None recorded |

## Clean presentation fixture counts
60 fictional employees, 240 employee-skill assessments, 98 skills, 20 folders,
25 complete scenarios (20 saved, 5 archived), 52 available employees.
The source fixture was subsequently refined to use varied fictional names; the final complete 55-test run passed with that version.

## A defect found and fixed during verification
The installed PyMySQL driver represented custom SIGNAL error 51069 as signed -14467.
The API now normalizes signed 16-bit error numbers before mapping them, preserving stale-form and business alerts.
Positive and signed representations are covered by regression checks.

## Scope of this evidence
These are development checks on an isolated MySQL instance, not proof of a permanent installation on the presentation laptop.
Rehearse the final setup and five-minute walkthrough on that laptop. Optional legacy import from an independently staged
old schema was not exercised. The supplied fixture and native CRUD were exercised.
One dependency warning reported deprecation of httpx in Starlette's TestClient; it did not fail any check.

Raw backend output: `evidence/backend-tests-2026-12-07.txt`.
Summary counts and browser observations: `evidence/verification-2026-12-07.json`.


---

# Squad 10 live defense - 14 December 2026

## Before the session
Use the final MySQL schema, not the old SQL Server instance. Open Workbench and the app in advance.
Verify `/health/ready`, seed counts, both terminals, the GitHub link and a local backup of the presentation database.
Prepare a disposable test schema for native error/concurrency demonstrations. Do not run destructive fixtures in the presentation schema.

## Five-minute walkthrough
| Time | Demonstration |
|---|---|
| 0:00-0:40 | Explain the employee-skill quota problem and the prototype-first/frontend -> SQL -> backend development order. |
| 0:40-1:20 | Show the final ERD, one composite FK, schema evolution and a concise normalization proof. |
| 1:20-2:05 | Execute one advanced query and show matching Insights data; explain what the score does and does not mean. |
| 2:05-3:20 | Create/edit a real employee, build/save a scenario, reopen earlier steps and demonstrate assigned-skill confirmation. |
| 3:20-4:10 | Show a native MySQL duplicate/FK error and a stale form, or the two-session FOR UPDATE wait. |
| 4:10-5:00 | Issue a document, repeat the request, void it without removing the number, and download a masked snapshot. |

Do not attempt every feature in five minutes. Keep prepared tabs/results for deeper questions.

## Five-minute individual Q&A
Every member must explain: PK versus UQ; composite FKs; INNER/LEFT JOIN; NULL assessments; GROUP BY;
ROW_NUMBER versus DENSE_RANK; three normalization proofs; START TRANSACTION/COMMIT/ROLLBACK;
FOR UPDATE and row-lock release; employee tokens versus scenario versions; soft retirement versus hard deletion;
MySQL 1062 and 1451/1452; the route -> repository -> procedure -> table path; and the gapless issuance counter.

## Evidence still to collect after implementation
Record actual MySQL version, clean installation output, counts, query results, successful CRUD,
native errors, both concurrency sessions, chart refresh and document-continuity checks.
Update TEST_STATUS.md with dates/results instead of claiming an unexecuted pass.

## Working layout update
Working files use data backend/database for SQL, data backend/docs for report material, and data ui for React. All checks passed after relocation.

## Persistent local deployment update
MySQL now runs as the automatic SkilloraMySQL84 Windows service. The backend uses a restricted local account, reads persistent MySQL records and passes the post-restart readiness check. Source changes include a definer-scoped read-only readiness probe, verified through the application role. All 55 backend checks passed again. See LOCAL_SETUP.md for startup commands and the evidence record for actual results.
