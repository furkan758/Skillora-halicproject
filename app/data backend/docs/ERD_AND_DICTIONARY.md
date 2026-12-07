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
