/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_fn_calc_dti_ratio.sql - Calculation function (DETERMINISTIC)
=====================================================================
*/

CREATE OR REPLACE FUNCTION fn_calc_dti_ratio (
    p_loan_amount   IN loans.loan_amount%TYPE,
    p_annual_income IN borrowers.person_income%TYPE
) RETURN loans.loan_percent_income%TYPE
DETERMINISTIC
IS
    e_invalid_amount EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_amount, -20001);
    v_ratio NUMBER;
BEGIN
    IF p_loan_amount IS NULL OR p_annual_income IS NULL OR p_loan_amount <= 0 THEN
        RAISE e_invalid_amount;
    END IF;

    IF p_annual_income < 0 THEN
        RAISE e_invalid_amount;
    END IF;

    -- Divide loan amount by annual income (raises ZERO_DIVIDE automatically if income is 0)
    v_ratio := ROUND(p_loan_amount / p_annual_income, 2);

    RETURN v_ratio;
EXCEPTION
    WHEN ZERO_DIVIDE THEN
        RAISE_APPLICATION_ERROR(-20001, 'Annual income cannot be zero when calculating DTI ratio.');
    WHEN e_invalid_amount THEN
        RAISE_APPLICATION_ERROR(-20001, 'Loan amount and annual income must be positive, non-null numbers.');
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20001, 'Numeric overflow or invalid value during DTI calculation.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_calc_dti_ratio: ' || SQLERRM);
END fn_calc_dti_ratio;
/
SHOW ERRORS FUNCTION fn_calc_dti_ratio;
