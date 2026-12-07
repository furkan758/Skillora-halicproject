"""Regenerate the standalone 01 master from the reviewed SQL component files."""
from app.config import SQL_DIR
SQL=SQL_DIR
PARTS=['internal/01_tables.sql','03_views.sql','04_operations.sql','07_api_operations.sql',
       '08_lifecycle.sql','09_employee_versions.sql','10_documents.sql','11_analytics.sql','12_app_permissions.sql']
def master_text():
    return '-- Skillora MySQL 8.4 standalone master DDL. Empty schema only.\n-- Run this file, then 02_data_seed.sql. Regenerate with scripts.build_master_ddl.\n\n'+\
        '\n\n'.join('-- BEGIN '+name+'\n'+(SQL/name).read_text(encoding='utf-8').strip()+'\n-- END '+name for name in PARTS)+'\n'
if __name__=='__main__':
    (SQL/'01_schema_ddl.sql').write_text(master_text(),encoding='utf-8')
    print('Regenerated standalone master DDL.')
