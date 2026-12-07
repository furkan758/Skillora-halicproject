from concurrent.futures import ThreadPoolExecutor
import threading,time
import pytest
from fastapi.testclient import TestClient
from app.database import Database
from app.main import create_app
from conftest import employee_payload,scenario_payload
pytestmark=pytest.mark.integration

def test_native_mysql_unique_and_foreign_key_errors(sql_settings,resources):
    from app.errors import ApiError
    db=Database(sql_settings)
    for sql,params,expected in [
        ('INSERT INTO DEPARTMENTS(DepartmentName) VALUES(%s)',('Unassigned',),'duplicate_record'),
        ('INSERT INTO SKILLS(FolderID,SkillName) VALUES(%s,%s)',(2147483647,'Native FK fixture'),'related_record'),
        ('DELETE FROM FOLDERS WHERE FolderID=%s',(resources['folder']['id'],),'related_record'),
    ]:
        with pytest.raises(ApiError) as caught: db.query(sql,params)
        assert caught.value.status==409 and caught.value.code==expected

def saved(client,resources):
    person=client.post('/api/employees',json=employee_payload(resources)).json()
    scenario=client.post('/api/scenarios',json=scenario_payload(resources,[person])).json()
    return person,scenario

def test_analytics_are_database_backed_and_refresh_after_crud(client,resources):
    person,scenario=saved(client,resources)
    result=client.get('/api/analytics')
    assert result.status_code==200,result.text
    data=result.json()
    assert any(s['ScenarioID']==scenario['id'] for s in data['scenarios']) or len(data['scenarios'])==10
    candidates=[p for p in data['candidates'] if p['SkillID']==resources['skill']['id']]
    assert candidates[0]['EmployeeID']==person['id'] and candidates[0]['Compatibility']==100
    assert person['firstName'] not in candidates[0]['DisplayName']
    assert client.delete('/api/employees/'+str(person['id'])).status_code==204
    assert not any(p['EmployeeID']==person['id'] for p in client.get('/api/analytics').json()['candidates'])

def test_document_numbering_idempotency_snapshot_masking_and_void(client,resources,sql_settings):
    person,record=saved(client,resources)
    endpoint=f"/api/scenarios/{record['id']}/documents"
    result=client.post(endpoint,json={'expectedVersion':record['version']})
    assert result.status_code==201,result.text
    document=result.json();number=document['number']
    assert document['namesMasked'] and document['snapshot']['clientName']=='[masked]'
    assert client.post(endpoint,json={'expectedVersion':record['version']}).json()['number']==number
    full=client.get('/api/documents/'+str(number),params={'maskNames':False}).json()
    assert full['snapshot']['team'][0]['firstName']==person['firstName']
    voided=client.post(f'/api/documents/{number}/void',json={'reason':'Classroom correction'})
    assert voided.status_code==200 and voided.json()['status']=='VOID'
    assert client.post(f'/api/documents/{number}/void',json={'reason':'Again'}).status_code==409
    archived=client.post(f"/api/scenarios/{record['id']}/archive",json={'expectedVersion':record['version']}).json()
    assert client.request('DELETE',f"/api/scenarios/{record['id']}",json={'expectedVersion':archived['version']}).status_code==204
    retained=client.get(f'/api/documents/{number}',params={'maskNames':False}).json()
    assert retained['scenarioId'] is None and retained['snapshot']==full['snapshot']
    db=Database(sql_settings)
    audit=db.query('SELECT COUNT(*) AS n,COALESCE(MAX(DocumentNumber),0) AS maximum FROM SCENARIO_DOCUMENTS')[0]
    assert audit['n']==audit['maximum']
    from app.errors import ApiError
    with pytest.raises(ApiError): db.query('DELETE FROM SCENARIO_DOCUMENTS WHERE DocumentNumber=%s',(number,))

def test_failed_issue_does_not_consume_number(client,sql_settings):
    db=Database(sql_settings)
    before=db.query("SELECT LastNumber FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO'")[0]['LastNumber']
    assert client.post('/api/scenarios/2147483647/documents',json={'expectedVersion':1}).status_code==404
    assert db.query("SELECT LastNumber FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO'")[0]['LastNumber']==before

def test_parallel_document_requests_share_one_issued_number(client,resources,sql_settings):
    _,record=saved(client,resources)
    def issue(_):
        with TestClient(create_app(sql_settings)) as other:
            return other.post(f"/api/scenarios/{record['id']}/documents",json={'expectedVersion':record['version']})
    with ThreadPoolExecutor(max_workers=2) as pool: results=list(pool.map(issue,range(2)))
    assert [r.status_code for r in results]==[201,201]
    assert results[0].json()['number']==results[1].json()['number']

def test_innodb_for_update_blocks_a_protected_writer(sql_settings):
    db=Database(sql_settings)
    started=threading.Event()
    def waiting():
        started.set()
        return db.procedure('usp_SaveFolder',('Lock demo '+str(time.time_ns()),None,None))
    with db.connect() as connection,connection.cursor() as cursor,ThreadPoolExecutor(max_workers=1) as pool:
        cursor.execute('START TRANSACTION')
        cursor.execute('SELECT FolderID FROM FOLDERS WHERE IsDefault=1 FOR UPDATE')
        future=pool.submit(waiting)
        try:
            assert started.wait(2)
            time.sleep(0.25)
            assert not future.done()
        finally: connection.rollback()
        assert future.result(timeout=8)[0][0]['FolderID']>0
