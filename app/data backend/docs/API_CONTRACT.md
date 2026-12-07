# API integration

FastAPI `/docs` is the authoritative route/schema reference. Every persisted read and write uses MySQL.
Directories and document register use `{items,total,page,pageSize,totalPages}` with pageSize 15.
Candidates use the same envelope with pageSize 5, highest assessed proficiency first and deterministic ties.
Updates require the original `expectedVersion`; the server never retries a stale write with a newer version.
Employee versions remain opaque `0x` plus 16 hexadecimal characters; MySQL generates them from a transactional clock.
Scenario versions remain integer counters. Display-title suffixes remain separate from issued-document numbers.
HTTP 409 `assigned_skill` includes affected employees and requires explicit confirmation before retirement.
HTTP 409 `duplicate_record` and `related_record` correspond to MySQL unique/FK conflicts.
Insights are refreshed by re-querying MySQL views. Issued documents preserve facts at issue time.
