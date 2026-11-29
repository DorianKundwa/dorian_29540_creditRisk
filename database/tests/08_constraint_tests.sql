/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 08_constraint_tests.sql - Prove every constraint type rejects bad data
=====================================================================
*/

SHOW CON_NAME;

-- 1. Test primary key: try inserting duplicate grade 'A' (rejected by pk_loan_grades)
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti)
VALUES ('A', 'Duplicate Grade Test', 8.00, 0.50);

-- 2. Test unique constraint: try inserting duplicate intent name 'EDUCATION' (rejected by uq_loan_intents_intent_name)
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag)
VALUES ('INT-DUP', 'EDUCATION', 'Duplicate Intent Test', 'N');

-- 3. Test foreign key: try adding a loan for a borrower ID that does not exist (rejected by fk_loans_borrowers)
INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
VALUES (9999999, 'A', 'INT-EDU', 5000, 10.50, 0.20, 0);

-- 4. Test NOT NULL: try adding a borrower without an income (rejected by nn_borrowers_person_income)
INSERT INTO borrowers (person_age, person_income, home_ownership, cred_hist_years, default_on_file)
VALUES (30, NULL, 'RENT', 5, 'N');

-- 5. Test check constraint on age: try inserting age 144 (rejected by ck_borrowers_person_age)
INSERT INTO borrowers (person_age, person_income, home_ownership, cred_hist_years, default_on_file)
VALUES (144, 45000, 'RENT', 5, 'N');

-- 6. Test check constraint on amount: try inserting a negative loan amount (rejected by ck_loans_loan_amount)
INSERT INTO loans (borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
VALUES (1, 'B', 'INT-EDU', -1500, 11.00, 0.20, 0);

-- 7. Test read-only view: try deleting from the audit view (rejected with ORA-42399)
DELETE FROM vw_credit_audit_readonly WHERE audit_id = 1;
