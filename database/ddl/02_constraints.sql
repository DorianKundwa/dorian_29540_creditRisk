/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_constraints.sql - Named PK, FK, UQ, CK, and NN constraints
=====================================================================
*/

-- Primary keys (indexes saved in creditrisk_idx)
ALTER TABLE borrowers         ADD CONSTRAINT pk_borrowers         PRIMARY KEY (borrower_id) USING INDEX TABLESPACE creditrisk_idx;
ALTER TABLE loan_grades       ADD CONSTRAINT pk_loan_grades       PRIMARY KEY (grade_code)  USING INDEX TABLESPACE creditrisk_idx;
ALTER TABLE loan_intents      ADD CONSTRAINT pk_loan_intents      PRIMARY KEY (intent_code) USING INDEX TABLESPACE creditrisk_idx;
ALTER TABLE loans             ADD CONSTRAINT pk_loans             PRIMARY KEY (loan_id)     USING INDEX TABLESPACE creditrisk_idx;
ALTER TABLE loan_risk_reviews ADD CONSTRAINT pk_loan_risk_reviews PRIMARY KEY (review_id)   USING INDEX TABLESPACE creditrisk_idx;
ALTER TABLE credit_audit_log  ADD CONSTRAINT pk_credit_audit_log  PRIMARY KEY (audit_id)    USING INDEX TABLESPACE creditrisk_idx;

-- Unique constraint so loan intent names cannot be duplicated
ALTER TABLE loan_intents ADD CONSTRAINT uq_loan_intents_intent_name UNIQUE (intent_name) USING INDEX TABLESPACE creditrisk_idx;

-- Named NOT NULL constraints (named explicitly so Oracle doesn't create SYS_C names)
ALTER TABLE borrowers MODIFY (
    person_age       CONSTRAINT nn_borrowers_person_age      NOT NULL,
    person_income    CONSTRAINT nn_borrowers_person_income   NOT NULL,
    home_ownership   CONSTRAINT nn_borrowers_home_ownership  NOT NULL,
    cred_hist_years  CONSTRAINT nn_borrowers_cred_hist_years NOT NULL,
    default_on_file  CONSTRAINT nn_borrowers_default_on_file NOT NULL,
    created_at       CONSTRAINT nn_borrowers_created_at      NOT NULL
);

ALTER TABLE loan_grades MODIFY (
    risk_level        CONSTRAINT nn_loan_grades_risk_level        NOT NULL,
    standard_int_rate CONSTRAINT nn_loan_grades_standard_int_rate NOT NULL,
    max_allowed_dti   CONSTRAINT nn_loan_grades_max_allowed_dti   NOT NULL
);

ALTER TABLE loan_intents MODIFY (
    intent_name          CONSTRAINT nn_loan_intents_intent_name          NOT NULL,
    sector_category      CONSTRAINT nn_loan_intents_sector_category      NOT NULL,
    priority_review_flag CONSTRAINT nn_loan_intents_priority_review_flag NOT NULL
);

ALTER TABLE loans MODIFY (
    borrower_id         CONSTRAINT nn_loans_borrower_id         NOT NULL,
    grade_code          CONSTRAINT nn_loans_grade_code          NOT NULL,
    intent_code         CONSTRAINT nn_loans_intent_code         NOT NULL,
    loan_amount         CONSTRAINT nn_loans_loan_amount         NOT NULL,
    interest_rate       CONSTRAINT nn_loans_interest_rate       NOT NULL,
    loan_percent_income CONSTRAINT nn_loans_loan_percent_income NOT NULL,
    loan_status         CONSTRAINT nn_loans_loan_status         NOT NULL,
    application_date    CONSTRAINT nn_loans_application_date    NOT NULL
);

ALTER TABLE loan_risk_reviews MODIFY (
    loan_id               CONSTRAINT nn_loan_risk_reviews_loan_id       NOT NULL,
    calculated_risk_score CONSTRAINT nn_loan_risk_reviews_score         NOT NULL,
    review_status         CONSTRAINT nn_loan_risk_reviews_review_status NOT NULL,
    reviewer_role         CONSTRAINT nn_loan_risk_reviews_reviewer_role NOT NULL,
    review_date           CONSTRAINT nn_loan_risk_reviews_review_date   NOT NULL
);

ALTER TABLE credit_audit_log MODIFY (
    table_name  CONSTRAINT nn_credit_audit_log_table_name  NOT NULL,
    action_type CONSTRAINT nn_credit_audit_log_action_type NOT NULL,
    db_user     CONSTRAINT nn_credit_audit_log_db_user     NOT NULL,
    action_date CONSTRAINT nn_credit_audit_log_action_date NOT NULL,
    details     CONSTRAINT nn_credit_audit_log_details     NOT NULL
);

-- Check constraints to keep ages, incomes, rates, and flags valid
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_person_age      CHECK (person_age BETWEEN 18 AND 100);
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_person_income   CHECK (person_income > 0);
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_home_ownership  CHECK (home_ownership IN ('RENT', 'OWN', 'MORTGAGE', 'OTHER'));
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_emp_length      CHECK (emp_length_years IS NULL OR (emp_length_years >= 0 AND emp_length_years <= 60));
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_cred_hist       CHECK (cred_hist_years >= 0);
ALTER TABLE borrowers ADD CONSTRAINT ck_borrowers_default_on_file CHECK (default_on_file IN ('Y', 'N'));

ALTER TABLE loan_grades ADD CONSTRAINT ck_loan_grades_grade_code        CHECK (grade_code IN ('A','B','C','D','E','F','G'));
ALTER TABLE loan_grades ADD CONSTRAINT ck_loan_grades_standard_int_rate CHECK (standard_int_rate > 0 AND standard_int_rate <= 40);
ALTER TABLE loan_grades ADD CONSTRAINT ck_loan_grades_max_allowed_dti   CHECK (max_allowed_dti > 0 AND max_allowed_dti <= 1);

ALTER TABLE loan_intents ADD CONSTRAINT ck_loan_intents_priority_flag CHECK (priority_review_flag IN ('Y', 'N'));

ALTER TABLE loans ADD CONSTRAINT ck_loans_loan_amount         CHECK (loan_amount > 0);
ALTER TABLE loans ADD CONSTRAINT ck_loans_interest_rate       CHECK (interest_rate > 0 AND interest_rate <= 40);
ALTER TABLE loans ADD CONSTRAINT ck_loans_loan_percent_income CHECK (loan_percent_income > 0 AND loan_percent_income <= 1);
ALTER TABLE loans ADD CONSTRAINT ck_loans_loan_status         CHECK (loan_status IN (0, 1));

ALTER TABLE loan_risk_reviews ADD CONSTRAINT ck_loan_risk_reviews_score  CHECK (calculated_risk_score BETWEEN 0 AND 100);
ALTER TABLE loan_risk_reviews ADD CONSTRAINT ck_loan_risk_reviews_status CHECK (review_status IN ('AUTO_APPROVED', 'MANAGER_APPROVED', 'REJECTED', 'FLAGGED_DEFAULT'));

ALTER TABLE credit_audit_log ADD CONSTRAINT ck_credit_audit_log_action CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE', 'BLOCKED_INSERT', 'ETL_LOAD'));

-- Foreign keys and delete rules
-- Keep parent borrowers and lookup codes safe from accidental deletion (NO ACTION)
ALTER TABLE loans ADD CONSTRAINT fk_loans_borrowers    FOREIGN KEY (borrower_id) REFERENCES borrowers (borrower_id);
ALTER TABLE loans ADD CONSTRAINT fk_loans_loan_grades  FOREIGN KEY (grade_code)  REFERENCES loan_grades (grade_code);
ALTER TABLE loans ADD CONSTRAINT fk_loans_loan_intents FOREIGN KEY (intent_code) REFERENCES loan_intents (intent_code);

-- Remove risk reviews automatically if their parent loan is deleted (ON DELETE CASCADE)
ALTER TABLE loan_risk_reviews ADD CONSTRAINT fk_loan_risk_reviews_loans
    FOREIGN KEY (loan_id) REFERENCES loans (loan_id) ON DELETE CASCADE;

-- Keep audit records even if a loan is deleted by setting loan_id to NULL (ON DELETE SET NULL)
ALTER TABLE credit_audit_log ADD CONSTRAINT fk_credit_audit_log_loans
    FOREIGN KEY (loan_id) REFERENCES loans (loan_id) ON DELETE SET NULL;

-- Check that every constraint is enabled, validated, and properly named
SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('BORROWERS','LOAN_GRADES','LOAN_INTENTS','LOANS','LOAN_RISK_REVIEWS','CREDIT_AUDIT_LOG')
ORDER BY table_name, constraint_type, constraint_name;
