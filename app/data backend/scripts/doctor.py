import sys
import pymysql
from app.config import get_settings
from app.database import Database
from app.errors import ApiError
from app.repositories.skillora import SkilloraRepository
def main():
    s=get_settings()
    print('Python:',sys.version.split()[0])
    print('Driver: PyMySQL')
    print('Host:',s.host,'Port:',s.port,'Database:',s.database or 'not configured')
    db=Database(s)
    print('Server version:',db.query('SELECT VERSION() AS Version')[0]['Version'])
    print('Readiness:',SkilloraRepository(db).ready())
    for table in ['DEPARTMENTS','FOLDERS','SKILLS','EMPLOYEES','EMPLOYEE_SKILLS','SCENARIOS','SCENARIO_REQUIREMENTS','SCENARIO_ASSIGNMENTS','SCENARIO_DOCUMENTS']:
        print(table,db.query(f'SELECT COUNT(*) AS n FROM {table}')[0]['n'])
if __name__=='__main__':
    try: main()
    except ApiError as e: raise SystemExit(f'Connection check failed: {e.message}') from None
