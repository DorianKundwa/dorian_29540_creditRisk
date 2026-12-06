/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_test_procedures_and_pkg.sql - Test all procedures, package & bulk cursor
=====================================================================
*/

SET SERVEROUTPUT ON;
SHOW CON_NAME;

DECLARE
    v_borrower_id borrowers.borrower_id%TYPE;
    v_income      borrowers.person_income%TYPE;
    v_new_loan_id loans.loan_id%TYPE;
    v_msg         VARCHAR2(300);
    v_status      loans.loan_status%TYPE;
    v_outcome     loan_risk_reviews.review_status%TYPE;
    v_adj_income  borrowers.person_income%TYPE;
    v_recalc_cnt  NUMBER;
    v_flagged_cnt NUMBER;
BEGIN
    SELECT borrower_id, person_income INTO v_borrower_id, v_income FROM borrowers WHERE person_income >= 20000 AND ROWNUM = 1;

    DBMS_OUTPUT.PUT_LINE('=== TEST 1: pkg_credit_risk.proc_register_loan (Normal, Edge, Invalid) ===');
    -- Normal: 20% of income with NULL rate so it pulls the grade's benchmark rate automatically
    pkg_credit_risk.proc_register_loan(v_borrower_id, 'B', 'INT-EDU', ROUND(v_income * 0.20, 2), NULL, v_new_loan_id, v_msg);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  ' || v_msg);

    -- Edge: right on the 50% DTI limit for Grade A
    DECLARE
        v_edge_id loans.loan_id%TYPE;
    BEGIN
        pkg_credit_risk.proc_register_loan(v_borrower_id, 'A', 'INT-PER', ROUND(v_income * 0.50, 2), 7.35, v_edge_id, v_msg);
        DBMS_OUTPUT.PUT_LINE('[EDGE]    Exact 0.50 boundary -> ' || v_msg);
    END;

    -- Invalid: 60% of income on Grade D (over the 0.40 cap) should be blocked with -20002
    BEGIN
        pkg_credit_risk.proc_register_loan(v_borrower_id, 'D', 'INT-VEN', ROUND(v_income * 0.60, 2), 15.30, v_new_loan_id, v_msg);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] DTI > max_allowed_dti Rejected -> ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 2: proc_review_loan_status (IN OUT parameter) ===');
    v_status := 1;
    pkg_credit_risk.proc_review_loan_status(v_new_loan_id, 'CREDIT_MANAGER', v_status, v_outcome);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  Loan ' || v_new_loan_id || ' updated -> Status=' || v_status || ', Outcome=' || v_outcome);

    BEGIN
        v_status := 9; -- Invalid status code
        pkg_credit_risk.proc_review_loan_status(v_new_loan_id, 'CREDIT_MANAGER', v_status, v_outcome);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] Status=9 Rejected -> ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 3: proc_adjust_borrower_income (IN OUT parameter) ===');
    v_adj_income := v_income + 5000.456; -- Checks that IN OUT rounds to 2 decimals
    proc_adjust_borrower_income(v_borrower_id, v_adj_income, v_recalc_cnt);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  Adjusted Income=' || v_adj_income || ' | Loans recalculated=' || v_recalc_cnt);

    BEGIN
        v_adj_income := -1000;
        proc_adjust_borrower_income(v_borrower_id, v_adj_income, v_recalc_cnt);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] Negative income Rejected -> ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 4: proc_batch_flag_high_risk (Explicit Cursor + BULK COLLECT + FORALL) ===');
    proc_batch_flag_high_risk('D', 0.45, 25, v_flagged_cnt);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  Batch flagged Grade D high-DTI loans -> Count=' || v_flagged_cnt);

    -- Edge: DTI >= 1.00 matches 0 rows and should close cleanly
    proc_batch_flag_high_risk('A', 1.00, 10, v_flagged_cnt);
    DBMS_OUTPUT.PUT_LINE('[EDGE]    Zero-match cursor (Grade A, DTI>=1.00) -> Count=' || v_flagged_cnt);

    -- Roll back all test changes so our real dataset stays clean
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== All test changes cleanly rolled back ===');
END;
/
