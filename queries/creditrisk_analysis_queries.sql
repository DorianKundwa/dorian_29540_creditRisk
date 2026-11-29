/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : creditrisk_analysis_queries.sql - Joins, GROUP BY, subqueries & views
=====================================================================
*/

SHOW CON_NAME;

-- 1. Sample 10 rows from the portfolio reporting view
SELECT * FROM vw_loan_portfolio_report WHERE ROWNUM <= 10;

-- 2. Top 10 highest default rate groups from the sector summary view
SELECT * FROM vw_sector_default_summary
ORDER BY default_rate_pct DESC
FETCH FIRST 10 ROWS ONLY;

-- 3. Inspect records from the read-only audit view
SELECT * FROM vw_credit_audit_readonly;

-- 4. Default rate and average loan size grouped by home ownership
SELECT b.home_ownership,
       COUNT(l.loan_id) AS total_loans,
       SUM(l.loan_status) AS total_defaults,
       ROUND(AVG(l.loan_status) * 100, 2) AS default_rate_pct,
       ROUND(AVG(l.loan_amount), 2) AS avg_loan_amount
FROM loans l
JOIN borrowers b ON l.borrower_id = b.borrower_id
GROUP BY b.home_ownership
ORDER BY default_rate_pct DESC;

-- 5. Subquery: loans that are larger than the average loan in their own credit grade
SELECT l.loan_id,
       l.grade_code,
       i.intent_name,
       l.loan_amount,
       l.loan_percent_income,
       l.loan_status
FROM loans l
JOIN loan_intents i ON l.intent_code = i.intent_code
WHERE l.loan_amount > (
    SELECT AVG(l2.loan_amount)
    FROM loans l2
    WHERE l2.grade_code = l.grade_code
)
ORDER BY l.loan_amount DESC
FETCH FIRST 10 ROWS ONLY;
