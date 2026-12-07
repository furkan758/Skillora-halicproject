# Lab 3 MySQL final submission - 7 December 2026

This revision replaces the earlier SQL Server implementation with the tested MySQL 8.4/InnoDB edition.
React/TypeScript/SCSS and FastAPI/PyMySQL retain the Skills, Scenarios and Insights workflows.
The final report includes actual query, CRUD, native-error, locking and document-number evidence,
the four member reflections, and an operational-benefit case study without an unsupported financial ROI claim.

## Packaging changes

- Previous `data backend` and `data ui` source folders are under `/app`.
- Previous `data backend/database` is now the single canonical `/sql` folder.
- Backend SQL discovery uses the repository root relative to `app/config.py`; no machine-specific path.
- Root setup instructions and documentation links follow this layout.
- No local `.env`, credentials, virtual environment, node_modules or MySQL data directory is included.

The report's recorded source manifest describes the earlier reviewed desktop layout. These SQL contents
are unchanged; the packaging changes above are subsequent. `source-manifest.json` records this repository
edition's SQL and application source hashes. Historical desktop deployment records are evidence of
that computer, not an assertion that a fresh clone already has a database or credentials.

## Verification

Final checks for this repository layout are recorded in `GITHUB_VERIFICATION.md` before publication.
The original report evidence includes 55 real-MySQL backend checks, 22 frontend checks and browser captures.
The frontend unit checks use simulated responses; they alone do not prove MySQL connectivity.
Optional legacy import, production throughput and human time/financial ROI were not measured.

Before the live defense, rehearse the five-minute walkthrough on the presentation laptop with
MySQL Workbench and the application open. Each member is responsible for the whole project.
