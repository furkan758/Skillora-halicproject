# Verification of the final repository layout

Date: 7 December 2026. Layout: `/app/data backend`, `/app/data ui`, `/sql`.

| Check | Observed result |
| --- | --- |
| Frontend clean dependency installation | `npm ci --prefer-offline --no-audit --no-fund` completed |
| TypeScript and production bundle | `npm run build` passed; 1,712 modules transformed |
| Frontend checks | 22 passed, 0 failed, 0 skipped; simulated API responses |
| Backend checks against real MySQL 8.4 | 55 passed, 0 failed, 0 skipped in 22.77 seconds |
| Standalone master, seed, component discovery and physical ERD | Included in the passing backend suite from the new `/sql` layout |
| SQL content compared with the reviewed desktop project | All SQL files byte-identical |
| Final PDF and Word | Same reviewed 36-page report and four reflections |

The backend suite used two-independent-session locking, real native MySQL constraints, disposable
random `skillora_test_*` schemas and temporary logins. It did not reset the presentation database.
The installed test environment reported one non-failing Starlette TestClient deprecation warning.
Raw outputs: `backend-checks-2026-12-07.txt` and `frontend-checks-2026-12-07.txt`.
Dependencies were installed cleanly for the frontend. The backend suite reused the verified local
Python environment, executing the source in this checkout; no environment or credentials are committed.

The report's screenshots are earlier actual browser captures, not new browser tests of this checkout.
The GitHub packaging changed file discovery and paths, rather than the business SQL. Hashes of the
repository's reviewed code are in `source-manifest.json`, using normalized LF text for portable comparison.

Section 3 is a case study of operational controls. No paired human timing result or financial ROI is
claimed. Legacy import and production load were not tested. Rehearse on the presentation computer.
