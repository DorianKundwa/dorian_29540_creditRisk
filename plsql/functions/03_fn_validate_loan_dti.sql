/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_fn_validate_loan_dti.sql - Validate proposed loan against grade max_allowed_dti
=====================================================================
*/

CREATE OR REPLACE FUNCTION fn_validate_loan_dti (
    p_borrower_id IN borrowers.borrower_id%TYPE,
    p_grade_code  IN loan_grades.grade_code%TYPE,
    p_loan_amount IN loans.loan_amount%TYPE
) RETURN VARCHAR2
IS
    v_income       borrowers.person_income%TYPE;
    v_max_dti      loan_grades.max_allowed_dti%TYPE;
    v_proposed_dti loans.loan_percent_income%TYPE;
    e_invalid_req  EXCEPTION;
BEGIN
    IF p_borrower_id IS NULL OR p_grade_code IS NULL OR p_loan_amount IS NULL OR p_loan_amount <= 0 THEN
        RAISE e_invalid_req;
    END IF;

    -- Fetch the borrower's annual income and the grade's allowed DTI cap
    SELECT person_income
    INTO v_income
    FROM borrowers
    WHERE borrower_id = p_borrower_id;

    SELECT max_allowed_dti
    INTO v_max_dti
    FROM loan_grades
    WHERE grade_code = UPPER(TRIM(p_grade_code));

    -- Reuse fn_calc_dti_ratio to check if the requested loan exceeds the grade policy
    v_proposed_dti := fn_calc_dti_ratio(p_loan_amount, v_income);

    IF v_proposed_dti > 1.00 OR v_proposed_dti > v_max_dti THEN
        RETURN 'EXCEEDS_LIMIT';
    ELSE
        RETURN 'VALID';
    END IF;
EXCEPTION
    WHEN e_invalid_req THEN
        RAISE_APPLICATION_ERROR(-20001, 'Borrower ID, credit grade, and a positive loan amount are required.');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Borrower ID (' || p_borrower_id || ') or Credit Grade (' || p_grade_code || ') not found.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_validate_loan_dti: ' || SQLERRM);
END fn_validate_loan_dti;
/
SHOW ERRORS FUNCTION fn_validate_loan_dti;
