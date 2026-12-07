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
