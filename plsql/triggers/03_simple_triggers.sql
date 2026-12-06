/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_simple_triggers.sql - Simple DML restriction & audit triggers
=====================================================================
*/

-- 1. Simple row-level trigger on BORROWERS
CREATE OR REPLACE TRIGGER trg_restrict_borrowers_dml
BEFORE INSERT OR UPDATE OR DELETE ON borrowers
FOR EACH ROW
DECLARE
    v_op     VARCHAR2(10);
    v_check  VARCHAR2(300);
    v_id_str VARCHAR2(50);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_id_str := TO_CHAR(NVL(:NEW.borrower_id, :OLD.borrower_id));
    v_check  := fn_check_dml_restriction;

    IF v_check <> 'ALLOWED' THEN
        proc_log_security_audit('BORROWERS', v_op, 'DENIED', v_id_str, v_check);
        RAISE_APPLICATION_ERROR(-20101, v_check);
    ELSE
        proc_log_security_audit(
            'BORROWERS', v_op, 'ALLOWED', v_id_str,
            'DML permitted on non-holiday weekend (' || TO_CHAR(pkg_security_ctx.get_effective_date, 'YYYY-MM-DD') || ')'
        );
    END IF;
END trg_restrict_borrowers_dml;
/
SHOW ERRORS TRIGGER trg_restrict_borrowers_dml;

-- 2. Simple row-level trigger on LOAN_RISK_REVIEWS
CREATE OR REPLACE TRIGGER trg_restrict_reviews_dml
BEFORE INSERT OR UPDATE OR DELETE ON loan_risk_reviews
FOR EACH ROW
DECLARE
    v_op     VARCHAR2(10);
    v_check  VARCHAR2(300);
    v_id_str VARCHAR2(50);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_id_str := TO_CHAR(NVL(:NEW.review_id, :OLD.review_id));
    v_check  := fn_check_dml_restriction;

    IF v_check <> 'ALLOWED' THEN
        proc_log_security_audit('LOAN_RISK_REVIEWS', v_op, 'DENIED', v_id_str, v_check);
        RAISE_APPLICATION_ERROR(-20101, v_check);
    ELSE
        proc_log_security_audit(
            'LOAN_RISK_REVIEWS', v_op, 'ALLOWED', v_id_str,
            'DML permitted on non-holiday weekend (' || TO_CHAR(pkg_security_ctx.get_effective_date, 'YYYY-MM-DD') || ')'
        );
    END IF;
END trg_restrict_reviews_dml;
/
SHOW ERRORS TRIGGER trg_restrict_reviews_dml;
