# Skillora React frontend

Run `npm install`, then `npm run dev` from this folder. Start the MySQL-backed API separately.
`VITE_API_URL=/api` and `VITE_BACKEND_TARGET=http://127.0.0.1:8000` are the default settings.
If changing ports, copy `.env.example` to `.env` and update the proxy target.

- Skills: paginated employee directory and folder-managed catalogue.
- Scenarios: quota allocation, distinct people, ranked candidate pages and saved scenario editing.
- Insights: live charts, masked shortlist and retained document register; refreshes every 30 seconds while visible.

React + TypeScript, Redux Toolkit + Axios, SCSS. Browser storage contains editable drafts only, never a mock database.
`npm run build` checks types and builds; `npm test` runs request/state tests with simulated responses.
Those frontend tests do not establish real MySQL connectivity. See `../data backend/docs/TESTING.md` for live tests.
