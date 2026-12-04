-- Scenario archive/restore/delete and skill restoration.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;

DELIMITER $$
DROP PROCEDURE IF EXISTS usp_RestoreSkill$$
CREATE PROCEDURE usp_RestoreSkill(IN p_SkillID INT)
BEGIN
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE v_default_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR 1568
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51020, MESSAGE_TEXT = 'Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx = TRUE;
    CALL skillora_lock_project(v_default_id);

    IF NOT EXISTS (SELECT 1 FROM SKILLS WHERE SkillID = p_SkillID) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51024, MESSAGE_TEXT = 'Skill not found.';
    END IF;
    UPDATE SKILLS SET IsActive = 1 WHERE SkillID = p_SkillID;
    COMMIT;
    SET v_owns_tx = FALSE;
    SELECT p_SkillID AS SkillID;
END$$

DROP PROCEDURE IF EXISTS usp_ScenarioLifecycle$$
CREATE PROCEDURE usp_ScenarioLifecycle(IN p_ScenarioID INT, IN p_ExpectedVersion INT, IN p_Operation LONGTEXT)
BEGIN
    DECLARE v_version INT;
    DECLARE v_status VARCHAR(12);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE v_default_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR 1568
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51020, MESSAGE_TEXT = 'Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx = TRUE;
    CALL skillora_lock_project(v_default_id);

    IF p_ExpectedVersion IS NULL OR p_ExpectedVersion < 1 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51045, MESSAGE_TEXT = 'A valid scenario version is required.';
    END IF;
    IF p_Operation IS NULL OR p_Operation NOT IN ('archive','restore','delete') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Invalid lifecycle operation.';
    END IF;
    SELECT Version, Status INTO v_version, v_status FROM SCENARIOS WHERE ScenarioID = p_ScenarioID FOR UPDATE;
    IF v_version IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51044, MESSAGE_TEXT = 'Scenario not found.';
    END IF;
    IF v_version <> p_ExpectedVersion THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51045, MESSAGE_TEXT = 'Stale scenario version.';
    END IF;
    IF p_Operation = 'archive' THEN
        IF v_status <> 'SAVED' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Only saved scenarios can be archived.';
        END IF;
        UPDATE SCENARIOS SET Status = 'ARCHIVED', Version = Version + 1, UpdatedAt = UTC_TIMESTAMP() WHERE ScenarioID = p_ScenarioID;
    ELSEIF p_Operation = 'restore' THEN
        IF v_status <> 'ARCHIVED' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51068, MESSAGE_TEXT = 'Only archived scenarios can be restored.';
        END IF;
        UPDATE SCENARIOS SET Status = 'SAVED', Version = Version + 1, UpdatedAt = UTC_TIMESTAMP() WHERE ScenarioID = p_ScenarioID;
    ELSE
        IF v_status NOT IN ('ARCHIVED','DRAFT') THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 51067, MESSAGE_TEXT = 'Archive this scenario before permanently deleting it.';
        END IF;
        UPDATE SCENARIOS SET Status = 'DRAFT' WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_ASSIGNMENTS WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIO_REQUIREMENTS WHERE ScenarioID = p_ScenarioID;
        DELETE FROM SCENARIOS WHERE ScenarioID = p_ScenarioID;
    END IF;
    COMMIT;
    SET v_owns_tx = FALSE;
END$$

DELIMITER ;
GRANT EXECUTE ON PROCEDURE usp_RestoreSkill TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_ScenarioLifecycle TO 'skillora_app'@'%';
