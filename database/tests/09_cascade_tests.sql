/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 09_cascade_tests.sql - Demonstrate NO ACTION, ON DELETE CASCADE & ON DELETE SET NULL
=====================================================================
*/

SHOW CON_NAME;

-- Insert temporary test rows using negative IDs so real data stays untouched
INSERT INTO borrowers (borrower_id, person_age, person_income, home_ownership, emp_length_years, cred_hist_years, default_on_file)
VALUES (-1, 29, 50000, 'OWN', 4, 5, 'N');

INSERT INTO loans (loan_id, borrower_id, grade_code, intent_code, loan_amount, interest_rate, loan_percent_income, loan_status)
VALUES (-100, -1, 'B', 'INT-EDU', 8000, 10.99, 0.16, 0);

INSERT INTO loan_risk_reviews (review_id, loan_id, calculated_risk_score, review_status, reviewer_role)
VALUES (-200, -100, 22, 'AUTO_APPROVED', 'SYSTEM_PLSQL');

INSERT INTO credit_audit_log (audit_id, loan_id, table_name, action_type, details)
VALUES (-300, -100, 'LOANS', 'INSERT', 'Referential action test audit record');

-- Test 1 (NO ACTION): trying to delete borrower -1 while loan -100 exists gets blocked
DELETE FROM borrowers WHERE borrower_id = -1;

-- Check the child review and audit rows before deleting the loan
SELECT 'BEFORE DELETE - REVIEW COUNT' AS check_step, COUNT(*) AS cnt FROM loan_risk_reviews WHERE review_id = -200;
SELECT 'BEFORE DELETE - AUDIT LOAN_ID' AS check_step, audit_id, loan_id FROM credit_audit_log WHERE audit_id = -300;

-- Test 2 & 3: delete loan -100 to test CASCADE on reviews and SET NULL on audit log
DELETE FROM loans WHERE loan_id = -100;

-- Confirm the review row was deleted automatically
SELECT 'AFTER DELETE - REVIEW COUNT (CASCADE -> 0)' AS check_step, COUNT(*) AS cnt FROM loan_risk_reviews WHERE review_id = -200;

-- Confirm the audit row stayed intact with loan_id changed to NULL
SELECT 'AFTER DELETE - AUDIT ROW (SET NULL)' AS check_step, audit_id, loan_id, details FROM credit_audit_log WHERE audit_id = -300;

-- Undo all test changes so the database goes back to normal
ROLLBACK;
