# Checks and evidence collection

## Frontend
From `app/data ui`: `npm run build` then `npm test`.
These checks use simulated API responses. They do not prove a live database connection.

## Backend without a database
From `app/data backend`:
```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\python.exe -m pytest -q -m "not integration"
```

## Disposable real MySQL integration tests
Set test administrator credentials locally (do not commit them):
```powershell
$env:MYSQL_TEST_HOST="127.0.0.1"
$env:MYSQL_TEST_PORT="3306"
$env:MYSQL_TEST_USER="your_local_test_administrator"
$env:MYSQL_TEST_PASSWORD="enter_locally"
.\.venv\Scripts\python.exe -m pytest -q -m integration
```
The fixture creates only `skillora_test_` plus a random suffix, installs the master and seed, and removes that exact generated schema.
It never uses MYSQL_DATABASE for cleanup. Administrator permissions include CREATE/DROP DATABASE, routines/triggers/views, roles/GRANT and temporary users.
The role test creates and removes a random test login. Existing application schemas/users are not reset.
Missing test connection variables cause integration tests to skip, which must not be reported as a database test pass.

## Manual Workbench checks
Run `sql/03_business_queries.sql` and `sql/validate.sql` on the prepared presentation schema.
Use `sql/demo/session_a.sql` and `session_b.sql` in two tabs to demonstrate row-lock waiting.
Capture actual MySQL 1062 (duplicate canonical name), 1452 (nonexistent FK) and 1451 (referenced-parent deletion)
in a disposable schema and show the corresponding API alerts. UI validation can prevent invalid input before SQL;
use the integration tests or a prepared database fixture when demonstrating native errors.
No test result may be invented; save outputs/screenshots under an untracked local evidence directory.
