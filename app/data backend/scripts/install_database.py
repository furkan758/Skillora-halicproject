"""Install canonical repository /sql scripts into an explicitly configured MySQL schema."""
import argparse
from pathlib import Path
import re
from app.config import SQL_DIR, get_settings
from app.database import Database
from app.errors import ApiError

INSTALL_FILES = ["01_schema_ddl.sql", "03_views.sql", "04_operations.sql",
                 "07_api_operations.sql", "08_lifecycle.sql", "09_employee_versions.sql",
                 "10_documents.sql", "11_analytics.sql", "12_app_permissions.sql"]

def statements(text):
    """Understand Workbench DELIMITER directives without sending them to MySQL."""
    delimiter, buffered = ";", ""
    for line in text.splitlines(keepends=True):
        match = re.fullmatch(r"\s*DELIMITER\s+(\S+)\s*", line, re.I)
        if match:
            if buffered.strip() and not all(not x.strip() or x.lstrip().startswith('--') for x in buffered.splitlines()):
                raise ValueError("Unterminated SQL before DELIMITER.")
            buffered, delimiter = "", match.group(1)
            continue
        if line.lstrip().startswith(("--", "#")):
            continue
        buffered += line
        if buffered.rstrip().endswith(delimiter):
            statement = buffered.rstrip()[:-len(delimiter)].strip()
            if statement:
                yield statement
            buffered = ""
    if buffered.strip() and not all(not x.strip() or x.lstrip().startswith('--') for x in buffered.splitlines()):
        raise ValueError("Unterminated final SQL statement.")

def execute_file(connection, path: Path):
    with connection.cursor() as cursor:
        for statement in statements(path.read_text(encoding="utf-8-sig")):
            cursor.execute(statement)
            while cursor.nextset():
                pass

def install(settings, *, fresh=False, seed=False, create_database=False):
    database = Database(settings)
    if create_database:
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]{0,63}", settings.database):
            raise ValueError("Use a database name starting with a letter, containing only letters, digits and underscores.")
        with database.connect(select_database=False) as connection, connection.cursor() as cursor:
            cursor.execute(f"CREATE DATABASE IF NOT EXISTS `{settings.database}` CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_ci")
    with database.connect() as connection:
        for name in ["01_schema_ddl.sql"] if fresh else INSTALL_FILES[1:]:
            execute_file(connection, SQL_DIR/name)
            print("Installed " + name)
        if seed:
            execute_file(connection, SQL_DIR/"02_data_seed.sql")
            print("Installed 02_data_seed.sql (catalogue and fictional presentation records)")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fresh", action="store_true", help="Require an empty project schema; never drop existing tables.")
    parser.add_argument("--seed", action="store_true", help="Add repeatable fictional demonstration data.")
    parser.add_argument("--create-database", action="store_true")
    args = parser.parse_args()
    install(get_settings(), fresh=args.fresh, seed=args.seed, create_database=args.create_database)
    print("MySQL setup completed. No existing database was reset.")

if __name__ == "__main__":
    try:
        main()
    except (ApiError, ValueError) as error:
        raise SystemExit(f"Setup failed: {error}") from None
