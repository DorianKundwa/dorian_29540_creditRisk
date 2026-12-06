/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_proc_batch_flag_high_risk.sql - Explicit cursor + BULK COLLECT + FORALL
=====================================================================
*/

CREATE OR REPLACE PROCEDURE proc_batch_flag_high_risk (
    p_grade_code    IN  loans.grade_code%TYPE DEFAULT NULL,
    p_min_dti       IN  loans.loan_percent_income%TYPE DEFAULT 0.45,
    p_max_rows      IN  NUMBER DEFAULT 500,
    p_flagged_count OUT NUMBER
)
IS
    -- Parameterized cursor finding high-DTI loans that don't have a review yet
    CURSOR cur_high_risk_loans (
        cp_grade   loans.grade_code%TYPE,
        cp_min_dti loans.loan_percent_income%TYPE,
        cp_limit   NUMBER
    ) IS
        SELECT l.loan_id,
               LEAST(100, GREATEST(0,
                   ROUND(l.loan_percent_income * 55)
                   + CASE l.grade_code WHEN 'A' THEN 5 WHEN 'B' THEN 10 WHEN 'C' THEN 15 WHEN 'D' THEN 22 WHEN 'E' THEN 28 ELSE 35 END
                   + CASE WHEN b.default_on_file = 'Y' THEN 20 ELSE 0 END
                   + CASE WHEN i.priority_review_flag = 'Y' THEN 5 ELSE 0 END
               )) AS calc_score,
               CASE WHEN l.loan_status = 1 THEN 'FLAGGED_DEFAULT' ELSE 'MANAGER_APPROVED' END AS rev_status
        FROM loans l
        JOIN borrowers b    ON l.borrower_id = b.borrower_id
        JOIN loan_intents i ON l.intent_code = i.intent_code
        WHERE l.loan_percent_income >= cp_min_dti
          AND (cp_grade IS NULL OR l.grade_code = UPPER(TRIM(cp_grade)))
          AND NOT EXISTS (
              SELECT 1 FROM loan_risk_reviews r WHERE r.loan_id = l.loan_id
          )
        FETCH FIRST cp_limit ROWS ONLY;

    -- Collections used to load and insert rows in bulk batches
    TYPE t_loan_id_tab IS TABLE OF loans.loan_id%TYPE;
    TYPE t_score_tab   IS TABLE OF loan_risk_reviews.calculated_risk_score%TYPE;
    TYPE t_status_tab  IS TABLE OF loan_risk_reviews.review_status%TYPE;

    v_loan_ids   t_loan_id_tab;
    v_scores     t_score_tab;
    v_statuses   t_status_tab;

    c_batch_size CONSTANT PLS_INTEGER := 200;
    e_bad_params EXCEPTION;
    e_bulk_err   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_bulk_err, -24381);
BEGIN
    SAVEPOINT sp_batch_flag;
    p_flagged_count := 0;

    IF p_min_dti <= 0 OR p_min_dti > 1 OR p_max_rows <= 0 THEN
        RAISE e_bad_params;
    END IF;

    OPEN cur_high_risk_loans(p_grade_code, p_min_dti, p_max_rows);
    LOOP
        FETCH cur_high_risk_loans
        BULK COLLECT INTO v_loan_ids, v_scores, v_statuses
        LIMIT c_batch_size;

        EXIT WHEN v_loan_ids.COUNT = 0;

        FORALL i IN 1 .. v_loan_ids.COUNT SAVE EXCEPTIONS
            INSERT INTO loan_risk_reviews (
                loan_id, calculated_risk_score, review_status, reviewer_role
            ) VALUES (
                v_loan_ids(i), v_scores(i), v_statuses(i), 'CREDIT_MANAGER'
            );

        p_flagged_count := p_flagged_count + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_high_risk_loans;

    IF p_flagged_count > 0 THEN
        INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
        VALUES (
            NULL,
            'LOAN_RISK_REVIEWS',
            'INSERT',
            'Batch cursor flagged ' || p_flagged_count || ' high-risk loans (DTI >= ' || p_min_dti || ')'
        );
    END IF;

EXCEPTION
    WHEN e_bad_params THEN
        IF cur_high_risk_loans%ISOPEN THEN CLOSE cur_high_risk_loans; END IF;
        ROLLBACK TO sp_batch_flag;
        RAISE_APPLICATION_ERROR(-20001, 'Invalid parameters: p_min_dti must be in (0, 1] and p_max_rows > 0.');
    WHEN e_bulk_err THEN
        IF cur_high_risk_loans%ISOPEN THEN CLOSE cur_high_risk_loans; END IF;
        ROLLBACK TO sp_batch_flag;
        RAISE_APPLICATION_ERROR(-20005, 'Bulk insert encountered ' || SQL%BULK_EXCEPTIONS.COUNT || ' row error(s); batch rolled back.');
    WHEN OTHERS THEN
        IF cur_high_risk_loans%ISOPEN THEN CLOSE cur_high_risk_loans; END IF;
        ROLLBACK TO sp_batch_flag;
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in proc_batch_flag_high_risk: ' || SQLERRM);
END proc_batch_flag_high_risk;
/
SHOW ERRORS PROCEDURE proc_batch_flag_high_risk;
