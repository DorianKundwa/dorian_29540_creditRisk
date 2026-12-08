/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 05_live_defense_demo.sql - Live defense demonstration script
=====================================================================
*/

SET SERVEROUTPUT ON;

-- DEMO STEP 2: Prove live connection to your own PDB & row counts
SHOW USER;
SHOW CON_NAME;
SELECT COUNT(*) AS total_loans FROM loans;

-- DEMO STEP 3: Run 1 Function + 1 Procedure live
-- 3a. Function call: Calculate 0-100 risk score for Loan 1
SELECT
    l.loan_id,
    l.grade_code,
    l.loan_amount,
    l.loan_percent_income,
    pkg_credit_risk.fn_get_borrower_risk_score(l.loan_id) AS live_risk_score
FROM loans l
WHERE ROWNUM <= 5;

-- 3b. Procedure call (temporarily simulate weekend Saturday so trigger ALLOWS insert, then verify & reset)
DECLARE
    v_new_loan_id loans.loan_id%TYPE;
    v_msg         VARCHAR2(300);
BEGIN
    pkg_security_ctx.set_test_date(DATE '2026-12-05'); -- Saturday (non-holiday)
    pkg_credit_risk.proc_register_loan(1, 'A', 'INT-EDU', 3000, NULL, v_new_loan_id, v_msg);
    DBMS_OUTPUT.PUT_LINE(v_msg);
    pkg_security_ctx.reset_test_date; -- Immediately return to real SYSDATE
    COMMIT;
END;
/

-- Show the newly inserted loan and its automatic risk review
SELECT * FROM loans ORDER BY loan_id DESC FETCH FIRST 1 ROWS ONLY;
SELECT * FROM loan_risk_reviews ORDER BY review_id DESC FETCH FIRST 1 ROWS ONLY;

-- DEMO STEP 4: Trigger a DENIED action on today's weekday & prove it is saved in SECURITY_AUDIT_LOG
INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
VALUES (1, 'A', 'INT-EDU', 2000, 7.35, 0.10, 0);
-- (Watch ORA-20101 clear error message fire!)

-- Prove the DENIED row survived rollback via PRAGMA AUTONOMOUS_TRANSACTION
SELECT
    audit_id,
    db_user,
    TO_CHAR(event_time, 'YYYY-MM-DD HH24:MI:SS') AS event_time,
    table_name,
    operation_type,
    result_status,
    reason_details
FROM security_audit_log
ORDER BY audit_id DESC
FETCH FIRST 5 ROWS ONLY;

-- BONUS SECURITY DEMO (Task 4): Prove SQL injection payload is blocked by regex + bind variables
DECLARE
    v_cnt NUMBER;
BEGIN
    proc_safe_search_loans('EDUCATION'' OR ''1''=''1', 'B', v_cnt);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('SQLi Blocked Live: ' || SQLERRM);
END;
/
