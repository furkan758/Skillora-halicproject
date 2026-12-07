-- Workbench tab B, while A holds the row lock. CALL waits, then completes after A rolls back.
SET @started=NOW(6);
CALL usp_SaveFolder(CONCAT('Concurrency demo ',UUID()),'Created after the protected row lock was released.',NULL);
SELECT TIMESTAMPDIFF(MICROSECOND,@started,NOW(6))/1000000 AS WaitSeconds;
