/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_proc_register_loan.sql - Validate & register loan, review, and audit entry
=====================================================================
*/

CREATE OR REPLACE PROCEDURE proc_register_loan (
    p_borrower_id   IN  loans.borrower_id%TYPE,
    p_grade_code    IN  loans.grade_code%TYPE,
    p_intent_code   IN  loans.intent_code%TYPE,
    p_loan_amount   IN  loans.loan_amount%TYPE,
    p_interest_rate IN  loans.interest_rate%TYPE DEFAULT NULL,
    p_new_loan_id   OUT loans.loan_id%TYPE,
    p_status_msg    OUT VARCHAR2
)
IS
    v_income         borrowers.person_income%TYPE;
    v_rate           loans.interest_rate%TYPE;
    v_dti            loans.loan_percent_income%TYPE;
    v_dti_check      VARCHAR2(20);
    v_risk_score     loan_risk_reviews.calculated_risk_score%TYPE;
    v_review_status  loan_risk_reviews.review_status%TYPE;
    v_intent_exists  NUMBER;
    c_auto_max_score CONSTANT NUMBER := 40;

    e_dti_exceeded   EXCEPTION;
    e_intent_missing EXCEPTION;
    e_invalid_rate   EXCEPTION;
BEGIN
    SAVEPOINT sp_register_loan;

    -- 1. Check that the borrower exists and grab their income
    SELECT person_income
    INTO v_income
    FROM borrowers
    WHERE borrower_id = p_borrower_id;

    -- 2. Make sure the loan intent code is valid
    SELECT COUNT(*)
    INTO v_intent_exists
    FROM loan_intents
    WHERE intent_code = UPPER(TRIM(p_intent_code));

    IF v_intent_exists = 0 THEN
        RAISE e_intent_missing;
    END IF;

    -- 3. Look up the grade's standard rate if none was passed in
    IF p_interest_rate IS NULL THEN
        v_rate := fn_lookup_grade_rate(p_grade_code);
    ELSIF p_interest_rate <= 0 OR p_interest_rate > 40 THEN
        RAISE e_invalid_rate;
    ELSE
        v_rate := p_interest_rate;
    END IF;

    -- 4. Check the proposed DTI against the grade policy cap
    v_dti_check := fn_validate_loan_dti(p_borrower_id, p_grade_code, p_loan_amount);
    v_dti       := fn_calc_dti_ratio(p_loan_amount, v_income);

    IF v_dti_check <> 'VALID' THEN
        RAISE e_dti_exceeded;
    END IF;

    -- 5. Insert the new loan and capture its generated loan_id
    INSERT INTO loans (
        borrower_id, grade_code, intent_code,
        loan_amount, interest_rate, loan_percent_income, loan_status
    ) VALUES (
        p_borrower_id, UPPER(TRIM(p_grade_code)), UPPER(TRIM(p_intent_code)),
        p_loan_amount, v_rate, v_dti, 0
    )
    RETURNING loan_id INTO p_new_loan_id;

    -- 6. Score the loan and insert its first review row
    v_risk_score := fn_get_borrower_risk_score(p_new_loan_id);
    IF v_risk_score <= c_auto_max_score THEN
        v_review_status := 'AUTO_APPROVED';
    ELSE
        v_review_status := 'MANAGER_APPROVED';
    END IF;

    INSERT INTO loan_risk_reviews (
        loan_id, calculated_risk_score, review_status, reviewer_role
    ) VALUES (
        p_new_loan_id, v_risk_score, v_review_status, 'SYSTEM_PLSQL'
    );

    -- 7. Log the new loan in CREDIT_AUDIT_LOG (the caller decides when to COMMIT)
    INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
    VALUES (
        p_new_loan_id,
        'LOANS',
        'INSERT',
        'Loan registered via proc_register_loan | DTI=' || v_dti || ' | Score=' || v_risk_score
    );

    p_status_msg := 'SUCCESS: Loan ' || p_new_loan_id || ' registered (' || v_review_status || ', Score=' || v_risk_score || ').';

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_register_loan;
        p_new_loan_id := NULL;
        RAISE_APPLICATION_ERROR(-20003, 'Borrower ID ' || p_borrower_id || ' was not found.');
    WHEN e_intent_missing THEN
        ROLLBACK TO sp_register_loan;
        p_new_loan_id := NULL;
        RAISE_APPLICATION_ERROR(-20003, 'Loan intent code "' || p_intent_code || '" does not exist.');
    WHEN e_invalid_rate THEN
        ROLLBACK TO sp_register_loan;
        p_new_loan_id := NULL;
        RAISE_APPLICATION_ERROR(-20001, 'Interest rate must be greater than 0 and at most 40%.');
    WHEN e_dti_exceeded THEN
        ROLLBACK TO sp_register_loan;
        p_new_loan_id := NULL;
        RAISE_APPLICATION_ERROR(-20002, 'Loan rejected: proposed DTI (' || v_dti || ') exceeds allowed policy limit for grade ' || UPPER(TRIM(p_grade_code)) || '.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_register_loan;
        p_new_loan_id := NULL;
        IF SQLCODE BETWEEN -20999 AND -20000 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, 'Failed to register loan: ' || SQLERRM);
        END IF;
END proc_register_loan;
/
SHOW ERRORS PROCEDURE proc_register_loan;
