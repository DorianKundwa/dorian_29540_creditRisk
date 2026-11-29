/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_create_tables.sql - Create sequences and 3NF tables in creditrisk_data
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- Sequences to generate ID numbers automatically for our main tables
CREATE SEQUENCE seq_borrowers START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_loans     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_reviews   START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_audit_log START WITH 1 INCREMENT BY 1 NOCACHE;

-- 1. Parent table: BORROWERS (holds applicant profiles and credit history)
CREATE TABLE borrowers (
    borrower_id      NUMBER(10)   DEFAULT seq_borrowers.NEXTVAL,
    person_age       NUMBER(3),
    person_income    NUMBER(12,2),
    home_ownership   VARCHAR2(20),
    emp_length_years NUMBER(4,1),
    cred_hist_years  NUMBER(3),
    default_on_file  CHAR(1)      DEFAULT 'N',
    created_at       DATE         DEFAULT SYSDATE
) TABLESPACE creditrisk_data;

-- 2. Parent table: LOAN_GRADES (lookup table for credit grades A to G)
CREATE TABLE loan_grades (
    grade_code        CHAR(1),
    risk_level        VARCHAR2(30),
    standard_int_rate NUMBER(5,2),
    max_allowed_dti   NUMBER(4,2)
) TABLESPACE creditrisk_data;

-- 3. Parent table: LOAN_INTENTS (lookup table for loan purposes and sectors)
CREATE TABLE loan_intents (
    intent_code          VARCHAR2(10),
    intent_name          VARCHAR2(30),
    sector_category      VARCHAR2(40),
    priority_review_flag CHAR(1) DEFAULT 'N'
) TABLESPACE creditrisk_data;

-- 4. Child table: LOANS (stores individual loan contracts)
CREATE TABLE loans (
    loan_id             NUMBER(10)   DEFAULT seq_loans.NEXTVAL,
    borrower_id         NUMBER(10),
    grade_code          CHAR(1),
    intent_code         VARCHAR2(10),
    loan_amount         NUMBER(12,2),
    interest_rate       NUMBER(5,2),
    loan_percent_income NUMBER(5,2),
    loan_status         NUMBER(1)    DEFAULT 0,
    application_date    DATE         DEFAULT SYSDATE
) TABLESPACE creditrisk_data;

-- 5. Child table: LOAN_RISK_REVIEWS (tracks periodic risk scores and reviews)
CREATE TABLE loan_risk_reviews (
    review_id             NUMBER(10)   DEFAULT seq_reviews.NEXTVAL,
    loan_id               NUMBER(10),
    calculated_risk_score NUMBER(3),
    review_status         VARCHAR2(25),
    reviewer_role         VARCHAR2(25) DEFAULT 'SYSTEM_PLSQL',
    review_date           DATE         DEFAULT SYSDATE
) TABLESPACE creditrisk_data;

-- 6. Audit table: CREDIT_AUDIT_LOG (records blocked inserts and table changes)
CREATE TABLE credit_audit_log (
    audit_id    NUMBER(10)    DEFAULT seq_audit_log.NEXTVAL,
    loan_id     NUMBER(10),
    table_name  VARCHAR2(30),
    action_type VARCHAR2(25),
    db_user     VARCHAR2(30)  DEFAULT USER,
    action_date TIMESTAMP     DEFAULT SYSTIMESTAMP,
    details     VARCHAR2(300)
) TABLESPACE creditrisk_data;

-- Confirm all 6 tables were created inside CREDITRISK_DATA
SELECT table_name, tablespace_name FROM user_tables
WHERE table_name IN ('BORROWERS','LOAN_GRADES','LOAN_INTENTS','LOANS','LOAN_RISK_REVIEWS','CREDIT_AUDIT_LOG')
ORDER BY table_name;
