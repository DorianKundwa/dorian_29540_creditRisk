/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 07_load_tables.sql - Populate 3NF parent tables first, then child tables
=====================================================================
*/

-- 1. Load parent table: LOAN_GRADES (grades A through G)
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('A', 'Prime Low Risk',    7.35,  0.50);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('B', 'Low-Moderate Risk', 10.99, 0.50);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('C', 'Moderate Risk',     13.45, 0.45);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('D', 'High Risk',         15.30, 0.40);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('E', 'Very High Risk',    17.00, 0.35);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('F', 'Severe Risk',       18.60, 0.30);
INSERT INTO loan_grades (grade_code, risk_level, standard_int_rate, max_allowed_dti) VALUES ('G', 'Subprime Critical', 20.25, 0.25);

-- 2. Load parent table: LOAN_INTENTS (6 loan purpose categories)
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-PER', 'PERSONAL',          'Consumer Lending',   'N');
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-EDU', 'EDUCATION',         'Human Capital',      'N');
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-MED', 'MEDICAL',           'Essential / Health', 'N');
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-VEN', 'VENTURE',           'Business / SME',     'Y');
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-HOM', 'HOMEIMPROVEMENT',   'Real Estate',        'N');
INSERT INTO loan_intents (intent_code, intent_name, sector_category, priority_review_flag) VALUES ('INT-DEB', 'DEBTCONSOLIDATION', 'Debt Restructuring', 'Y');

-- 3. Load parent table: BORROWERS (unique borrower profiles from clean staging)
INSERT INTO borrowers (
    person_age, person_income, home_ownership,
    emp_length_years, cred_hist_years, default_on_file
)
SELECT DISTINCT
    person_age, person_income, home_ownership,
    emp_length_years, cred_hist_years, default_on_file
FROM stg_credit_risk_clean;

-- 4. Load child table: LOANS (match each clean loan back to its borrower, grade, and intent)
INSERT INTO loans (
    borrower_id, grade_code, intent_code,
    loan_amount, interest_rate, loan_percent_income, loan_status
)
SELECT b.borrower_id,
       c.loan_grade,
       i.intent_code,
       c.loan_amount,
       c.interest_rate,
       c.loan_percent_income,
       c.loan_status
FROM stg_credit_risk_clean c
JOIN borrowers b
  ON b.person_age      = c.person_age
 AND b.person_income   = c.person_income
 AND b.home_ownership  = c.home_ownership
 AND NVL(b.emp_length_years, -1) = NVL(c.emp_length_years, -1)
 AND b.cred_hist_years = c.cred_hist_years
 AND b.default_on_file = c.default_on_file
JOIN loan_intents i
  ON i.intent_name = c.loan_intent;

-- 5. Load child table: LOAN_RISK_REVIEWS (initial risk scores for the first 1,000 loans)
INSERT INTO loan_risk_reviews (loan_id, calculated_risk_score, review_status, reviewer_role)
SELECT l.loan_id,
       LEAST(100,
           ROUND(l.loan_percent_income * 60)
           + CASE WHEN b.default_on_file = 'Y' THEN 25 ELSE 0 END
           + CASE l.grade_code WHEN 'A' THEN 5 WHEN 'B' THEN 10 WHEN 'C' THEN 15 ELSE 25 END
       ) AS score,
       CASE
           WHEN l.loan_status = 1 THEN 'FLAGGED_DEFAULT'
           WHEN l.loan_percent_income <= 0.30 AND b.default_on_file = 'N' THEN 'AUTO_APPROVED'
           ELSE 'MANAGER_APPROVED'
       END,
       CASE
           WHEN l.loan_percent_income <= 0.30 AND b.default_on_file = 'N' THEN 'SYSTEM_PLSQL'
           ELSE 'CREDIT_MANAGER'
       END
FROM loans l
JOIN borrowers b ON l.borrower_id = b.borrower_id
WHERE ROWNUM <= 1000;

-- 6. Record the completed data load in CREDIT_AUDIT_LOG
INSERT INTO credit_audit_log (loan_id, table_name, action_type, details)
VALUES (NULL, 'LOANS', 'ETL_LOAD', 'Initial Phase IV cleaned dataset loaded from STG_CREDIT_RISK_CLEAN into 3NF tables');

COMMIT;

-- Check final row counts across all 6 tables
SELECT 'LOAN_GRADES' AS table_name, COUNT(*) AS row_count FROM loan_grades
UNION ALL SELECT 'LOAN_INTENTS', COUNT(*) FROM loan_intents
UNION ALL SELECT 'BORROWERS', COUNT(*) FROM borrowers
UNION ALL SELECT 'LOANS', COUNT(*) FROM loans
UNION ALL SELECT 'LOAN_RISK_REVIEWS', COUNT(*) FROM loan_risk_reviews
UNION ALL SELECT 'CREDIT_AUDIT_LOG', COUNT(*) FROM credit_audit_log;
