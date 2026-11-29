/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 05_staging_load.sql - Create all-text staging table for raw Kaggle CSV
=====================================================================
*/

-- Staging table with text columns so every raw CSV row imports without type errors
CREATE TABLE stg_credit_risk_raw (
    person_age                 VARCHAR2(50),
    person_income              VARCHAR2(50),
    person_home_ownership      VARCHAR2(50),
    person_emp_length          VARCHAR2(50),
    loan_intent                VARCHAR2(50),
    loan_grade                 VARCHAR2(50),
    loan_amnt                  VARCHAR2(50),
    loan_int_rate              VARCHAR2(50),
    loan_status                VARCHAR2(50),
    loan_percent_income        VARCHAR2(50),
    cb_person_default_on_file  VARCHAR2(50),
    cb_preson_cred_hist_length VARCHAR2(50)
) TABLESPACE creditrisk_data;

-- Loaded data/raw/credit_risk_dataset.csv into this table via SQL Developer Import Data Wizard

-- Verify all 32,581 raw rows imported successfully
SELECT COUNT(*) AS raw_staging_row_count FROM stg_credit_risk_raw;
