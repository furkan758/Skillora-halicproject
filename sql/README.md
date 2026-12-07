# Executable MySQL 8.4 scripts

On a new empty utf8mb4 schema, run **01_schema_ddl.sql**, then **02_data_seed.sql**.
The master DDL includes the reviewed component scripts, views, routines, triggers and permissions;
do not run the components a second time for a fresh installation. DDL is not an automatic migration.

- `03_business_queries.sql`: five analytical queries with joins, aggregates and window functions.
- `validate.sql`: integrity audit queries.
- `demo/`: two-session locking demonstration.
- `internal/01_tables.sql` and numbered component files: maintained source for the master DDL.
- `05_upgrade_legacy.sql`: optional legacy path; not required for a new schema and not claimed tested.

Alternatively, run the database installer from `app/data backend` as documented in the root README.
Regenerate the master with `python -m scripts.build_master_ddl` from that backend folder.
The seed uses fictional records. Do not commit database credentials, backups or data directories.
