/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_views.sql - Reporting, summary (GROUP BY), and protected views
=====================================================================
*/

-- 1. Reporting view: joins borrowers, loans, grades, and intents into one readable view
CREATE OR REPLACE VIEW vw_loan_portfolio_report AS
SELECT l.loan_id,
       b.borrower_id,
       b.person_age,
       b.person_income,
       b.home_ownership,
       b.default_on_file,
       g.grade_code,
       g.risk_level,
       i.intent_name,
       i.sector_category,
       l.loan_amount,
       l.interest_rate,
       l.loan_percent_income,
       CASE l.loan_status WHEN 1 THEN 'DEFAULT' ELSE 'ACTIVE/PAID' END AS status_label
FROM loans l
JOIN borrowers b    ON l.borrower_id = b.borrower_id
JOIN loan_grades g  ON l.grade_code  = g.grade_code
JOIN loan_intents i ON l.intent_code = i.intent_code;

-- 2. Summary view: groups total loans, defaults, and exposure by sector, intent, and grade
CREATE OR REPLACE VIEW vw_sector_default_summary AS
SELECT i.sector_category,
       i.intent_name,
       g.grade_code,
       COUNT(l.loan_id) AS total_loans,
       SUM(l.loan_status) AS defaulted_loans,
       ROUND((SUM(l.loan_status) / COUNT(l.loan_id)) * 100, 2) AS default_rate_pct,
       ROUND(AVG(l.loan_amount), 2) AS avg_loan_amount,
       ROUND(AVG(l.loan_percent_income), 2) AS avg_dti_ratio,
       SUM(l.loan_amount) AS total_exposure
FROM loans l
JOIN loan_intents i ON l.intent_code = i.intent_code
JOIN loan_grades g  ON l.grade_code  = g.grade_code
GROUP BY i.sector_category, i.intent_name, g.grade_code;

-- 3. Read-only view: lets us inspect audit logs safely without allowing edits or deletes
CREATE OR REPLACE VIEW vw_credit_audit_readonly AS
SELECT audit_id,
       loan_id,
       table_name,
       action_type,
       db_user,
       action_date,
       details
FROM credit_audit_log
WITH READ ONLY;
