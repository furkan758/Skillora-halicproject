# AI-assisted review and decisions - MySQL implementation

Reviewer assistance: ChatGPT/Codex. This section evaluates source design. Separate executed evidence is recorded in TEST_STATUS.md; the source review alone is not a test pass.
Review input: the final SQL components and FastAPI/React integration in this package.
Audit brief: examine keys, dependencies, MySQL compatibility, concurrent writes, history, privacy and reproducible delivery;
separate implementation from runtime evidence, and do not invent successful tests or competitor omissions.

## Strengths
- Canonical skills, unique employee-skill pairs and composite assignment FKs make selection identities explicit.
- Complete saves are atomic; candidate ranking excludes unassessed or inactive records.
- Assessed levels are saved as decision facts; changing totals and averages are computed in views.
- FOR UPDATE coordinates protected writers; expected versions reject stale employee/scenario forms.
- Issued snapshots use a transactional counter, idempotent version-based issuance and retention after voiding.
- The single master DDL, SQL seed and documented setup can be checked from a clean MySQL schema.

## Weaknesses and limits
- A single project row lock serializes writes; this is simple for a classroom demo but throughput has not been benchmarked.
- Employee version triggers can create additional clock contention; every writer must respect a consistent lock order.
- Scores transform 1..5 assessments; they are not calibrated predictions. Current labels can change in live scenario views.
- Issued snapshots intentionally duplicate some historical facts in JSON; their retention needs a production privacy policy.
- Localhost-only operation has no HTTP login or per-person audit identity.
- Client labels do not implement reusable customer account/contact management, and availability does not reserve hours.
- The 55 backend checks and browser flow passed on isolated MySQL 8.4.13; the final presentation laptop still needs its own setup rehearsal.

## Response to suggestions (addresses the instructor's earlier criticism)
| Suggestion | Decision and reason | Implementation / evidence still required |
|---|---|---|
| Use MySQL instead of SQL Server | Accepted: instructor requirement | PyMySQL, converted SQL, MySQL setup; live test passed; see TEST_STATUS.md |
| Keep canonical skill IDs and junctions | Retained: saved selections reference them | PK/UQ/FKs and retirement procedures |
| Store average team score as a field | Rejected: duplicates a changing aggregate | Summary/analytics views compute it |
| Treat Website (2) as gapless legal numbering | Rejected: display collision handling is a different rule | Separate transactional document ledger added |
| Add final advanced queries and charts | Accepted | Five-query pack and Insights page; live queries and browser checks passed; see TEST_STATUS.md |
| Split SCENARIO_BRIEFS automatically | Withdrawn: no independent brief lifecycle | ProjectBrief remains in SCENARIOS; ERD/documents aligned |
| Add CUSTOMERS solely to increase table count | Rejected: no independent customer-maintenance requirement | ClientName remains a scenario fact |
| Add production login now | Deferred: agreed local classroom scope | Scope is explicit; no production security claim |
| Replace the global lock with finer locks | Deferred until measured need | No performance improvement is claimed |
| Add sensitive national/card IDs to demonstrate masking | Rejected: unnecessary collection | Mask collected name/client fields; fictional fixture only |

## Four individual reflections
All four role-specific paragraphs are included in the final PDF, Sections 15.2 and 15.3 (pages 32-33). See `/docs/Squad_10_FinalReport.pdf`. BO, DD and AID texts were supplied by members; the CED paragraph is an AI-assisted draft requested by Furkan. The report records the editorial clarifications.

## Deployment finding
Real restricted-role deployment exposed a metadata-visibility difference. Accepted correction: move schema probing into a read-only definer-scoped procedure rather than granting global SHOW_ROUTINE or administrator privileges. Both local deployment and the updated 55-check suite passed.
