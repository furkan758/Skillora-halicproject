from pathlib import Path
import re
import pytest
from app.database import Database
from app.config import SQL_DIR
from scripts.install_database import statements
from scripts.build_master_ddl import master_text

pytestmark=pytest.mark.integration

def test_five_business_queries_match_their_live_views(sql_settings):
    names=['DEPARTMENTS','SKILLS','DEMAND','CANDIDATES','SCENARIOS']
    orders=['DepartmentName,DepartmentID','TeamMemberCount DESC,SkillName,SkillID',
            'RequestedPlaces DESC,SkillID','SkillID,CandidateRank','ScoreRank,ScenarioID']
    result_sets=[]
    with Database(sql_settings).connect() as connection,connection.cursor() as cursor:
        for statement in statements((SQL_DIR/'03_business_queries.sql').read_text(encoding='utf-8')):
            cursor.execute(statement)
            if cursor.description:result_sets.append(list(cursor.fetchall()))
        assert len(result_sets)==5
        for result,name,order in zip(result_sets,names,orders):
            cursor.execute(f'SELECT * FROM vw_ANALYTICS_{name} ORDER BY {order}')
            assert result==list(cursor.fetchall())

def test_physical_erd_columns_and_types_match_mysql(sql_settings):
    source=(Path(__file__).parent/'fixtures/physical_schema.mmd').read_text(encoding='utf-8')
    expected={}
    current=None
    for line in source.splitlines():
        match=re.fullmatch(r'\s+(\w+) \{',line)
        if match:current=match.group(1);expected[current]={};continue
        if line.strip()=='}':current=None;continue
        if current:
            typ,column,*_=line.split()
            typ=typ.removesuffix('_NULL').replace('_UNSIGNED',' unsigned').replace('_',',').lower()
            expected[current][column]=typ
    rows=Database(sql_settings).query('SELECT UPPER(TABLE_NAME) AS TableName,COLUMN_NAME AS ColumnName,COLUMN_TYPE AS ColumnType '
        'FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN '
        '(SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_TYPE=\'BASE TABLE\')')
    actual={}
    for row in rows:actual.setdefault(row['TableName'],{})[row['ColumnName']]=row['ColumnType'].lower()
    assert len(actual)==11
    assert actual==expected
    assert (SQL_DIR/'01_schema_ddl.sql').read_text(encoding='utf-8')==master_text()

def test_sql_invariant_audit_is_clean(sql_settings):
    db=Database(sql_settings)
    with db.connect() as connection,connection.cursor() as cursor:
        for statement in statements((SQL_DIR/'validate.sql').read_text(encoding='utf-8')):
            cursor.execute(statement)
            if cursor.description:
                for row in cursor.fetchall():
                    if 'Failures' in row: assert row['Failures']==0
                    if 'ExpectedOne' in row: assert row['ExpectedOne']==1
                    if 'RetainedNumbers' in row:assert row['RetainedNumbers']==row['LastNumber']
