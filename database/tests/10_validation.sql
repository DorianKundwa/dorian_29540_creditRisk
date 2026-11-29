/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 10_validation.sql - Row count reconciliation, orphan checks & constraint audit
=====================================================================
*/

SHOW CON_NAME;

-- 1. Compare row counts from raw staging to clean staging and final tables
SELECT 'STG_CREDIT_RISK_RAW'   AS source_table, COUNT(*) AS total_rows FROM stg_credit_risk_raw
UNION ALL SELECT 'STG_CREDIT_RISK_CLEAN',       COUNT(*) FROM stg_credit_risk_clean
UNION ALL SELECT 'LOANS (3NF target)',          COUNT(*) FROM loans
UNION ALL SELECT 'BORROWERS (unique profiles)', COUNT(*) FROM borrowers
UNION ALL SELECT 'LOAN_GRADES',                 COUNT(*) FROM loan_grades
UNION ALL SELECT 'LOAN_INTENTS',                COUNT(*) FROM loan_intents
UNION ALL SELECT 'LOAN_RISK_REVIEWS',           COUNT(*) FROM loan_risk_reviews
UNION ALL SELECT 'CREDIT_AUDIT_LOG',            COUNT(*) FROM credit_audit_log;

-- 2. Check for any orphan child rows (every count should be 0)
SELECT 'Orphan LOANS missing BORROWERS'     AS orphan_check, COUNT(*) AS orphan_count
FROM loans l LEFT JOIN borrowers b ON l.borrower_id = b.borrower_id WHERE b.borrower_id IS NULL
UNION ALL
SELECT 'Orphan LOANS missing LOAN_GRADES', COUNT(*)
FROM loans l LEFT JOIN loan_grades g ON l.grade_code = g.grade_code WHERE g.grade_code IS NULL
UNION ALL
SELECT 'Orphan LOANS missing LOAN_INTENTS', COUNT(*)
FROM loans l LEFT JOIN loan_intents i ON l.intent_code = i.intent_code WHERE i.intent_code IS NULL
UNION ALL
SELECT 'Orphan REVIEWS missing LOANS', COUNT(*)
FROM loan_risk_reviews r LEFT JOIN loans l ON r.loan_id = l.loan_id WHERE l.loan_id IS NULL
UNION ALL
SELECT 'Orphan AUDIT rows with invalid non-null LOAN_ID', COUNT(*)
FROM credit_audit_log a LEFT JOIN loans l ON a.loan_id = l.loan_id
WHERE a.loan_id IS NOT NULL AND l.loan_id IS NULL;

-- 3. Verify all named constraints are enabled and validated, with zero SYS_C names
SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('BORROWERS','LOAN_GRADES','LOAN_INTENTS','LOANS','LOAN_RISK_REVIEWS','CREDIT_AUDIT_LOG')
ORDER BY table_name, constraint_type, constraint_name;

SELECT COUNT(*) AS system_generated_constraint_count
FROM user_constraints
WHERE table_name IN ('BORROWERS','LOAN_GRADES','LOAN_INTENTS','LOANS','LOAN_RISK_REVIEWS','CREDIT_AUDIT_LOG')
  AND constraint_name LIKE 'SYS_C%';
