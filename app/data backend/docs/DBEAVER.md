# MySQL connection in DBeaver or Workbench

Use driver **MySQL**, host `MYSQL_HOST`, port `MYSQL_PORT` (default 3306), schema `MYSQL_DATABASE`,
and username/password from your local `.env`. SQL Server, jTDS and LocalDB named pipes are no longer used.
Enter the password locally; never paste it into a report or commit connection credentials.
After connecting, refresh the schema's Tables, Views, Procedures and Triggers nodes.
The final model has eight business tables plus three support tables for employee versions and document issuance.
Run `SELECT VERSION(), DATABASE();` to verify that the presentation connection is MySQL and the intended schema.
