/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_pkg_credit_risk_spec.sql - Public Package Specification
=====================================================================
*/

CREATE OR REPLACE PACKAGE pkg_credit_risk
AUTHID DEFINER
AS
    -- Shared policy constants
    c_auto_approve_score CONSTANT NUMBER := 40;
    c_default_batch_size CONSTANT PLS_INTEGER := 200;

    -- Named exceptions exposed to callers
    e_invalid_input  EXCEPTION;
    e_dti_exceeded   EXCEPTION;
    e_not_found      EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_input, -20001);
    PRAGMA EXCEPTION_INIT(e_dti_exceeded,  -20002);
    PRAGMA EXCEPTION_INIT(e_not_found,     -20003);

    -- Public functions
    FUNCTION fn_calc_dti_ratio (
        p_loan_amount   IN loans.loan_amount%TYPE,
        p_annual_income IN borrowers.person_income%TYPE
    ) RETURN loans.loan_percent_income%TYPE DETERMINISTIC;

    FUNCTION fn_lookup_grade_rate (
        p_grade_code IN loan_grades.grade_code%TYPE
    ) RETURN loan_grades.standard_int_rate%TYPE;

    FUNCTION fn_validate_loan_dti (
        p_borrower_id IN borrowers.borrower_id%TYPE,
        p_grade_code  IN loan_grades.grade_code%TYPE,
        p_loan_amount IN loans.loan_amount%TYPE
    ) RETURN VARCHAR2;

    FUNCTION fn_get_borrower_risk_score (
        p_loan_id IN loans.loan_id%TYPE
    ) RETURN loan_risk_reviews.calculated_risk_score%TYPE;

    -- Public procedures
    PROCEDURE proc_register_loan (
        p_borrower_id   IN  loans.borrower_id%TYPE,
        p_grade_code    IN  loans.grade_code%TYPE,
        p_intent_code   IN  loans.intent_code%TYPE,
        p_loan_amount   IN  loans.loan_amount%TYPE,
        p_interest_rate IN  loans.interest_rate%TYPE DEFAULT NULL,
        p_new_loan_id   OUT loans.loan_id%TYPE,
        p_status_msg    OUT VARCHAR2
    );

    PROCEDURE proc_review_loan_status (
        p_loan_id        IN     loans.loan_id%TYPE,
        p_reviewer_role  IN     loan_risk_reviews.reviewer_role%TYPE,
        p_loan_status    IN OUT loans.loan_status%TYPE,
        p_review_outcome OUT    loan_risk_reviews.review_status%TYPE
    );

    PROCEDURE proc_batch_flag_high_risk (
        p_grade_code    IN  loans.grade_code%TYPE DEFAULT NULL,
        p_min_dti       IN  loans.loan_percent_income%TYPE DEFAULT 0.45,
        p_max_rows      IN  NUMBER DEFAULT 500,
        p_flagged_count OUT NUMBER
    );
END pkg_credit_risk;
/
SHOW ERRORS PACKAGE pkg_credit_risk;
