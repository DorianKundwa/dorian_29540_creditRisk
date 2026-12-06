/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_test_transaction_rollback.sql - Prove mid-transaction failure leaves data unchanged
=====================================================================
*/

SET SERVEROUTPUT ON;
SHOW CON_NAME;

DECLARE
    v_borrower_id   borrowers.borrower_id%TYPE;
    v_income        borrowers.person_income%TYPE;
    v_loans_before  NUMBER;
    v_rev_before    NUMBER;
    v_aud_before    NUMBER;
    v_loans_after   NUMBER;
    v_rev_after     NUMBER;
    v_aud_after     NUMBER;
    v_loan_id_1     loans.loan_id%TYPE;
    v_loan_id_2     loans.loan_id%TYPE;
    v_msg           VARCHAR2(300);
BEGIN
    SELECT borrower_id, person_income INTO v_borrower_id, v_income FROM borrowers WHERE person_income >= 20000 AND ROWNUM = 1;

    -- Save row counts before starting the two-step transaction
    SELECT COUNT(*) INTO v_loans_before FROM loans;
    SELECT COUNT(*) INTO v_rev_before   FROM loan_risk_reviews;
    SELECT COUNT(*) INTO v_aud_before   FROM credit_audit_log;

    DBMS_OUTPUT.PUT_LINE('BEFORE -> LOANS=' || v_loans_before || ' | REVIEWS=' || v_rev_before || ' | AUDIT=' || v_aud_before);

    BEGIN
        SAVEPOINT sp_atomic_bundle;

        -- Step 1: register a valid loan (still uncommitted)
        pkg_credit_risk.proc_register_loan(v_borrower_id, 'A', 'INT-EDU', ROUND(v_income * 0.15, 2), 7.35, v_loan_id_1, v_msg);
        DBMS_OUTPUT.PUT_LINE('Step 1 succeeded (uncommitted): ' || v_msg);

        -- Step 2: attempt a second loan that breaks Grade D's DTI cap and fails with ORA-20002
        pkg_credit_risk.proc_register_loan(v_borrower_id, 'D', 'INT-VEN', ROUND(v_income * 0.75, 2), 15.30, v_loan_id_2, v_msg);

        COMMIT; -- Never reached because Step 2 fails
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('Step 2 FAILED as expected -> ' || SQLERRM);
            ROLLBACK TO sp_atomic_bundle;
            DBMS_OUTPUT.PUT_LINE('Action taken: ROLLBACK TO sp_atomic_bundle executed.');
    END;

    -- Check row counts after rolling back to the savepoint
    SELECT COUNT(*) INTO v_loans_after FROM loans;
    SELECT COUNT(*) INTO v_rev_after   FROM loan_risk_reviews;
    SELECT COUNT(*) INTO v_aud_after   FROM credit_audit_log;

    DBMS_OUTPUT.PUT_LINE('AFTER  -> LOANS=' || v_loans_after || ' | REVIEWS=' || v_rev_after || ' | AUDIT=' || v_aud_after);

    IF v_loans_before = v_loans_after AND v_rev_before = v_rev_after AND v_aud_before = v_aud_after THEN
        DBMS_OUTPUT.PUT_LINE('PROOF PASSED: All 3 tables are 100% unchanged after partial transaction failure.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('PROOF FAILED: Row counts changed!');
    END IF;
END;
/
