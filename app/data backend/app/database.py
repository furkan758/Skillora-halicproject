"""Short-lived MySQL connections; stored procedures own write transactions."""
from contextlib import contextmanager
import re
import pymysql
from pymysql.cursors import DictCursor
from .config import Settings
from .errors import ApiError, database_error

class Database:
    def __init__(self, settings: Settings):
        self.settings = settings

    @contextmanager
    def connect(self, *, select_database=True):
        connection = None
        try:
            options = self.settings.connection_options(select_database=select_database)
            connection = pymysql.connect(**options, cursorclass=DictCursor)
            with connection.cursor() as cursor:
                cursor.execute("SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci")
                cursor.execute("SET SESSION time_zone = '+00:00'")
                cursor.execute("SET SESSION sql_mode = 'STRICT_TRANS_TABLES,ONLY_FULL_GROUP_BY,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION'")
            yield connection
        except ValueError:
            raise ApiError(503, "database_not_configured", "Configure the MySQL connection in data backend/.env.") from None
        except pymysql.MySQLError as error:
            raise database_error(error) from None
        finally:
            if connection is not None:
                connection.close()

    def query(self, sql, params=()):
        with self.connect() as connection, connection.cursor() as cursor:
            cursor.execute(sql, params or None)
            return list(cursor.fetchall()) if cursor.description else []

    def procedure(self, name, params=()):
        if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", name):
            raise ValueError("Invalid internal procedure name.")
        results = []
        with self.connect() as connection, connection.cursor() as cursor:
            cursor.callproc(name, params)
            while True:
                if cursor.description:
                    results.append(list(cursor.fetchall()))
                if not cursor.nextset():
                    break
        return results
