# Skillora - MySQL edition

Employee Skills & Scenario-Based Project Matching System, Squad 10.

- `app/data ui/`: React, TypeScript, SCSS, Axios and Redux Toolkit.
- `app/data backend/`: FastAPI, parameterized MySQL queries and PyMySQL.
- `sql/`: MySQL 8.4 / InnoDB master DDL, coherent fictional seed, five business queries and audits.

## Folder layout

```text
Skillora-halicproject/
  app/
    data backend/   FastAPI source, scripts and tests
    data ui/        React source, SCSS and frontend checks
  sql/              Executable MySQL master DDL, seed, views and business queries
  README.md
```

This is the Lab 3 submission layout. The backend discovers `/sql` relative to its source file,
so cloning to a different directory does not require absolute-path edits.

The final report is submitted separately through Classroom. This repository contains the application,
SQL scripts, tests and setup instructions.


## Requirements

MySQL **8.4 LTS**, MySQL Workbench (or DBeaver), Python **3.12-3.14**, Node.js **22 LTS**.
Official MySQL download: https://dev.mysql.com/downloads/mysql/8.4.html?os=3 .
Install/start MySQL first; SQL files and the Python backend do not install a Windows database service.
`requirements.lock.txt` contains the exact Python dependencies used in the successful test run.
This is a localhost classroom application; it has no HTTP login. Do not expose it to the public internet.

## 1. Configure and install the database

From the repository root, open PowerShell and enter the backend folder:

```powershell
cd "app/data backend"
```

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.lock.txt
Copy-Item .env.example .env
```

Edit `.env` locally. For installation, set `MYSQL_USER` and `MYSQL_PASSWORD` to a MySQL installation administrator.
Set `MYSQL_DATABASE=skillora` (or choose a new schema name). Do not share or commit passwords.

```powershell
.\.venv\Scripts\python.exe -m scripts.install_database --create-database --fresh --seed
```

`--fresh` requires no existing project tables. It never drops or resets a database.
The administrator needs schema creation, routine/trigger/view creation, role creation and GRANT permissions.

Workbench alternative: create/select an empty schema with utf8mb4, then execute **all** of
`sql/01_schema_ddl.sql`, followed by `sql/02_data_seed.sql`. No other file is needed for a fresh installation.
The master contains its reviewed component scripts, so do not run the component files again during fresh setup.

## 2. Use a restricted application login

While `.env` still contains the installation administrator:

```powershell
.\.venv\Scripts\python.exe -m scripts.create_app_user --user skillora_local --host 127.0.0.1
```

The password is requested locally without being echoed. Update `.env` with this new login afterwards.
Its `skillora_app` role has reads and approved procedure execution; direct INSERT/UPDATE/DELETE is not granted.

```powershell
.\.venv\Scripts\python.exe -m scripts.doctor
.\start.cmd
```

API: http://127.0.0.1:8000/docs; liveness: `/health`; real MySQL/schema readiness: `/health/ready`.
If another API is using port 8000, stop it or change `API_PORT`; also update the frontend proxy target.

## 3. Start the interface

In a second terminal at the repository root:

```powershell
cd "app/data ui"
npm ci
npm run dev
```

Open http://127.0.0.1:5173. The Vite proxy forwards `/api` to FastAPI.
Skills and Scenarios preserve their existing workflows. **Insights** adds database-backed charts,
an available candidate shortlist and the issued-document register.
The frontend does not use a mock data service; fictional demonstration rows are stored in MySQL.

## What the seed creates

The canonical seed retains the initial 39 skill IDs, adds richer categories and skills, and defines
60 fictional employees with 240 assessments and 25 complete saved/archived scenarios.
It is repeatable and does not replace existing employees or scenarios. Deleted or changed fixture records
are not silently restored. `scripts.doctor` prints actual counts; a clean isolated MySQL 8.4.13 installation verified those counts.

```powershell
.\.venv\Scripts\python.exe -m scripts.seed_presentation
```

## Documents and privacy

Open a saved scenario, then choose **Issue document**. A committed issue gets `SKL-000001`, etc.
Repeating the same scenario/version returns its original document. The counter rolls back on failure.
Voiding retains the number and snapshot; deleting the source scenario retains its issued document.
Insights downloads mask names and omit client briefs by default. Masking is not anonymization or a legal compliance certification.

## Checks

From `app/data ui`, run `npm test` and `npm run build`. The 22 frontend checks use simulated API responses;
they do not establish a live MySQL connection.

From `app/data backend`, install the test dependencies and run the non-database checks:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\python.exe -m pytest -q -m "not integration"
```

For the real MySQL checks, configure a local test administrator without committing its credentials:

```powershell
$env:MYSQL_TEST_HOST="127.0.0.1"
$env:MYSQL_TEST_PORT="3306"
$env:MYSQL_TEST_USER="your_local_test_administrator"
$env:MYSQL_TEST_PASSWORD="enter_locally"
.\.venv\Scripts\python.exe -m pytest -q
```

The fixture creates and removes only its own randomly named `skillora_test_*` schema and temporary test
logins. The administrator needs schema creation/deletion, routines, triggers, views, roles and grants.
Missing test connection variables cause integration checks to skip; a skip is not a database test pass.
The full backend suite contains 55 checks. Its physical-model comparison uses the expected schema fixture
in `tests/fixtures/physical_schema.mmd` and live MySQL metadata.

For manual checks, run `sql/03_business_queries.sql` and `sql/validate.sql` in Workbench. The two files
in `sql/demo/` demonstrate row-lock waiting with two sessions. Prepare MySQL Workbench and the application
before the live defense; rehearse five minutes of demonstration and five minutes of questions.

Never run integration fixtures in your presentation database. Never upload `.env`, database backups,
virtual environments, `node_modules` or database-client credentials.
