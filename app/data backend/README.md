# Skillora FastAPI backend - MySQL 8.4

Follow the root README for installation. This folder is `app/data backend`; canonical SQL is in `/sql` at the repository root.

## Commands

```powershell
.\.venv\Scripts\python.exe -m scripts.install_database --create-database --fresh --seed
.\.venv\Scripts\python.exe -m scripts.doctor
.\.venv\Scripts\python.exe -m scripts.run
```

The installer reads Workbench DELIMITER directives and drains all result sets.
Write procedures own their transactions; connections use autocommit for independent reads.
All request values are bound with PyMySQL; procedure names are internal constants.
The API preserves numeric IDs, 15-record directories, five-person candidate pages,
assigned-skill confirmation, retirement, scenario lifecycle and stale-form conflicts.

## New endpoints

- `GET /api/analytics`: five live analytical datasets from MySQL views.
- `POST /api/scenarios/{id}/documents`: issue an immutable snapshot; send `expectedVersion`.
- `GET /api/documents?page=1`: retained document numbers, 15 per page.
- `GET /api/documents/{number}?maskNames=true`: masked snapshot download by default.
- `POST /api/documents/{number}/void`: send a nonblank `reason`; retain its number and original facts.

Native MySQL 1062, 1451, 1452, 3819, 1205 and 1213 errors are mapped to readable English API errors.
Business error numbers 510xx keep their existing meanings. Raw SQL and passwords are not returned.
Open the running API's `/docs` page for the complete request contracts. See the root README for setup and tests.
