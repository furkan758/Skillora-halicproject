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

## Working-folder layout verification
The project now mirrors advanced proje: data backend and data ui at the root; database and docs inside data backend.
After relocation, all 55 backend checks, all 22 frontend checks and the production build passed again.

## Persistent local installation
The separate local MySQL service SkilloraMySQL84 was installed after the isolated development checks.
It is automatic, bound to loopback port 3306, and uses NetworkService. Restart and real backend/browser
connectivity were verified. The runtime-role readiness check was corrected without broadening its privileges.
All 55 backend checks passed again in 20.41 seconds. See LOCAL_SETUP.md and the permanent setup evidence JSON.
The earlier no-Windows-service statement refers only to the disposable test instance.
