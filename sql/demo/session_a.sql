-- Workbench tab A: use your Skillora schema. Run this block, then immediately run tab B.
START TRANSACTION;
SELECT FolderID FROM FOLDERS WHERE IsDefault=1 FOR UPDATE;
SELECT SLEEP(5) AS HoldingLockForFiveSeconds;
ROLLBACK;
