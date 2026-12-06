/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_holidays_and_audit_tables.sql - HOLIDAYS, SECURITY_AUDIT_LOG & Autonomous Logger
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- 1. HOLIDAYS table to store public holidays for the upcoming month and year rollover
CREATE SEQUENCE seq_holidays START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE holidays (
    holiday_id   NUMBER(10)    DEFAULT seq_holidays.NEXTVAL,
    holiday_date DATE          CONSTRAINT nn_holidays_date NOT NULL,
    holiday_name VARCHAR2(100) CONSTRAINT nn_holidays_name NOT NULL,
    is_public    CHAR(1)       DEFAULT 'Y' CONSTRAINT nn_holidays_public NOT NULL,
    CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE creditrisk_idx,
    CONSTRAINT uq_holidays_date UNIQUE (holiday_date) USING INDEX TABLESPACE creditrisk_idx,
    CONSTRAINT ck_holidays_public CHECK (is_public IN ('Y', 'N'))
) TABLESPACE creditrisk_data;

-- Load public holidays for Dec 2026 - Jan 2027 (including Dec 26 Saturday to test weekend holidays)
INSERT INTO holidays (holiday_date, holiday_name, is_public) VALUES (DATE '2026-12-25', 'Christmas Day', 'Y');
INSERT INTO holidays (holiday_date, holiday_name, is_public) VALUES (DATE '2026-12-26', 'Boxing Day (Saturday Public Holiday)', 'Y');
INSERT INTO holidays (holiday_date, holiday_name, is_public) VALUES (DATE '2027-01-01', 'New Year''s Day', 'Y');
INSERT INTO holidays (holiday_date, holiday_name, is_public) VALUES (DATE '2027-01-02', 'Day After New Year (Observed)', 'Y');
INSERT INTO holidays (holiday_date, holiday_name, is_public) VALUES (DATE '2027-02-01', 'National Heroes Day (Outside 1-Month Window)', 'Y');

COMMIT;

-- 2. SECURITY_AUDIT_LOG table to record every ALLOWED and DENIED attempt
CREATE SEQUENCE seq_sec_audit START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE security_audit_log (
    audit_id       NUMBER(10)    DEFAULT seq_sec_audit.NEXTVAL,
    db_user        VARCHAR2(30)  DEFAULT USER CONSTRAINT nn_sec_audit_user NOT NULL,
    os_user        VARCHAR2(50),
    client_ip      VARCHAR2(45),
    session_id     VARCHAR2(30),
    event_time     TIMESTAMP     DEFAULT SYSTIMESTAMP CONSTRAINT nn_sec_audit_time NOT NULL,
    table_name     VARCHAR2(30)  CONSTRAINT nn_sec_audit_table NOT NULL,
    operation_type VARCHAR2(10)  CONSTRAINT nn_sec_audit_op NOT NULL,
    result_status  VARCHAR2(10)  CONSTRAINT nn_sec_audit_res NOT NULL,
    affected_id    VARCHAR2(50),
    reason_details VARCHAR2(300) CONSTRAINT nn_sec_audit_det NOT NULL,
    CONSTRAINT pk_security_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE creditrisk_idx,
    CONSTRAINT ck_sec_audit_op  CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE')),
    CONSTRAINT ck_sec_audit_res CHECK (result_status IN ('ALLOWED', 'DENIED'))
) TABLESPACE creditrisk_data;

CREATE INDEX idx_sec_audit_time   ON security_audit_log (event_time)    TABLESPACE creditrisk_idx;
CREATE INDEX idx_sec_audit_result ON security_audit_log (result_status) TABLESPACE creditrisk_idx;

-- 3. Autonomous audit logger so DENIED attempts stay saved even when the trigger rolls back
CREATE OR REPLACE PROCEDURE proc_log_security_audit (
    p_table_name     IN security_audit_log.table_name%TYPE,
    p_operation_type IN security_audit_log.operation_type%TYPE,
    p_result_status  IN security_audit_log.result_status%TYPE,
    p_affected_id    IN security_audit_log.affected_id%TYPE DEFAULT NULL,
    p_reason_details IN security_audit_log.reason_details%TYPE
)
IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO security_audit_log (
        db_user,
        os_user,
        client_ip,
        session_id,
        event_time,
        table_name,
        operation_type,
        result_status,
        affected_id,
        reason_details
    ) VALUES (
        SYS_CONTEXT('USERENV', 'SESSION_USER'),
        SYS_CONTEXT('USERENV', 'OS_USER'),
        SYS_CONTEXT('USERENV', 'IP_ADDRESS'),
        SYS_CONTEXT('USERENV', 'SESSIONID'),
        SYSTIMESTAMP,
        UPPER(p_table_name),
        UPPER(p_operation_type),
        UPPER(p_result_status),
        p_affected_id,
        p_reason_details
    );
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END proc_log_security_audit;
/
SHOW ERRORS PROCEDURE proc_log_security_audit;

SELECT * FROM holidays ORDER BY holiday_date;
