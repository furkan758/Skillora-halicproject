# Current local installation

MySQL 8.4 is installed as the **SkilloraMySQL84** Windows service, configured to start automatically.
The service runs as NetworkService and listens only on 127.0.0.1:3306.
The project database is `skillora`; the backend uses the restricted `skillora_local` account.
Connection settings are already saved in this computer's `data backend/.env`.
That environment file is local and is deliberately excluded from Git and the project ZIP.

## Start the project

Open one terminal in `data backend` and run `start.cmd`, or:

```powershell
.\.venv\Scripts\python.exe -m scripts.run
```

Open another terminal in `data ui` and run:

```powershell
npm run dev
```

Open http://127.0.0.1:5173 . MySQL does not need to be launched manually each time.
Dependency installation and seed installation are not daily startup steps.
The backend database check at http://127.0.0.1:8000/health/ready must return HTTP 200.

## Verified on 7 December 2026

The service was restarted successfully, and the backend remained connected afterwards.
Catalogue, employee list, overview, analytics and document endpoints returned HTTP 200.
The browser displayed 60 employees and 98 skills with no recorded console errors.
The application-role schema check was corrected to use a read-only definer-scoped probe;
the runtime login was not given global routine-metadata or administrator privileges.
All 55 backend checks passed after this correction, including readiness through the restricted role.

This records a local deployment. Other computers still need their own MySQL installation and local credentials.
