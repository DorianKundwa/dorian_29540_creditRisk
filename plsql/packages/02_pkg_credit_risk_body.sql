/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_pkg_credit_risk_body.sql - Package Body with private helpers
=====================================================================
*/

CREATE OR REPLACE PACKAGE BODY pkg_credit_risk AS

    -- Private helpers (only visible inside the package body)

    -- Writes audit entries to CREDIT_AUDIT_LOG in one central place
    PROCEDURE priv_write_audit_log (
        p_loan_id     IN credit_audit_log.loan_id%TYPE,
        p_table_name  IN credit_audit_log.table_name%TYPE,
        p_action_type IN credit_audit_log.action_type%TYPE,
        p_details     IN credit_audit_log.details%TYPE
    ) IS
    BEGIN
        INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
        VALUES (p_loan_id, p_table_name, p_action_type, p_details);
    END priv_write_audit_log;

    -- Returns the internal risk points for a credit grade
    FUNCTION priv_get_grade_penalty (
        p_grade_code IN loan_grades.grade_code%TYPE
    ) RETURN NUMBER IS
    BEGIN
        RETURN CASE UPPER(TRIM(p_grade_code))
                   WHEN 'A' THEN 5
                   WHEN 'B' THEN 10
                   WHEN 'C' THEN 15
                   WHEN 'D' THEN 22
                   WHEN 'E' THEN 28
                   ELSE          35
               END;
    END priv_get_grade_penalty;

    -- Public functions

    FUNCTION fn_calc_dti_ratio (
        p_loan_amount   IN loans.loan_amount%TYPE,
        p_annual_income IN borrowers.person_income%TYPE
    ) RETURN loans.loan_percent_income%TYPE
    DETERMINISTIC IS
    BEGIN
        IF p_loan_amount IS NULL OR p_annual_income IS NULL OR p_loan_amount <= 0 OR p_annual_income < 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Loan amount and annual income must be positive numbers.');
        END IF;
        RETURN ROUND(p_loan_amount / p_annual_income, 2);
    EXCEPTION
        WHEN ZERO_DIVIDE THEN
            RAISE_APPLICATION_ERROR(-20001, 'Annual income cannot be zero.');
    END fn_calc_dti_ratio;

    FUNCTION fn_lookup_grade_rate (
        p_grade_code IN loan_grades.grade_code%TYPE
    ) RETURN loan_grades.standard_int_rate%TYPE IS
        v_rate loan_grades.standard_int_rate%TYPE;
    BEGIN
        SELECT standard_int_rate
        INTO v_rate
        FROM loan_grades
        WHERE grade_code = UPPER(TRIM(p_grade_code));
        RETURN v_rate;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Grade code "' || p_grade_code || '" not found in LOAN_GRADES.');
    END fn_lookup_grade_rate;

    FUNCTION fn_validate_loan_dti (
        p_borrower_id IN borrowers.borrower_id%TYPE,
        p_grade_code  IN loan_grades.grade_code%TYPE,
        p_loan_amount IN loans.loan_amount%TYPE
    ) RETURN VARCHAR2 IS
        v_income  borrowers.person_income%TYPE;
        v_max_dti loan_grades.max_allowed_dti%TYPE;
        v_dti     loans.loan_percent_income%TYPE;
    BEGIN
        SELECT person_income INTO v_income FROM borrowers WHERE borrower_id = p_borrower_id;
        SELECT max_allowed_dti INTO v_max_dti FROM loan_grades WHERE grade_code = UPPER(TRIM(p_grade_code));

        v_dti := fn_calc_dti_ratio(p_loan_amount, v_income);
        IF v_dti > 1.00 OR v_dti > v_max_dti THEN
            RETURN 'EXCEEDS_LIMIT';
        END IF;
        RETURN 'VALID';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Borrower or credit grade not found during DTI validation.');
    END fn_validate_loan_dti;

    FUNCTION fn_get_borrower_risk_score (
        p_loan_id IN loans.loan_id%TYPE
    ) RETURN loan_risk_reviews.calculated_risk_score%TYPE IS
        v_dti           loans.loan_percent_income%TYPE;
        v_grade         loans.grade_code%TYPE;
        v_default_flag  borrowers.default_on_file%TYPE;
        v_priority_flag loan_intents.priority_review_flag%TYPE;
        v_score         NUMBER;
    BEGIN
        SELECT l.loan_percent_income, l.grade_code, b.default_on_file, i.priority_review_flag
        INTO v_dti, v_grade, v_default_flag, v_priority_flag
        FROM loans l
        JOIN borrowers b    ON l.borrower_id = b.borrower_id
        JOIN loan_intents i ON l.intent_code = i.intent_code
        WHERE l.loan_id = p_loan_id;

        -- Use our private grade penalty helper in PL/SQL
        v_score := ROUND(v_dti * 55)
                 + priv_get_grade_penalty(v_grade)
                 + CASE WHEN v_default_flag = 'Y' THEN 20 ELSE 0 END
                 + CASE WHEN v_priority_flag = 'Y' THEN 5 ELSE 0 END;

        RETURN LEAST(100, GREATEST(0, v_score));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Loan ID ' || p_loan_id || ' not found.');
    END fn_get_borrower_risk_score;

    -- Public procedures

    PROCEDURE proc_register_loan (
        p_borrower_id   IN  loans.borrower_id%TYPE,
        p_grade_code    IN  loans.grade_code%TYPE,
        p_intent_code   IN  loans.intent_code%TYPE,
        p_loan_amount   IN  loans.loan_amount%TYPE,
        p_interest_rate IN  loans.interest_rate%TYPE DEFAULT NULL,
        p_new_loan_id   OUT loans.loan_id%TYPE,
        p_status_msg    OUT VARCHAR2
    ) IS
        v_income        borrowers.person_income%TYPE;
        v_rate          loans.interest_rate%TYPE;
        v_dti           loans.loan_percent_income%TYPE;
        v_score         loan_risk_reviews.calculated_risk_score%TYPE;
        v_review_status loan_risk_reviews.review_status%TYPE;
        v_intent_cnt    NUMBER;
    BEGIN
        SAVEPOINT sp_pkg_reg;

        SELECT person_income INTO v_income FROM borrowers WHERE borrower_id = p_borrower_id;
        SELECT COUNT(*) INTO v_intent_cnt FROM loan_intents WHERE intent_code = UPPER(TRIM(p_intent_code));
        IF v_intent_cnt = 0 THEN
            RAISE_APPLICATION_ERROR(-20003, 'Intent code "' || p_intent_code || '" does not exist.');
        END IF;

        v_rate := NVL(p_interest_rate, fn_lookup_grade_rate(p_grade_code));
        IF v_rate <= 0 OR v_rate > 40 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Interest rate must be between 0.01 and 40.');
        END IF;

        IF fn_validate_loan_dti(p_borrower_id, p_grade_code, p_loan_amount) <> 'VALID' THEN
            RAISE_APPLICATION_ERROR(-20002, 'Proposed loan violates max_allowed_dti for grade ' || UPPER(TRIM(p_grade_code)));
        END IF;

        v_dti := fn_calc_dti_ratio(p_loan_amount, v_income);

        INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
        VALUES (p_borrower_id, UPPER(TRIM(p_grade_code)), UPPER(TRIM(p_intent_code)), p_loan_amount, v_rate, v_dti, 0)
        RETURNING loan_id INTO p_new_loan_id;

        v_score := fn_get_borrower_risk_score(p_new_loan_id);
        v_review_status := CASE WHEN v_score <= c_auto_approve_score THEN 'AUTO_APPROVED' ELSE 'MANAGER_APPROVED' END;

        INSERT INTO loan_risk_reviews (loan_id, calculated_risk_score, review_status, reviewer_role)
        VALUES (p_new_loan_id, v_score, v_review_status, 'SYSTEM_PLSQL');

        -- Log the new loan through our private audit helper
        priv_write_audit_log(p_new_loan_id, 'LOANS', 'INSERT', 'Package registered loan | DTI=' || v_dti || ' | Score=' || v_score);

        p_status_msg := 'PKG SUCCESS: Loan ' || p_new_loan_id || ' (' || v_review_status || ', Score=' || v_score || ')';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO sp_pkg_reg;
            p_new_loan_id := NULL;
            RAISE_APPLICATION_ERROR(-20003, 'Borrower ID ' || p_borrower_id || ' not found.');
        WHEN OTHERS THEN
            ROLLBACK TO sp_pkg_reg;
            p_new_loan_id := NULL;
            RAISE;
    END proc_register_loan;

    PROCEDURE proc_review_loan_status (
        p_loan_id        IN     loans.loan_id%TYPE,
        p_reviewer_role  IN     loan_risk_reviews.reviewer_role%TYPE,
        p_loan_status    IN OUT loans.loan_status%TYPE,
        p_review_outcome OUT    loan_risk_reviews.review_status%TYPE
    ) IS
        v_old_status loans.loan_status%TYPE;
        v_score      loan_risk_reviews.calculated_risk_score%TYPE;
    BEGIN
        SAVEPOINT sp_pkg_rev;

        IF p_loan_status NOT IN (0, 1) OR UPPER(TRIM(p_reviewer_role)) NOT IN ('SYSTEM_PLSQL', 'LOAN_OFFICER', 'CREDIT_MANAGER') THEN
            RAISE_APPLICATION_ERROR(-20004, 'Invalid loan status or reviewer role.');
        END IF;

        SELECT loan_status INTO v_old_status FROM loans WHERE loan_id = p_loan_id FOR UPDATE;
        v_score := fn_get_borrower_risk_score(p_loan_id);

        p_review_outcome := CASE
                                WHEN p_loan_status = 1 THEN 'FLAGGED_DEFAULT'
                                WHEN v_score <= c_auto_approve_score THEN 'AUTO_APPROVED'
                                ELSE 'MANAGER_APPROVED'
                            END;

        UPDATE loans SET loan_status = p_loan_status WHERE loan_id = p_loan_id;

        INSERT INTO loan_risk_reviews (loan_id, calculated_risk_score, review_status, reviewer_role)
        VALUES (p_loan_id, v_score, p_review_outcome, UPPER(TRIM(p_reviewer_role)));

        priv_write_audit_log(p_loan_id, 'LOANS', 'UPDATE', 'PKG review: status ' || v_old_status || ' -> ' || p_loan_status);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO sp_pkg_rev;
            RAISE_APPLICATION_ERROR(-20003, 'Loan ID ' || p_loan_id || ' not found.');
        WHEN OTHERS THEN
            ROLLBACK TO sp_pkg_rev;
            RAISE;
    END proc_review_loan_status;

    PROCEDURE proc_batch_flag_high_risk (
        p_grade_code    IN  loans.grade_code%TYPE DEFAULT NULL,
        p_min_dti       IN  loans.loan_percent_income%TYPE DEFAULT 0.45,
        p_max_rows      IN  NUMBER DEFAULT 500,
        p_flagged_count OUT NUMBER
    ) IS
        CURSOR cur_pkg_high_risk IS
            SELECT l.loan_id,
                   l.loan_percent_income,
                   l.grade_code,
                   l.loan_status,
                   b.default_on_file,
                   i.priority_review_flag
            FROM loans l
            JOIN borrowers b    ON l.borrower_id = b.borrower_id
            JOIN loan_intents i ON l.intent_code = i.intent_code
            WHERE l.loan_percent_income >= p_min_dti
              AND (p_grade_code IS NULL OR l.grade_code = UPPER(TRIM(p_grade_code)))
              AND NOT EXISTS (SELECT 1 FROM loan_risk_reviews r WHERE r.loan_id = l.loan_id)
            FETCH FIRST p_max_rows ROWS ONLY;

        TYPE t_raw_tab    IS TABLE OF cur_pkg_high_risk%ROWTYPE;
        TYPE t_id_tab     IS TABLE OF loans.loan_id%TYPE INDEX BY PLS_INTEGER;
        TYPE t_score_tab  IS TABLE OF loan_risk_reviews.calculated_risk_score%TYPE INDEX BY PLS_INTEGER;
        TYPE t_status_tab IS TABLE OF loan_risk_reviews.review_status%TYPE INDEX BY PLS_INTEGER;

        v_rows     t_raw_tab;
        v_ids      t_id_tab;
        v_scores   t_score_tab;
        v_statuses t_status_tab;
        v_raw_calc NUMBER;
    BEGIN
        SAVEPOINT sp_pkg_batch;
        p_flagged_count := 0;

        IF p_min_dti <= 0 OR p_min_dti > 1 OR p_max_rows <= 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Invalid batch parameters.');
        END IF;

        OPEN cur_pkg_high_risk;
        LOOP
            FETCH cur_pkg_high_risk BULK COLLECT INTO v_rows LIMIT c_default_batch_size;
            EXIT WHEN v_rows.COUNT = 0;

            v_ids.DELETE;
            v_scores.DELETE;
            v_statuses.DELETE;

            FOR idx IN 1 .. v_rows.COUNT LOOP
                v_ids(idx) := v_rows(idx).loan_id;

                -- Compute score in PL/SQL so we can call private helper priv_get_grade_penalty safely
                v_raw_calc := ROUND(v_rows(idx).loan_percent_income * 55)
                            + priv_get_grade_penalty(v_rows(idx).grade_code)
                            + CASE WHEN v_rows(idx).default_on_file = 'Y' THEN 20 ELSE 0 END
                            + CASE WHEN v_rows(idx).priority_review_flag = 'Y' THEN 5 ELSE 0 END;

                v_scores(idx)   := LEAST(100, GREATEST(0, v_raw_calc));
                v_statuses(idx) := CASE WHEN v_rows(idx).loan_status = 1 THEN 'FLAGGED_DEFAULT' ELSE 'MANAGER_APPROVED' END;
            END LOOP;

            FORALL i IN 1 .. v_ids.COUNT
                INSERT INTO loan_risk_reviews (loan_id, calculated_risk_score, review_status, reviewer_role)
                VALUES (v_ids(i), v_scores(i), v_statuses(i), 'CREDIT_MANAGER');

            p_flagged_count := p_flagged_count + SQL%ROWCOUNT;
        END LOOP;
        CLOSE cur_pkg_high_risk;

        IF p_flagged_count > 0 THEN
            priv_write_audit_log(NULL, 'LOAN_RISK_REVIEWS', 'INSERT', 'PKG batch flagged ' || p_flagged_count || ' high-risk loans');
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_pkg_high_risk%ISOPEN THEN CLOSE cur_pkg_high_risk; END IF;
            ROLLBACK TO sp_pkg_batch;
            RAISE;
    END proc_batch_flag_high_risk;

END pkg_credit_risk;
/
SHOW ERRORS PACKAGE BODY pkg_credit_risk;
