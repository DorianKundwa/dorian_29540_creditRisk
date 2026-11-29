/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_indexes.sql - FK, composite, and function-based indexes in creditrisk_idx
=====================================================================
*/

-- Refresh table stats so the execution plan reflects our real row counts
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'LOANS');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'BORROWERS');

-- Check execution plan before adding indexes (runs a full table scan)
EXPLAIN PLAN FOR
SELECT loan_id, borrower_id, loan_amount, loan_percent_income
FROM loans
WHERE loan_status = 1 AND loan_percent_income > 0.45;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Create foreign key indexes in creditrisk_idx to speed up joins and protect parent deletes
CREATE INDEX idx_loans_borrower_id    ON loans (borrower_id)          TABLESPACE creditrisk_idx; -- Speeds up borrower-to-loan joins
CREATE INDEX idx_loans_grade_code     ON loans (grade_code)           TABLESPACE creditrisk_idx; -- Speeds up credit grade joins and filters
CREATE INDEX idx_loans_intent_code    ON loans (intent_code)          TABLESPACE creditrisk_idx; -- Speeds up loan sector grouping
CREATE INDEX idx_reviews_loan_id      ON loan_risk_reviews (loan_id)  TABLESPACE creditrisk_idx; -- Prevents full table locks when deleting a loan
CREATE INDEX idx_audit_log_loan_id    ON credit_audit_log (loan_id)   TABLESPACE creditrisk_idx; -- Speeds up audit lookups and SET NULL updates

-- Index on borrower income for sorting and income range queries
CREATE INDEX idx_borrowers_income     ON borrowers (person_income)    TABLESPACE creditrisk_idx;

-- Composite index for queries filtering by both loan status and high DTI
CREATE INDEX idx_loans_status_dti     ON loans (loan_status, loan_percent_income) TABLESPACE creditrisk_idx;

-- Function-based index for case-insensitive home ownership searches
CREATE INDEX idx_borrowers_upper_home ON borrowers (UPPER(home_ownership)) TABLESPACE creditrisk_idx;

-- Refresh stats on LOANS so the optimizer picks up the new indexes
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'LOANS');

-- Check execution plan after adding indexes (uses idx_loans_status_dti instead of a full scan)
EXPLAIN PLAN FOR
SELECT loan_id, borrower_id, loan_amount, loan_percent_income
FROM loans
WHERE loan_status = 1 AND loan_percent_income > 0.45;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Confirm all custom indexes are stored in CREDITRISK_IDX
SELECT index_name, table_name, index_type, uniqueness, tablespace_name, status
FROM user_indexes
WHERE table_name IN ('BORROWERS','LOAN_GRADES','LOAN_INTENTS','LOANS','LOAN_RISK_REVIEWS','CREDIT_AUDIT_LOG')
ORDER BY table_name, index_name;
