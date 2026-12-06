/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_test_functions.sql - Test all 4 functions (Normal, Edge, Invalid)
=====================================================================
*/

SET SERVEROUTPUT ON;
SHOW CON_NAME;

DECLARE
    v_borrower_id borrowers.borrower_id%TYPE;
    v_income      borrowers.person_income%TYPE;
    v_loan_id     loans.loan_id%TYPE;
    v_dti         NUMBER;
    v_rate        NUMBER;
    v_valid       VARCHAR2(30);
    v_score       NUMBER;
BEGIN
    -- Grab one real borrower and one real loan for testing
    SELECT borrower_id, person_income INTO v_borrower_id, v_income FROM borrowers WHERE ROWNUM = 1;
    SELECT loan_id INTO v_loan_id FROM loans WHERE ROWNUM = 1;

    DBMS_OUTPUT.PUT_LINE('=== TEST 1: fn_calc_dti_ratio (Normal, Edge, Invalid) ===');
    v_dti := fn_calc_dti_ratio(10000, 50000);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  DTI(10000, 50000) Expected=0.2 | Actual=' || v_dti);

    v_dti := fn_calc_dti_ratio(25000, 50000);
    DBMS_OUTPUT.PUT_LINE('[EDGE]    DTI(25000, 50000) Expected=0.5 | Actual=' || v_dti);

    BEGIN
        v_dti := fn_calc_dti_ratio(10000, 0);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] DTI(10000, 0) Rejected -> ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 2: fn_lookup_grade_rate (Normal, Edge, Invalid) ===');
    v_rate := fn_lookup_grade_rate('B');
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  Grade B Expected=10.99 | Actual=' || v_rate);

    v_rate := fn_lookup_grade_rate(' g ');
    DBMS_OUTPUT.PUT_LINE('[EDGE]    Lowercase/padded " g " Expected=20.25 | Actual=' || v_rate);

    BEGIN
        v_rate := fn_lookup_grade_rate('Z');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] Grade Z Rejected -> ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 3: fn_validate_loan_dti (Normal, Boundary, Exceeds) ===');
    v_valid := fn_validate_loan_dti(v_borrower_id, 'A', ROUND(v_income * 0.20, 2));
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  20% of income on Grade A Expected=VALID | Actual=' || v_valid);

    v_valid := fn_validate_loan_dti(v_borrower_id, 'A', ROUND(v_income * 0.50, 2));
    DBMS_OUTPUT.PUT_LINE('[EDGE]    Exact 50% boundary on Grade A Expected=VALID | Actual=' || v_valid);

    v_valid := fn_validate_loan_dti(v_borrower_id, 'A', ROUND(v_income * 0.55, 2));
    DBMS_OUTPUT.PUT_LINE('[INVALID] 55% of income on Grade A Expected=EXCEEDS_LIMIT | Actual=' || v_valid);

    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== TEST 4: fn_get_borrower_risk_score (Normal & Invalid) ===');
    v_score := fn_get_borrower_risk_score(v_loan_id);
    DBMS_OUTPUT.PUT_LINE('[NORMAL]  Loan ' || v_loan_id || ' Score (0..100) Actual=' || v_score);

    BEGIN
        v_score := fn_get_borrower_risk_score(-99999);
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('[INVALID] Non-existent Loan -99999 Rejected -> ' || SQLERRM);
    END;
END;
/
