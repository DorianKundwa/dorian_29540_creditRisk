/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 06_phase6_all_tests.sql - Test Weekday, Weekend, Holiday, Audit & SQL Injection
=====================================================================
*/

SET SERVEROUTPUT ON;
SHOW USER;
SHOW CON_NAME;

DECLARE
    v_borrower_id borrowers.borrower_id%TYPE;
    v_loan_id     loans.loan_id%TYPE;
    v_new_loan_id loans.loan_id%TYPE;
    v_cnt         NUMBER;
BEGIN
    SELECT borrower_id INTO v_borrower_id FROM borrowers WHERE ROWNUM = 1;
    SELECT loan_id INTO v_loan_id FROM loans WHERE ROWNUM = 1;

    -- Test 1: Weekday DML (INSERT, UPDATE, DELETE should all be denied)
    pkg_security_ctx.reset_test_date;
    DBMS_OUTPUT.PUT_LINE('=== TEST 1: WEEKDAY DML (Expected: ALL DENIED) ===');

    BEGIN
        INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
        VALUES (v_borrower_id, 'A', 'INT-EDU', 2500, 7.35, 0.15, 0);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[WEEKDAY INSERT] ' || SQLERRM);
    END;

    BEGIN
        UPDATE loans SET loan_status = loan_status WHERE loan_id = v_loan_id;
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[WEEKDAY UPDATE] ' || SQLERRM);
    END;

    BEGIN
        DELETE FROM loans WHERE loan_id = v_loan_id;
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[WEEKDAY DELETE] ' || SQLERRM);
    END;

    -- Test 2: Weekend INSERT (simulated Saturday 2026-12-05 should be allowed)
    pkg_security_ctx.set_test_date(DATE '2026-12-05');
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 2: WEEKEND INSERT (2026-12-05 Saturday -> Expected: ALLOWED) ===');

    INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
    VALUES (v_borrower_id, 'A', 'INT-EDU', 2500, 7.35, 0.15, 0)
    RETURNING loan_id INTO v_new_loan_id;

    DBMS_OUTPUT.PUT_LINE('[WEEKEND INSERT] SUCCESS! Inserted loan_id=' || v_new_loan_id);

    -- Roll back the test loan so real data counts stay unchanged (audit log stays via AUTONOMOUS_TRANSACTION)
    ROLLBACK;

    -- Test 3: Public holiday on a weekend (simulated Boxing Day 2026-12-26 should be denied)
    pkg_security_ctx.set_test_date(DATE '2026-12-26');
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 3: HOLIDAY INSERT (2026-12-26 Boxing Day -> Expected: DENIED) ===');

    BEGIN
        INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
        VALUES (v_borrower_id, 'A', 'INT-EDU', 2500, 7.35, 0.15, 0);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[HOLIDAY INSERT] ' || SQLERRM);
    END;

    -- Reset test date back to real SYSDATE
    pkg_security_ctx.reset_test_date;

    -- Test 4: SQL injection protection (normal search vs malicious payload)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 4: SQL INJECTION TEST ===');

    proc_safe_search_loans('EDUCATION', 'B', v_cnt);
    DBMS_OUTPUT.PUT_LINE('[NORMAL SEARCH] EDUCATION + Grade B matched rows = ' || v_cnt);

    BEGIN
        proc_safe_search_loans('EDUCATION'' OR ''1''=''1', 'B', v_cnt);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[SQLi PAYLOAD]  Blocked -> ' || SQLERRM);
    END;
END;
/
