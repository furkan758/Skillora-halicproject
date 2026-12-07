"""MySQL settings. Reading configuration never opens a connection."""
from dataclasses import dataclass
from functools import lru_cache
import os
from pathlib import Path
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parents[1]
PROJECT_ROOT = ROOT.parent.parent
SQL_DIR = PROJECT_ROOT / "sql"
DOCS_DIR = ROOT / "docs"

@dataclass(frozen=True)
class Settings:
    host: str = "127.0.0.1"
    port: int = 3306
    database: str = ""
    username: str = ""
    password: str = ""
    connection_timeout: int = 5
    query_timeout: int = 15
    cors_origins: tuple[str, ...] = ("http://127.0.0.1:5173", "http://localhost:5173")

    def connection_options(self, *, select_database=True):
        if not self.database or not self.username:
            raise ValueError("Set MYSQL_DATABASE and MYSQL_USER in data backend/.env.")
        if not 1 <= self.port <= 65535:
            raise ValueError("MYSQL_PORT must be between 1 and 65535.")
        options = dict(host=self.host, port=self.port, user=self.username,
                       password=self.password, charset="utf8mb4", autocommit=True,
                       connect_timeout=self.connection_timeout, read_timeout=self.query_timeout,
                       write_timeout=self.query_timeout)
        if select_database:
            options["database"] = self.database
        return options

@lru_cache
def get_settings():
    load_dotenv(ROOT / ".env", override=False)
    return Settings(host=os.getenv("MYSQL_HOST", "127.0.0.1"),
        port=int(os.getenv("MYSQL_PORT", "3306")), database=os.getenv("MYSQL_DATABASE", ""),
        username=os.getenv("MYSQL_USER", ""), password=os.getenv("MYSQL_PASSWORD", ""),
        connection_timeout=int(os.getenv("MYSQL_CONNECT_TIMEOUT", "5")),
        query_timeout=int(os.getenv("MYSQL_QUERY_TIMEOUT", "15")),
        cors_origins=tuple(x.strip() for x in os.getenv("CORS_ORIGINS",
            "http://127.0.0.1:5173,http://localhost:5173").split(",") if x.strip()))
