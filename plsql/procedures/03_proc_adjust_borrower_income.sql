/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_proc_adjust_borrower_income.sql - Update income & recalculate loan DTI ratios
=====================================================================
*/

CREATE OR REPLACE PROCEDURE proc_adjust_borrower_income (
    p_borrower_id        IN     borrowers.borrower_id%TYPE,
    p_annual_income      IN OUT borrowers.person_income%TYPE,
    p_loans_recalculated OUT    NUMBER
)
IS
    v_old_income    borrowers.person_income%TYPE;
    e_invalid_inc   EXCEPTION;
BEGIN
    SAVEPOINT sp_adjust_income;

    IF p_borrower_id IS NULL OR p_annual_income IS NULL OR p_annual_income <= 0 THEN
        RAISE e_invalid_inc;
    END IF;

    -- Round the incoming salary to 2 decimal places (updates the IN OUT parameter)
    p_annual_income := ROUND(p_annual_income, 2);

    SELECT person_income
    INTO v_old_income
    FROM borrowers
    WHERE borrower_id = p_borrower_id
    FOR UPDATE;

    -- Update the borrower's annual income
    UPDATE borrowers
    SET person_income = p_annual_income
    WHERE borrower_id = p_borrower_id;

    -- Recalculate loan_percent_income across all loans owned by this borrower
    UPDATE loans
    SET loan_percent_income = LEAST(1.00, GREATEST(0.01, fn_calc_dti_ratio(loan_amount, p_annual_income)))
    WHERE borrower_id = p_borrower_id;

    p_loans_recalculated := SQL%ROWCOUNT;

    -- Log the income change in CREDIT_AUDIT_LOG
    INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
    VALUES (
        NULL,
        'BORROWERS',
        'UPDATE',
        'Borrower ' || p_borrower_id || ' income updated from ' || v_old_income || ' to ' || p_annual_income ||
        ' (' || p_loans_recalculated || ' loans recalculated)'
    );

EXCEPTION
    WHEN e_invalid_inc THEN
        ROLLBACK TO sp_adjust_income;
        p_loans_recalculated := 0;
        RAISE_APPLICATION_ERROR(-20001, 'Borrower ID must be valid and annual income must be greater than zero.');
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_adjust_income;
        p_loans_recalculated := 0;
        RAISE_APPLICATION_ERROR(-20003, 'Borrower ID ' || p_borrower_id || ' not found.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_adjust_income;
        p_loans_recalculated := 0;
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in proc_adjust_borrower_income: ' || SQLERRM);
END proc_adjust_borrower_income;
/
SHOW ERRORS PROCEDURE proc_adjust_borrower_income;
