/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : bi_views_setup.sql - Read-only Power BI views for auditor_user
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- Dedicated BI view summarizing risk scores and review decisions
CREATE OR REPLACE VIEW vw_bi_risk_reviews AS
SELECT
    r.review_id,
    r.loan_id,
    l.grade_code,
    i.intent_name,
    i.sector_category,
    l.loan_amount,
    l.loan_percent_income,
    l.loan_status,
    r.calculated_risk_score,
    r.review_status,
    r.reviewer_role,
    r.review_date
FROM loan_risk_reviews r
JOIN loans l ON r.loan_id = l.loan_id
JOIN loan_intents i ON l.intent_code = i.intent_code
WITH READ ONLY;

-- Dedicated BI view summarizing ALLOWED vs. DENIED security events
CREATE OR REPLACE VIEW vw_bi_security_summary AS
SELECT
    audit_id,
    db_user,
    TRUNC(event_time) AS event_day,
    event_time,
    table_name,
    operation_type,
    result_status,
    reason_details
FROM security_audit_log
WITH READ ONLY;

-- Grant strictly SELECT privileges to role_risk_auditor (used by Power BI)
GRANT SELECT ON dorian_admin.vw_bi_risk_reviews TO role_risk_auditor;
GRANT SELECT ON dorian_admin.vw_bi_security_summary TO role_risk_auditor;
