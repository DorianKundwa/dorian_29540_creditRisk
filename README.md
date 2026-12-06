# Credit Risk Monitoring and Default Alert System (creditRisk)

- **Student Name:** Turashimye Kundwa Dorian
- **Student ID:** 29540
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha
- **GitHub Repository:** https://github.com/DorianKundwa/dorian_29540_creditRisk.git

---

## 1. Problem Statement
Many microfinance institutions, SACCOs, and local lenders still review loan applications and track borrower repayments using basic spreadsheets. When a loan officer checks a customer's annual income, past default history, and debt load manually, mistakes happen easily. Borrowers sometimes get approved for loans that take up more than half of their annual income, which makes repayment difficult and drives up Non-Performing Loans (NPLs). Keeping records in flat files also means there is no automatic database rule to stop risky loans before disbursement, and no audit log showing who modified a loan record.

## 2. Project Objectives
### Main Objective
To build an Oracle Pluggable Database (PDB) with PL/SQL that stores borrower credit records, blocks unsafe loan applications automatically, and tracks loan default risk.

### Specific Objectives
1. Clean and normalize the raw Kaggle Credit Risk CSV dataset into 5 tables in Third Normal Form (3NF) inside an Oracle Pluggable Database.
2. Write PL/SQL triggers that block new loan entries when the debt-to-income ratio exceeds 50% and record every rejected attempt in an audit table.
3. Develop PL/SQL procedures, functions, cursors, and a package to calculate borrower risk scores and review active loans.
4. Connect a Microsoft Power BI dashboard directly to the Oracle database to display default rates by loan intent, credit grade, and income level.

## 3. Data Source
- **Dataset:** Credit Risk Dataset (Kaggle – Lao Tse)
- **Link:** https://www.kaggle.com/datasets/laotse/credit-risk-dataset
- **Details:** 32,581 records across 12 columns (`person_age`, `person_income`, `person_home_ownership`, `person_emp_length`, `loan_intent`, `loan_grade`, `loan_amnt`, `loan_int_rate`, `loan_status`, `loan_percent_income`, `cb_person_default_on_file`, `cb_preson_cred_hist_length`). Shared under an open license for educational use with no personal names, national IDs, or private contact details.

## 4. Planned Tables (3NF)
1. `BORROWERS` – Holds borrower profile and credit bureau history (`borrower_id` PK, `person_age`, `person_income`, `home_ownership`, `emp_length_years`, `cred_hist_years`, `default_on_file`).
2. `LOAN_GRADES` – Lookup table for credit grades A through G (`grade_code` PK, `risk_level`, `standard_int_rate`, `max_allowed_dti`).
3. `LOANS` – Stores individual loan applications (`loan_id` PK, `borrower_id` FK, `grade_code` FK, `loan_intent`, `loan_amount`, `interest_rate`, `loan_percent_income`, `loan_status`).
4. `LOAN_RISK_REVIEWS` – Records periodic risk checks and status updates (`review_id` PK, `loan_id` FK, `calculated_risk_score`, `review_status`, `review_date`).
5. `CREDIT_AUDIT_LOG` – Tracks blocked loan insertions and user changes (`audit_id` PK, `table_name`, `action_type`, `db_user`, `action_date`, `details`).

## 5. Planned PL/SQL Features
- **Package (`pkg_credit_risk`):** Keeps the loan review procedures and borrower risk score functions organized in one place.
- **Procedure (`proc_review_loan_status`):** Updates a loan's status in `LOANS` and writes a review entry into `LOAN_RISK_REVIEWS`.
- **Function (`fn_get_borrower_risk_score`):** Takes a `borrower_id` and returns a risk score from 0 to 100 based on their debt-to-income ratio, loan grade, and prior default record.
- **Cursor (`cur_high_risk_loans`):** Loops through active loans where `loan_percent_income > 0.40` to flag them for follow-up.
- **Triggers (`trg_block_high_dti_loan` & `trg_log_loan_changes`):** A `BEFORE INSERT` trigger on `LOANS` stops a new loan if `loan_percent_income > 0.50` (over 50% of annual income) or if age/employment values are invalid, and logs the blocked attempt in `CREDIT_AUDIT_LOG`.

## 6. Innovation
- **Option:** Analytics dashboard (Power BI, Tableau)
- **Tool:** Microsoft Power BI connected directly to the Oracle database to filter default rates by loan intent (Education, Medical, Venture, Personal), compare credit grades, and view blocked loan attempts from `CREDIT_AUDIT_LOG`.

## 7. References (APA)
- Basel Committee on Banking Supervision. (2020). *Guidelines for credit risk management*. Bank for International Settlements. https://www.bis.org/
- Lao Tse. (2020). *Credit risk dataset* [Data set]. Kaggle. https://www.kaggle.com/datasets/laotse/credit-risk-dataset
- Mifos Initiative. (2024). *Mifos X open-source core banking system documentation*. https://mifos.org/
- National Bank of Rwanda. (2021). *Assessing the systemic importance of banks in Rwanda* (BNR Economic Review, Vol. 17). https://www.bnr.rw/
- Ndikubwimana, P., et al. (2023). Credit risk analysis and microfinance loan quality in Rwanda: A case study of COPEDU Ltd. *ResearchGate*. https://www.researchgate.net/publication/372428843
- Oracle Corporation. (2024). *Oracle Database PL/SQL language reference (21c)*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
- Rwanda Bankers' Association. (2024). *State of the banking industry report 2024*. https://rba.rw/

---

## Phase I - Business Process Modeling

- **Selected Business Process:** Loan Application Appraisal, Credit Risk Scoring, and Approval Process. This process models how a borrower's loan request moves from the Loan Officer to the Oracle PL/SQL database (`creditRisk`), where database triggers check the 50% debt-to-income limit (`trg_block_high_dti_loan`), stored functions calculate a 0–100 credit risk score (`fn_get_borrower_risk_score`), and high-risk loans are routed to the Credit Risk Manager for final approval or rejection.
- **Modeling Tool Used:** diagrams.net (draw.io)
- **Published Diagram Link:** [View Live Business Process Diagram (draw.io)](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=business_process_diagram.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1EyH7Ir1OMKoNtrxKRm974HiDk91yeV2u%26export%3Ddownload#%7B%22pageId%22%3A%22x5Mg_HvT1OX1keGA3UqA%22%7D)
- **Supporting Documents:**
  - [Business Process Diagram (PDF)](docs/business_process/business_process_diagram.pdf)
  - [Business Process Explanation (PDF)](docs/business_process/business_process_explanation.pdf)

---

## Phase II - Data Sourcing, Normalization and Logical Design

- **Raw Dataset (Untouched):** [`data/raw/credit_risk_dataset.csv`](data/raw/credit_risk_dataset.csv)
- **Dataset Card & Quality Audit:** [`data/dataset_card.md`](data/dataset_card.md)
- **Step-by-Step Normalization ($UNF \rightarrow 3NF$) & Field Mapping:** [`docs/design/normalization.md`](docs/design/normalization.md)
- **Logical Data Dictionary (No Physical Types):** [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md)
- **Logical ERD (Crow's Foot Notation):**

![creditRisk Logical ERD](docs/design/erd.png)

---

## Phase III - Database (PDB) Creation

- **PDB Name:** `tue_29540_dorian_creditrisk_db`
- **Group:** Group B (Tuesday - `tue`)
- **Admin User:** `dorian_admin` (`DBA` role; default tablespace `creditrisk_data`; temporary tablespace `creditrisk_temp`; unlimited quota on `creditrisk_data` and `creditrisk_idx`)
- **Tablespaces:**
  - `creditrisk_data`: 100M, `AUTOEXTEND ON NEXT 10M MAXSIZE 1G`
  - `creditrisk_idx`: 50M, `AUTOEXTEND ON NEXT 10M MAXSIZE 500M`
  - `creditrisk_temp`: 50M, `AUTOEXTEND ON NEXT 10M MAXSIZE 500M`
- **Archive Log Mode:** `ARCHIVELOG` enabled at the CDB (`XE`) level
- **EM Express / Monitoring:** `https://localhost:5540/em` (Port `5540`)
- **Setup Scripts (`database/setup/`):**
  - [`01_create_pdb.sql`](database/setup/01_create_pdb.sql)
  - [`02_create_user.sql`](database/setup/02_create_user.sql)
  - [`03_tablespaces.sql`](database/setup/03_tablespaces.sql)
  - [`04_archive_log.sql`](database/setup/04_archive_log.sql)
  - [`05_verify.sql`](database/setup/05_verify.sql)
- **Verification Evidence & Screenshots:** [`screenshots/`](screenshots/)

---

## Phase IV - Tables, Data Loading and Validation

In this phase, I turned my logical design into real Oracle tables inside `tue_29540_dorian_creditrisk_db`, cleaned the full Kaggle CSV through a staging table, and tested every constraint, index, view, and delete rule:

- **Physical ERD & Data Dictionary:**
  - Updated the ERD with Oracle data types, keys, and delete rules: [`docs/design/erd.png`](docs/design/erd.png) (source: [`docs/design/erd.drawio`](docs/design/erd.drawio))
  - Extended the data dictionary with table justifications, column descriptions, and referential action decisions (`NO ACTION`, `ON DELETE CASCADE`, `ON DELETE SET NULL`): [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md)
- **Tables, Constraints, Indexes & Views ([`database/ddl/`](database/ddl/)):**
  - [`01_create_tables.sql`](database/ddl/01_create_tables.sql) — Created 4 sequences and all 6 tables (`BORROWERS`, `LOAN_GRADES`, `LOAN_INTENTS`, `LOANS`, `LOAN_RISK_REVIEWS`, `CREDIT_AUDIT_LOG`) in `creditrisk_data`.
  - [`02_constraints.sql`](database/ddl/02_constraints.sql) — Added all 59 explicitly named constraints (`pk_`, `fk_`, `uq_`, `ck_`, `nn_`) with zero `SYS_C` names.
  - [`03_indexes.sql`](database/ddl/03_indexes.sql) — Created FK, income, composite (`loan_status`, `loan_percent_income`), and function-based indexes in `creditrisk_idx` and compared `EXPLAIN PLAN` before and after.
  - [`04_views.sql`](database/ddl/04_views.sql) — Built a reporting view, a sector/grade `GROUP BY` summary view, and a `WITH READ ONLY` audit view.
- **Staging, Data Cleaning & Loading ([`database/dml/`](database/dml/)):**
  - [`05_staging_load.sql`](database/dml/05_staging_load.sql) — Imported all `32,581` raw CSV rows as text into `stg_credit_risk_raw`.
  - [`06_clean.sql`](database/dml/06_clean.sql) — Removed `165` exact duplicates, `5` age outliers (`>100`), and `2` employment outliers (`>60` years), imputed `3,094` missing interest rates, and recalculated `657` DTI mismatches, leaving `32,409` clean rows.
  - [`07_load_tables.sql`](database/dml/07_load_tables.sql) — Loaded parent tables first (`7` grades, `6` intents, `29,024` unique borrowers), then child tables (`32,409` loans, `1,000` initial risk reviews, and `1` ETL audit entry).
- **Tests, Reconciliation & Analysis Queries ([`database/tests/`](database/tests/), [`queries/`](queries/)):**
  - [`08_constraint_tests.sql`](database/tests/08_constraint_tests.sql) — Tested bad inserts/deletes to confirm PK, `UNIQUE`, FK, `NOT NULL`, `CHECK`, and read-only view errors trigger properly.
  - [`09_cascade_tests.sql`](database/tests/09_cascade_tests.sql) — Demonstrated `NO ACTION` (`ORA-02292`), `ON DELETE CASCADE`, and `ON DELETE SET NULL` using temporary negative test IDs.
  - [`10_validation.sql`](database/tests/10_validation.sql) — Reconciled row counts, confirmed `0` orphan rows across all foreign keys, and checked all 59 constraints.
  - [`creditrisk_analysis_queries.sql`](queries/creditrisk_analysis_queries.sql) — Queried all 3 views plus multi-table `JOIN` / `GROUP BY` and subquery checks.
- **Phase IV Screenshots:** [`screenshots/phase4/`](screenshots/phase4/)

---

## Phase V - PL/SQL Development

In this phase, I moved the credit-risk business rules inside Oracle (`tue_29540_dorian_creditrisk_db`) using anchored `%TYPE` parameters, custom exceptions (`-20001` to `-20005`), `SAVEPOINT` rollbacks, bulk cursor processing, and window-function analytics:

- **PL/SQL Design & Architecture Answers:** [`plsql/README.md`](plsql/README.md)
- **Functions ([`plsql/functions/`](plsql/functions/)):**
  - [`01_fn_calc_dti_ratio.sql`](plsql/functions/01_fn_calc_dti_ratio.sql) — `DETERMINISTIC` DTI ratio calculation (`loan_amount / person_income`) with `ZERO_DIVIDE` protection.
  - [`02_fn_lookup_grade_rate.sql`](plsql/functions/02_fn_lookup_grade_rate.sql) — Looks up benchmark interest rates dynamically from `LOAN_GRADES`.
  - [`03_fn_validate_loan_dti.sql`](plsql/functions/03_fn_validate_loan_dti.sql) — Checks a proposed loan against its grade's `max_allowed_dti` policy cap.
  - [`04_fn_get_borrower_risk_score.sql`](plsql/functions/04_fn_get_borrower_risk_score.sql) — Calculates a `0–100` credit risk score from DTI, grade, prior default, and sector priority.
- **Procedures ([`plsql/procedures/`](plsql/procedures/)):**
  - [`01_proc_register_loan.sql`](plsql/procedures/01_proc_register_loan.sql) — Validates and inserts a new loan, initial risk review, and audit entry using `SAVEPOINT`.
  - [`02_proc_review_loan_status.sql`](plsql/procedures/02_proc_review_loan_status.sql) — Updates loan status (`IN OUT`), recalculates risk score, and logs the review and audit trail.
  - [`03_proc_adjust_borrower_income.sql`](plsql/procedures/03_proc_adjust_borrower_income.sql) — Updates borrower income (`IN OUT` rounded) and recalculates DTI across their loans.
  - [`04_proc_batch_flag_high_risk.sql`](plsql/procedures/04_proc_batch_flag_high_risk.sql) — Uses an explicit parameterized cursor (`cur_high_risk_loans`) with `BULK COLLECT` and `FORALL SAVE EXCEPTIONS`.
- **Package ([`plsql/packages/`](plsql/packages/)):**
  - [`01_pkg_credit_risk_spec.sql`](plsql/packages/01_pkg_credit_risk_spec.sql) — Public `pkg_credit_risk` interface (`AUTHID DEFINER`) with shared constants and named exceptions.
  - [`02_pkg_credit_risk_body.sql`](plsql/packages/02_pkg_credit_risk_body.sql) — Full implementation plus 2 private helpers (`priv_write_audit_log`, `priv_get_grade_penalty`).
- **Window-Function Analytics ([`plsql/analytics/`](plsql/analytics/)):**
  - [`01_window_functions.sql`](plsql/analytics/01_window_functions.sql) — 4 analytical queries (`ROW_NUMBER`/`DENSE_RANK`, `AVG OVER`, `NTILE` + `LAG`/`LEAD`, and `SUM OVER`).
- **Tests & Recorded Results ([`tests/`](tests/)):**
  - [`01_verify_compilation.sql`](tests/01_verify_compilation.sql), [`02_test_functions.sql`](tests/02_test_functions.sql), [`03_test_procedures_and_pkg.sql`](tests/03_test_procedures_and_pkg.sql), [`04_test_transaction_rollback.sql`](tests/04_test_transaction_rollback.sql), and [`test_results.md`](tests/test_results.md) (`21/21` test cases passed).
- **Phase V Screenshots:** [`screenshots/phase5/`](screenshots/phase5/)

---

## Phase VI - Advanced Programming and Auditing

In this phase, I added database-level security controls, autonomous auditing, role-based access control, SQL injection defense, and SQL Trace / TKPROF performance tuning inside `tue_29540_dorian_creditrisk_db`:

- **Triggers, Security Context &amp; RBAC ([`plsql/triggers/`](plsql/triggers/)):**
  - [`01_holidays_and_audit_tables.sql`](plsql/triggers/01_holidays_and_audit_tables.sql) — Created `HOLIDAYS`, `SECURITY_AUDIT_LOG`, indexes, and the `PRAGMA AUTONOMOUS_TRANSACTION` logger `proc_log_security_audit`.
  - [`02_date_rule_function_and_ctx.sql`](plsql/triggers/02_date_rule_function_and_ctx.sql) — Built `pkg_security_ctx` (session-level test date override) and `fn_check_dml_restriction` (weekday + `ADD_MONTHS` upcoming-month holiday window).
  - [`03_simple_triggers.sql`](plsql/triggers/03_simple_triggers.sql) — Statement-level triggers `trg_restrict_borrowers_dml` and `trg_restrict_reviews_dml` on `BORROWERS` and `LOAN_RISK_REVIEWS`.
  - [`04_compound_trigger_loans.sql`](plsql/triggers/04_compound_trigger_loans.sql) — Compound trigger `trg_loans_security_compound` on `LOANS` (`BEFORE STATEMENT`, `BEFORE EACH ROW`, `AFTER EACH ROW`, `AFTER STATEMENT`).
  - [`05_security_roles_and_sqli.sql`](plsql/triggers/05_security_roles_and_sqli.sql) — Least-privilege roles (`role_loan_officer`, `role_risk_auditor`), users (`loan_clerk_user`, `auditor_user`), and `proc_safe_search_loans` (regex allow-list + bind variables).
  - [`06_phase6_all_tests.sql`](plsql/triggers/06_phase6_all_tests.sql) — End-to-end verification of weekday blocks, weekend inserts, holiday blocks, and SQL injection rejection (`ORA-20105`).
- **Audit Monitoring Queries:** [`queries/audit_log_queries.sql`](queries/audit_log_queries.sql)
- **SQL Trace &amp; TKPROF Comparison ([`trace/`](trace/)):**
  - [`tx1_trace_script.sql`](trace/tx1_trace_script.sql) &amp; [`tx1_tkprof.txt`](trace/tx1_tkprof.txt) — Row-by-row lookup + `FULL(l)` scan (`438` inner executes, `1,143` recursive logical reads).
  - [`tx2_trace_script.sql`](trace/tx2_trace_script.sql) &amp; [`tx2_tkprof.txt`](trace/tx2_tkprof.txt) — Indexed `JOIN` + `BULK COLLECT` via `IDX_LOANS_STATUS_DTI` (`1` parse / `1` execute / `1` fetch, `342` recursive logical reads).
- **Phase VI Report:** [`docs/phase6_report.pdf`](docs/phase6_report.pdf)
- **Phase VI Screenshots:** [`screenshots/phase6/`](screenshots/phase6/)





