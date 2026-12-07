"""Run the canonical repeatable fictional MySQL seed; never reset a database."""
from app.config import get_settings
from app.database import Database
from scripts.install_database import execute_file,SQL_DIR
def seed_presentation(repo):
    with repo.db.connect() as connection: execute_file(connection,SQL_DIR/'02_data_seed.sql')
    return {'overview':repo.overview(),'folders':len(repo.catalog()['folders']),
            'scenarios':repo.list_scenarios(1,'','SAVED')['total']+repo.list_scenarios(1,'','ARCHIVED')['total']}
def main():
    from app.repositories.skillora import SkilloraRepository
    print(seed_presentation(SkilloraRepository(Database(get_settings()))))
if __name__=='__main__': main()
