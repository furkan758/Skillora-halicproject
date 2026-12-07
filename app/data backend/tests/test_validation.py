import pymysql
import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.errors import database_error
from app.main import create_app


@pytest.fixture
def no_database():
    with TestClient(create_app(Settings())) as client:
        yield client


def test_liveness_and_docs_do_not_require_sql(no_database):
    assert no_database.get("/health").json()["status"] == "ok"
    assert no_database.get("/docs").status_code == 200
    assert no_database.get("/openapi.json").status_code == 200
    response = no_database.get("/health/ready")
    assert response.status_code == 503
    assert response.json()["code"] == "database_not_configured"


@pytest.mark.parametrize("body", [{"name": " "}, {"name": "X", "folderId": "1"},
    {"name": "X", "folderId": True}, {"name": "X", "folderId": 1, "unexpected": 1}])
def test_invalid_skill_never_reaches_sql(no_database, body):
    assert no_database.post("/api/skills", json=body).status_code == 422


def test_ids_and_pages_are_validated(no_database):
    assert no_database.get("/api/employees/0").status_code == 422
    assert no_database.get("/api/employees?page=0").status_code == 422
    assert no_database.post("/api/scenarios/candidates", json={"skillId": 1, "page": -1}).status_code == 422


def test_sql_errors_hide_raw_query_and_password():
    error = database_error(pymysql.err.OperationalError(51045, "Scenario changed secret SQL"))
    assert error.status == 409 and error.code == "stale_scenario"
    assert "secret" not in error.message


def test_mysql_credentials_are_values_not_connection_string_fragments():
    settings=Settings(host="server",database="db",username="user",password="x;user=other")
    options=settings.connection_options()
    assert options['password']=="x;user=other" and options['user']=='user'


def test_cors_is_limited_to_frontend_origins(no_database):
    response = no_database.options("/api/employees", headers={"Origin": "http://localhost:5173", "Access-Control-Request-Method": "GET"})
    assert response.headers["access-control-allow-origin"] == "http://localhost:5173"
    response = no_database.options("/api/employees", headers={"Origin": "https://other.example", "Access-Control-Request-Method": "GET"})
    assert "access-control-allow-origin" not in response.headers


@pytest.mark.parametrize('errno,status,code',[(1062,409,'duplicate_record'),(1451,409,'related_record'),
    (1452,409,'related_record'),(3819,422,'database_rule'),(1213,409,'write_conflict'),
    (-14467,409,'stale_employee'),(-14491,409,'stale_scenario')])
def test_native_mysql_errors_become_readable_api_errors(errno,status,code):
    error=database_error(pymysql.err.IntegrityError(errno,'secret SQL and credentials'))
    assert (error.status,error.code)==(status,code)
    assert 'secret' not in error.message
