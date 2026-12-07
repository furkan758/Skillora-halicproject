"""Show MySQL connection fields without printing a password."""
from app.config import get_settings
def main():
    s = get_settings()
    print(f"Driver: MySQL 8+\nHost: {s.host}\nPort: {s.port}\nDatabase: {s.database}\nUsername: {s.username}\nPassword: enter locally; never commit it.")
if __name__ == "__main__":
    main()
