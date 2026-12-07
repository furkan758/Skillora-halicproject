"""Create a local runtime login using installation-admin .env settings; prompt for its password."""
import argparse,getpass,re
from app.config import get_settings
from app.database import Database
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--user',default='skillora_local')
    p.add_argument('--host',default='127.0.0.1',choices=['127.0.0.1','localhost'])
    args=p.parse_args()
    if not re.fullmatch('[A-Za-z][A-Za-z0-9_]{0,31}',args.user): raise SystemExit('Invalid login name.')
    password=getpass.getpass('New local application password: ')
    if len(password)<12: raise SystemExit('Use at least 12 characters.')
    if password!=getpass.getpass('Repeat password: '): raise SystemExit('Passwords did not match.')
    with Database(get_settings()).connect() as connection,connection.cursor() as c:
        c.execute('CREATE USER %s@%s IDENTIFIED BY %s',(args.user,args.host,password))
        c.execute("GRANT 'skillora_app'@'%%' TO %s@%s",(args.user,args.host))
        c.execute("SET DEFAULT ROLE 'skillora_app'@'%%' TO %s@%s",(args.user,args.host))
    print('Created local runtime login. Put its username/password in .env; do not commit the file.')
if __name__=='__main__': main()
