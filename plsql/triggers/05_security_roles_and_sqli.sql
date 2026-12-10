/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 05_security_roles_and_sqli.sql - RBAC roles, users & SQL injection defense
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- Part A: Least-privilege roles and test users

-- 1. Create roles
CREATE ROLE role_loan_officer;
CREATE ROLE role_risk_auditor;

-- Loan officer can read data, insert/update loans, and run pkg_credit_risk (no delete on audit or holidays)
GRANT CREATE SESSION TO role_loan_officer;
GRANT SELECT ON dorian_admin.borrowers TO role_loan_officer;
GRANT SELECT ON dorian_admin.loan_grades TO role_loan_officer;
GRANT SELECT ON dorian_admin.loan_intents TO role_loan_officer;
GRANT SELECT, INSERT, UPDATE ON dorian_admin.loans TO role_loan_officer;
GRANT EXECUTE ON dorian_admin.pkg_credit_risk TO role_loan_officer;

-- Risk auditor gets strictly read-only access to reporting views and audit logs
GRANT CREATE SESSION TO role_risk_auditor;
GRANT SELECT ON dorian_admin.vw_loan_portfolio_report  TO role_risk_auditor;
GRANT SELECT ON dorian_admin.vw_sector_default_summary TO role_risk_auditor;
GRANT SELECT ON dorian_admin.vw_credit_audit_readonly  TO role_risk_auditor;
GRANT SELECT ON dorian_admin.security_audit_log        TO role_risk_auditor;

-- 2. Create test users
-- Replace each <..._password> with your own password before running (I never commit real passwords to GitHub)
CREATE USER loan_clerk_user IDENTIFIED BY <loan_clerk_password>
    DEFAULT TABLESPACE creditrisk_data
    TEMPORARY TABLESPACE creditrisk_temp
    QUOTA 10M ON creditrisk_data;

CREATE USER auditor_user IDENTIFIED BY <auditor_password>
    DEFAULT TABLESPACE creditrisk_data
    TEMPORARY TABLESPACE creditrisk_temp
    QUOTA 0 ON creditrisk_data;

GRANT role_loan_officer TO loan_clerk_user;
GRANT role_risk_auditor TO auditor_user;

-- Verify assigned roles
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee IN ('LOAN_CLERK_USER', 'AUDITOR_USER')
ORDER BY grantee;

-- Part B: SQL injection prevention

-- Uses strict regex input validation plus bind variables (:b_intent, :b_grade)
CREATE OR REPLACE PROCEDURE proc_safe_search_loans (
    p_intent_name IN  VARCHAR2,
    p_grade_code  IN  VARCHAR2,
    p_match_count OUT NUMBER
)
IS
    v_sql          VARCHAR2(500);
    v_clean_intent VARCHAR2(30);
    v_clean_grade  VARCHAR2(5);
    e_sqli_attempt EXCEPTION;
BEGIN
    -- Layer 1: Block any input containing quotes, spaces, semicolons, or invalid characters
    IF p_intent_name IS NULL OR p_grade_code IS NULL OR
       NOT REGEXP_LIKE(TRIM(p_intent_name), '^[A-Za-z_]+$') OR
       NOT REGEXP_LIKE(TRIM(p_grade_code),  '^[A-Ga-g]$') THEN
        RAISE e_sqli_attempt;
    END IF;

    v_clean_intent := UPPER(TRIM(p_intent_name));
    v_clean_grade  := UPPER(TRIM(p_grade_code));

    -- Layer 2: Parameterized dynamic SQL with bind variables so input is never treated as SQL code
    v_sql := 'SELECT COUNT(*) ' ||
             'FROM loans l JOIN loan_intents i ON l.intent_code = i.intent_code ' ||
             'WHERE i.intent_name = :b_intent AND l.grade_code = :b_grade';

    EXECUTE IMMEDIATE v_sql INTO p_match_count USING v_clean_intent, v_clean_grade;

EXCEPTION
    WHEN e_sqli_attempt THEN
        p_match_count := 0;
        proc_log_security_audit(
            'LOANS', 'INSERT', 'DENIED', 'SQLI_BLOCK',
            'Blocked suspected SQL injection input: intent=[' || SUBSTR(p_intent_name, 1, 80) || '], grade=[' || SUBSTR(p_grade_code, 1, 20) || ']'
        );
        RAISE_APPLICATION_ERROR(-20105, 'Security Alert: Invalid characters detected in search parameter. Request blocked.');
END proc_safe_search_loans;
/
SHOW ERRORS PROCEDURE proc_safe_search_loans;
