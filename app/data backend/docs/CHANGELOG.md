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

- Restored the familiar data backend / data ui folder layout at the user's request. SQL discovery, report paths, setup instructions and tests were updated and reverified.

- Fix readiness for a role that can execute procedures but cannot see routine metadata. Use usp_ApplicationReadiness with definer-scoped read-only checks; add restricted-role readiness to the integration check.
