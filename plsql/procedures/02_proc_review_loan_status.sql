/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_proc_review_loan_status.sql - Review & update loan status (uses IN OUT)
=====================================================================
*/

CREATE OR REPLACE PROCEDURE proc_review_loan_status (
    p_loan_id        IN     loans.loan_id%TYPE,
    p_reviewer_role  IN     loan_risk_reviews.reviewer_role%TYPE,
    p_loan_status    IN OUT loans.loan_status%TYPE,
    p_review_outcome OUT    loan_risk_reviews.review_status%TYPE
)
IS
    v_old_status    loans.loan_status%TYPE;
    v_score         loan_risk_reviews.calculated_risk_score%TYPE;
    e_invalid_input EXCEPTION;
BEGIN
    SAVEPOINT sp_review_loan;

    IF p_loan_id IS NULL OR p_loan_status NOT IN (0, 1) OR
       UPPER(TRIM(p_reviewer_role)) NOT IN ('SYSTEM_PLSQL', 'LOAN_OFFICER', 'CREDIT_MANAGER') THEN
        RAISE e_invalid_input;
    END IF;

    -- Lock the loan row and grab its current status (raises NO_DATA_FOUND if missing)
    SELECT loan_status
    INTO v_old_status
    FROM loans
    WHERE loan_id = p_loan_id
    FOR UPDATE;

    -- Recalculate the loan's risk score
    v_score := fn_get_borrower_risk_score(p_loan_id);

    -- Pick the new review status based on loan outcome and risk score
    IF p_loan_status = 1 THEN
        p_review_outcome := 'FLAGGED_DEFAULT';
    ELSIF v_score <= 40 THEN
        p_review_outcome := 'AUTO_APPROVED';
    ELSE
        p_review_outcome := 'MANAGER_APPROVED';
    END IF;

    -- Save the new status in LOANS
    UPDATE loans
    SET loan_status = p_loan_status
    WHERE loan_id = p_loan_id;

    -- Add a review entry in LOAN_RISK_REVIEWS
    INSERT INTO loan_risk_reviews (
        loan_id, calculated_risk_score, review_status, reviewer_role
    ) VALUES (
        p_loan_id, v_score, p_review_outcome, UPPER(TRIM(p_reviewer_role))
    );

    -- Log the status change in CREDIT_AUDIT_LOG
    INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
    VALUES (
        p_loan_id,
        'LOANS',
        'UPDATE',
        'Status changed from ' || v_old_status || ' to ' || p_loan_status || ' by ' || UPPER(TRIM(p_reviewer_role))
    );

EXCEPTION
    WHEN e_invalid_input THEN
        ROLLBACK TO sp_review_loan;
        RAISE_APPLICATION_ERROR(-20004, 'Invalid input: loan_status must be 0 or 1, and reviewer_role must be SYSTEM_PLSQL, LOAN_OFFICER, or CREDIT_MANAGER.');
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_review_loan;
        RAISE_APPLICATION_ERROR(-20003, 'Loan ID ' || p_loan_id || ' does not exist.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_review_loan;
        IF SQLCODE BETWEEN -20999 AND -20000 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in proc_review_loan_status: ' || SQLERRM);
        END IF;
END proc_review_loan_status;
/
SHOW ERRORS PROCEDURE proc_review_loan_status;
