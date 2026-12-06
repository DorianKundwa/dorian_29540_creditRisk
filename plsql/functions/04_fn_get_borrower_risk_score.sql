/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_fn_get_borrower_risk_score.sql - Compute 0-100 risk score for a loan
=====================================================================
*/

CREATE OR REPLACE FUNCTION fn_get_borrower_risk_score (
    p_loan_id IN loans.loan_id%TYPE
) RETURN loan_risk_reviews.calculated_risk_score%TYPE
IS
    v_dti            loans.loan_percent_income%TYPE;
    v_grade          loans.grade_code%TYPE;
    v_default_flag   borrowers.default_on_file%TYPE;
    v_priority_flag  loan_intents.priority_review_flag%TYPE;
    v_grade_points   NUMBER := 0;
    v_score          NUMBER := 0;
    e_null_loan_id   EXCEPTION;
BEGIN
    IF p_loan_id IS NULL THEN
        RAISE e_null_loan_id;
    END IF;

    -- Pull DTI, credit grade, prior default flag, and sector priority flag together
    SELECT l.loan_percent_income,
           l.grade_code,
           b.default_on_file,
           i.priority_review_flag
    INTO v_dti, v_grade, v_default_flag, v_priority_flag
    FROM loans l
    JOIN borrowers b    ON l.borrower_id = b.borrower_id
    JOIN loan_intents i ON l.intent_code = i.intent_code
    WHERE l.loan_id = p_loan_id;

    -- Assign risk points based on the loan grade
    CASE v_grade
        WHEN 'A' THEN v_grade_points := 5;
        WHEN 'B' THEN v_grade_points := 10;
        WHEN 'C' THEN v_grade_points := 15;
        WHEN 'D' THEN v_grade_points := 22;
        WHEN 'E' THEN v_grade_points := 28;
        ELSE          v_grade_points := 35;
    END CASE;

    v_score := ROUND(v_dti * 55)
             + v_grade_points
             + CASE WHEN v_default_flag = 'Y' THEN 20 ELSE 0 END
             + CASE WHEN v_priority_flag = 'Y' THEN 5 ELSE 0 END;

    -- Keep the final score between 0 and 100 to match our check constraint
    RETURN LEAST(100, GREATEST(0, v_score));
EXCEPTION
    WHEN e_null_loan_id THEN
        RAISE_APPLICATION_ERROR(-20001, 'Loan ID cannot be NULL when calculating risk score.');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Loan ID ' || p_loan_id || ' does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_get_borrower_risk_score: ' || SQLERRM);
END fn_get_borrower_risk_score;
/
SHOW ERRORS FUNCTION fn_get_borrower_risk_score;
