from dataclasses import replace
import os,uuid
from fastapi.testclient import TestClient
import pytest
from app.config import Settings
from app.database import Database
from app.main import create_app
from scripts.install_database import install

@pytest.fixture(scope='session')
def sql_settings():
    host=os.getenv('MYSQL_TEST_HOST')
    user=os.getenv('MYSQL_TEST_USER')
    if not host or not user:
        pytest.skip('Set MYSQL_TEST_HOST and MYSQL_TEST_USER to run disposable MySQL integration tests.')
    database='skillora_test_'+uuid.uuid4().hex[:12]
    settings=Settings(host=host,port=int(os.getenv('MYSQL_TEST_PORT','3306')),database=database,
        username=user,password=os.getenv('MYSQL_TEST_PASSWORD',''),query_timeout=30)
    assert database.startswith('skillora_test_') and len(database)==26
    try:
        install(settings,fresh=True,seed=True,create_database=True)
        yield settings
    finally:
        # Only the freshly generated schema above can be removed, never MYSQL_DATABASE.
        assert database.startswith('skillora_test_') and len(database)==26
        with Database(settings).connect(select_database=False) as connection,connection.cursor() as c:
            c.execute(f'DROP DATABASE IF EXISTS `{database}`')

@pytest.fixture
def client(sql_settings):
    with TestClient(create_app(sql_settings)) as c: yield c

@pytest.fixture
def resources(client):
    folder=client.post('/api/folders',json={'name':'Test '+uuid.uuid4().hex[:10]}).json()
    skill=client.post('/api/skills',json={'name':'Skill '+uuid.uuid4().hex[:10],'folderId':folder['id']}).json()
    department=client.get('/api/departments').json()[0]
    return {'folder':folder,'skill':skill,'department':department}

def employee_payload(resources,level=5,available=True,first_name='Test',skills=True):
    return {'firstName':first_name,'lastName':'Person','departmentId':resources['department']['id'],
        'jobTitle':'Developer','gender':'Not specified','isAvailable':available,
        'skills':[{'skillId':resources['skill']['id'],'proficiencyLevel':level,'experienceYears':2.5}] if skills else []}

def scenario_payload(resources,employees,title=None):
    return {'clientName':'Test client','projectTitle':title or 'Project '+uuid.uuid4().hex[:10],
        'projectBrief':'Integration fixture','requiredPeople':len(employees),'onlyAvailable':True,
        'requirements':[{'skillId':resources['skill']['id'],'count':len(employees)}],
        'assignments':[{'employeeId':p['id'],'skillId':resources['skill']['id']} for p in employees]}
