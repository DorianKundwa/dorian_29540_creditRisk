/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_fn_lookup_grade_rate.sql - Lookup benchmark interest rate from LOAN_GRADES
=====================================================================
*/

CREATE OR REPLACE FUNCTION fn_lookup_grade_rate (
    p_grade_code IN loan_grades.grade_code%TYPE
) RETURN loan_grades.standard_int_rate%TYPE
IS
    v_rate loan_grades.standard_int_rate%TYPE;
    e_grade_missing EXCEPTION;
BEGIN
    IF p_grade_code IS NULL THEN
        RAISE e_grade_missing;
    END IF;

    -- Look up the standard interest rate from LOAN_GRADES instead of hardcoding it
    SELECT standard_int_rate
    INTO v_rate
    FROM loan_grades
    WHERE grade_code = UPPER(TRIM(p_grade_code));

    RETURN v_rate;
EXCEPTION
    WHEN e_grade_missing THEN
        RAISE_APPLICATION_ERROR(-20003, 'Credit grade code cannot be NULL.');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Credit grade "' || p_grade_code || '" does not exist in LOAN_GRADES.');
    WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(-20003, 'Data integrity error: multiple benchmark rates found for grade ' || p_grade_code);
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_lookup_grade_rate: ' || SQLERRM);
END fn_lookup_grade_rate;
/
SHOW ERRORS FUNCTION fn_lookup_grade_rate;
