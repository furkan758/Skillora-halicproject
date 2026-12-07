-- Issued scenario documents use a transactional counter, NOT AUTO_INCREMENT.
-- Numbers are retained after voiding and after the source scenario is removed.
SET NAMES utf8mb4 COLLATE utf8mb4_0900_as_ci;
CREATE TABLE IF NOT EXISTS DOCUMENT_COUNTERS (
    CounterKey VARCHAR(32) PRIMARY KEY,
    LastNumber BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;
INSERT INTO DOCUMENT_COUNTERS(CounterKey,LastNumber)
SELECT 'SCENARIO',0 WHERE NOT EXISTS (SELECT 1 FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO');
CREATE TABLE IF NOT EXISTS SCENARIO_DOCUMENTS (
    DocumentNumber BIGINT UNSIGNED PRIMARY KEY,
    ScenarioID INT NULL,
    ScenarioVersion INT NOT NULL,
    ProjectTitle VARCHAR(220) NOT NULL,
    Snapshot JSON NOT NULL,
    IssuedAt DATETIME NOT NULL DEFAULT (UTC_TIMESTAMP()),
    Status VARCHAR(10) NOT NULL DEFAULT 'ISSUED',
    VoidReason VARCHAR(500) NULL,
    VoidedAt DATETIME NULL,
    UNIQUE KEY UQ_DOCUMENT_ScenarioVersion(ScenarioID,ScenarioVersion),
    CONSTRAINT FK_DOCUMENT_SCENARIO FOREIGN KEY(ScenarioID) REFERENCES SCENARIOS(ScenarioID) ON DELETE SET NULL,
    CONSTRAINT CK_DOCUMENT_Status CHECK ((Status='ISSUED' AND VoidReason IS NULL AND VoidedAt IS NULL)
        OR (Status='VOID' AND VoidReason IS NOT NULL AND CHAR_LENGTH(TRIM(VoidReason))>0 AND VoidedAt IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_as_ci;

DELIMITER $$
DROP TRIGGER IF EXISTS tr_DOCUMENT_NoDelete$$
CREATE TRIGGER tr_DOCUMENT_NoDelete BEFORE DELETE ON SCENARIO_DOCUMENTS FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070, MESSAGE_TEXT='Issued numbers must be retained. Void the document instead.';
END$$
DROP TRIGGER IF EXISTS tr_DOCUMENT_Immutable$$
CREATE TRIGGER tr_DOCUMENT_Immutable BEFORE UPDATE ON SCENARIO_DOCUMENTS FOR EACH ROW
BEGIN
    IF NOT (NEW.DocumentNumber <=> OLD.DocumentNumber) OR NOT (NEW.ScenarioID <=> OLD.ScenarioID)
       OR NOT (NEW.ScenarioVersion <=> OLD.ScenarioVersion) OR NOT (NEW.ProjectTitle <=> OLD.ProjectTitle)
       OR NOT (NEW.Snapshot <=> OLD.Snapshot) OR NOT (NEW.IssuedAt <=> OLD.IssuedAt)
       OR OLD.Status='VOID' OR NEW.Status<>'VOID' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070, MESSAGE_TEXT='Issued document facts are immutable; only voiding is allowed.';
    END IF;
END$$
DROP PROCEDURE IF EXISTS usp_IssueDocument$$
CREATE PROCEDURE usp_IssueDocument(IN p_ScenarioID INT, IN p_ExpectedVersion INT)
BEGIN
    DECLARE v_default INT;
    DECLARE v_version INT;
    DECLARE v_status VARCHAR(12);
    DECLARE v_number BIGINT UNSIGNED;
    DECLARE v_snapshot JSON;
    DECLARE v_people JSON;
    DECLARE v_title VARCHAR(220);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN
        IF v_owns_tx THEN ROLLBACK; END IF;
        RESIGNAL;
    END;
    BEGIN
        DECLARE EXIT HANDLER FOR 1568 SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51020,MESSAGE_TEXT='Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx=TRUE;
    CALL skillora_lock_project(v_default);
    SELECT Version,Status,ProjectTitle INTO v_version,v_status,v_title FROM SCENARIOS WHERE ScenarioID=p_ScenarioID FOR UPDATE;
    IF v_version IS NULL THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51044,MESSAGE_TEXT='Scenario not found.'; END IF;
    IF NOT (v_version <=> p_ExpectedVersion) THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51045,MESSAGE_TEXT='Scenario changed. Reload before issuing.'; END IF;
    IF v_status NOT IN ('SAVED','ARCHIVED') THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Save a complete scenario before issuing.'; END IF;
    SELECT MAX(DocumentNumber) INTO v_number FROM SCENARIO_DOCUMENTS WHERE ScenarioID=p_ScenarioID AND ScenarioVersion=v_version;
    IF v_number IS NULL THEN
        SELECT LastNumber+1 INTO v_number FROM DOCUMENT_COUNTERS WHERE CounterKey='SCENARIO' FOR UPDATE;
        SELECT COALESCE(JSON_ARRAYAGG(JSON_OBJECT('employeeId',EmployeeID,'firstName',FirstName,'lastName',LastName,
            'skillId',SkillID,'skillName',SkillName,'proficiency',ProficiencyAtSelection,'compatibility',Compatibility)),JSON_ARRAY())
        INTO v_people FROM vw_SCENARIO_TEAM WHERE ScenarioID=p_ScenarioID;
        SELECT JSON_OBJECT('scenarioId',ScenarioID,'version',Version,'projectTitle',ProjectTitle,
            'clientName',ClientName,'projectBrief',ProjectBrief,'requiredPeople',RequiredPeople,
            'averageCompatibility',AverageCompatibility,'team',v_people)
        INTO v_snapshot FROM vw_SCENARIO_SUMMARY WHERE ScenarioID=p_ScenarioID;
        INSERT INTO SCENARIO_DOCUMENTS(DocumentNumber,ScenarioID,ScenarioVersion,ProjectTitle,Snapshot)
        VALUES(v_number,p_ScenarioID,v_version,v_title,v_snapshot);
        UPDATE DOCUMENT_COUNTERS SET LastNumber=v_number WHERE CounterKey='SCENARIO';
    END IF;
    COMMIT;
    SET v_owns_tx=FALSE;
    SELECT v_number AS DocumentNumber;
END$$
DROP PROCEDURE IF EXISTS usp_VoidDocument$$
CREATE PROCEDURE usp_VoidDocument(IN p_Number BIGINT UNSIGNED, IN p_Reason LONGTEXT)
BEGIN
    DECLARE v_default INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_owns_tx BOOLEAN DEFAULT FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN IF v_owns_tx THEN ROLLBACK; END IF; RESIGNAL; END;
    BEGIN
        DECLARE EXIT HANDLER FOR 1568 SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51020,MESSAGE_TEXT='Call without an outer transaction.';
        SET TRANSACTION READ WRITE;
    END;
    START TRANSACTION;
    SET v_owns_tx=TRUE;
    CALL skillora_lock_project(v_default);
    SELECT Status INTO v_status FROM SCENARIO_DOCUMENTS WHERE DocumentNumber=p_Number FOR UPDATE;
    IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Document not found.'; END IF;
    IF v_status='VOID' THEN SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51071,MESSAGE_TEXT='Document is already void.'; END IF;
    IF p_Reason IS NULL OR CHAR_LENGTH(TRIM(p_Reason)) NOT BETWEEN 1 AND 500 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=51070,MESSAGE_TEXT='Enter a void reason between 1 and 500 characters.';
    END IF;
    UPDATE SCENARIO_DOCUMENTS SET Status='VOID',VoidReason=TRIM(p_Reason),VoidedAt=UTC_TIMESTAMP() WHERE DocumentNumber=p_Number;
    COMMIT;
    SET v_owns_tx=FALSE;
END$$
DELIMITER ;
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_DOCUMENT_REGISTER AS
SELECT DocumentNumber,CONCAT('SKL-',LPAD(CAST(DocumentNumber AS CHAR),GREATEST(6,CHAR_LENGTH(CAST(DocumentNumber AS CHAR))),'0')) AS DisplayNumber,
       ScenarioID,ScenarioVersion,ProjectTitle,IssuedAt,Status,VoidReason,VoidedAt
FROM SCENARIO_DOCUMENTS;
GRANT SELECT ON vw_DOCUMENT_REGISTER TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_IssueDocument TO 'skillora_app'@'%';
GRANT EXECUTE ON PROCEDURE usp_VoidDocument TO 'skillora_app'@'%';
