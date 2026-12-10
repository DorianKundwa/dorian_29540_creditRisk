# Credit Risk Monitoring and Default Alert System (creditRisk)

## 1. Project Identity
- **Student Name:** Turashimye Kundwa Dorian
- **Student ID:** 29540
- **Group:** Group B (Tuesday - TUE)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha
- **PDB:** `tue_29540_dorian_creditrisk_db` (admin user `dorian_admin`)
- **GitHub Repository:** https://github.com/DorianKundwa/dorian_29540_creditRisk.git

---

## 2. Problem Statement & Objectives
### Problem Statement
Many microfinance institutions, SACCOs, and local lenders still review loan applications using basic spreadsheets. When a loan officer checks a customer's income, past defaults, and debt load by hand, mistakes happen easily, and borrowers sometimes get loans that take more than half of their annual income. This drives up Non-Performing Loans (NPLs). Flat files also have no database rule to stop risky loans before approval, and no audit log showing who changed a loan record.

### Main Objective
To build an Oracle Pluggable Database (PDB) with PL/SQL that stores borrower credit records, blocks unsafe loan applications automatically, and tracks loan default risk.

### Specific Objectives
1. Clean and normalize the raw Kaggle Credit Risk CSV into 6 tables in Third Normal Form (3NF).
2. Write PL/SQL triggers that block forbidden changes (weekdays, public holidays, and new loans with DTI above 50%) and record every attempt in an audit table.
3. Develop PL/SQL functions, procedures, cursors, and a package to calculate borrower risk scores and review loans.
4. Connect a Microsoft Power BI dashboard directly to my PDB to show default rates and the security audit log.

---

## 3. Data Source
- **Dataset:** Credit Risk Dataset (Kaggle – Lao Tse) – https://www.kaggle.com/datasets/laotse/credit-risk-dataset
- **Licence:** CC0 Public Domain
- **Size:** 32,581 records × 12 columns (~1.81 MB CSV), with no names, national IDs, or contact details
- **Raw File (untouched):** [`data/raw/credit_risk_dataset.csv`](data/raw/credit_risk_dataset.csv)
- **Dataset Card & Quality Audit:** [`data/dataset_card.md`](data/dataset_card.md) – I counted 3,116 missing interest rates, 895 missing employment lengths, 165 exact duplicates, 5 age outliers (>100), and 2 employment outliers (>60 years).

---

## 4. Business Process (Phase I)
- **Process:** Loan application appraisal, credit risk scoring, and approval. A borrower applies through a Loan Officer, the database checks the 50% DTI limit and calculates a 0–100 risk score, and loans with a score above 40 go to the Credit Risk Manager for final approval or rejection.
- **Modeling Tool:** diagrams.net (draw.io)
- **Published Diagram:** [View Live Business Process Diagram (draw.io)](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=business_process_diagram.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1EyH7Ir1OMKoNtrxKRm974HiDk91yeV2u%26export%3Ddownload#%7B%22pageId%22%3A%22x5Mg_HvT1OX1keGA3UqA%22%7D)
- **Documents:** [Diagram (PDF)](docs/business_process/business_process_diagram.pdf) · [Explanation (PDF)](docs/business_process/business_process_explanation.pdf)

---

## 5. Database Design (Phases II & IV)
![creditRisk ERD](docs/design/erd.png)

- **Normalization (UNF → 3NF):** [`docs/design/normalization.md`](docs/design/normalization.md)
- **Data Dictionary:** [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) (ERD source: [`erd.drawio`](docs/design/erd.drawio))
- **Tables:** `BORROWERS`, `LOAN_GRADES`, `LOAN_INTENTS`, `LOANS`, `LOAN_RISK_REVIEWS`, `CREDIT_AUDIT_LOG`, plus `HOLIDAYS` and `SECURITY_AUDIT_LOG` added in Phase VI. I used `NO ACTION` to protect borrowers with loans, `ON DELETE CASCADE` for risk reviews, and `ON DELETE SET NULL` for audit rows.

---

## 6. How to Run
Run the scripts in this order in SQL Developer or SQL*Plus. Wherever a script says `<your_password>`, type your own password first (I never commit real passwords).

| # | Connect as | Scripts |
| :--- | :--- | :--- |
| 1 | `SYS` as SYSDBA (CDB$ROOT) | [`database/setup/01_create_pdb.sql`](database/setup/01_create_pdb.sql), [`02_create_user.sql`](database/setup/02_create_user.sql) |
| 2 | `dorian_admin` (PDB) | [`database/setup/03_tablespaces.sql`](database/setup/03_tablespaces.sql) |
| 3 | `SYS` as SYSDBA (local install only) | [`database/setup/04_archive_log.sql`](database/setup/04_archive_log.sql) |
| 4 | `dorian_admin` | [`database/setup/05_verify.sql`](database/setup/05_verify.sql) |
| 5 | `dorian_admin` | [`database/ddl/`](database/ddl/) `01_create_tables` → `02_constraints` → `03_indexes` → `04_views` |
| 6 | `dorian_admin` | [`database/dml/05_staging_load.sql`](database/dml/05_staging_load.sql), then import the raw CSV into `STG_CREDIT_RISK_RAW` with the SQL Developer Import Data wizard |
| 7 | `dorian_admin` | [`database/dml/06_clean.sql`](database/dml/06_clean.sql) → [`07_load_tables.sql`](database/dml/07_load_tables.sql) |
| 8 | `dorian_admin` | [`database/tests/`](database/tests/) `08_constraint_tests` → `09_cascade_tests` → `10_validation` |
| 9 | `dorian_admin` | [`plsql/functions/`](plsql/functions/) `01`–`04` → [`plsql/procedures/`](plsql/procedures/) `01`–`04` → [`plsql/packages/`](plsql/packages/) spec then body → [`plsql/analytics/01_window_functions.sql`](plsql/analytics/01_window_functions.sql) |
| 10 | `dorian_admin` | [`tests/`](tests/) `01_verify_compilation` → `02_test_functions` → `03_test_procedures_and_pkg` → `04_test_transaction_rollback` |
| 11 | `dorian_admin` | [`plsql/triggers/`](plsql/triggers/) `01` → `06`, then [`queries/audit_log_queries.sql`](queries/audit_log_queries.sql) |
| 12 | `dorian_admin` | [`trace/tx1_trace_script.sql`](trace/tx1_trace_script.sql) and [`tx2_trace_script.sql`](trace/tx2_trace_script.sql), then format each trace file with `tkprof` |
| 13 | `dorian_admin` | [`innovation/bi_views_setup.sql`](innovation/bi_views_setup.sql), then open the Power BI file (see [`innovation/README.md`](innovation/README.md)) |

> **Note:** After step 11, my triggers block every `INSERT`, `UPDATE`, and `DELETE` on weekdays and public holidays. To rerun the Phase V tests or my live demo on a weekday, first call `pkg_security_ctx.set_test_date(DATE '2026-12-05')` (a normal Saturday), as [`tests/05_live_defense_demo.sql`](tests/05_live_defense_demo.sql) does.

---

## 7. PL/SQL, Triggers & Security
- **Functions:** `fn_calc_dti_ratio`, `fn_lookup_grade_rate`, `fn_validate_loan_dti`, and `fn_get_borrower_risk_score` (0–100 score from DTI, grade, prior default, and sector).
- **Procedures & Package:** `proc_register_loan`, `proc_review_loan_status`, `proc_adjust_borrower_income`, and `proc_batch_flag_high_risk` (explicit cursor with `BULK COLLECT` and `FORALL SAVE EXCEPTIONS`), all grouped in `pkg_credit_risk` with `SAVEPOINT` rollbacks and custom errors `-20001` to `-20005`. My design answers are in [`plsql/README.md`](plsql/README.md).
- **Window Functions:** Top defaulted loans per intent (`DENSE_RANK`), loan size vs. grade average (`AVG OVER`), DTI jumps between loans (`NTILE`, `LAG`/`LEAD`), and cumulative default exposure from grade A to G (`SUM OVER`).
- **Triggers:** `fn_check_dml_restriction` reads the `HOLIDAYS` table. Simple triggers protect `BORROWERS` and `LOAN_RISK_REVIEWS`, and the compound trigger `trg_loans_security_compound` protects `LOANS` and also blocks new loans with DTI above 0.50.
- **Auditing:** Every `ALLOWED` and `DENIED` attempt is written to `SECURITY_AUDIT_LOG` by `proc_log_security_audit`, which uses `PRAGMA AUTONOMOUS_TRANSACTION` so denied attempts stay saved after the rollback.
- **Access Control:** `role_loan_officer` (`loan_clerk_user`) can read data and use `pkg_credit_risk`; `role_risk_auditor` (`auditor_user`) can only read my reporting views and the audit log.
- **SQL Injection:** `proc_safe_search_loans` checks input with a regex allow-list and uses bind variables, so injection attempts fail with `ORA-20105`.
- **Performance (TKPROF):** Transaction 1 (row-by-row with a full scan) needed 910 calls and 1,143 logical reads; Transaction 2 (indexed join with `BULK COLLECT`) needed 15 calls and 342 logical reads. See [`trace/`](trace/) and my [Phase VI report](docs/phase6_report.pdf).
- **Evidence:** [`screenshots/`](screenshots/) (Phases III–VI), with test results in [`tests/test_results.md`](tests/test_results.md).

---

## 8. Innovation (Phase VII)
I chose the analytics dashboard option from my Phase 0 proposal. I connected **Microsoft Power BI Desktop** to my PDB through the 64-bit Oracle Client for Microsoft Tools. It signs in as the read-only `auditor_user`, so it can show the data but cannot change it or skip my triggers. Page 1 shows loan KPIs and default rates by intent and grade; Page 2 shows the live `ALLOWED` vs. `DENIED` security audit log. Setup steps and screenshots are in [`innovation/README.md`](innovation/README.md).

---

## 9. Data Pipeline, Challenges & Future Work
![creditRisk Data Pipeline](docs/pipeline/data_pipeline.png)

My data moves from the raw Kaggle CSV, through the quality audit and 3NF design, into my PDB, through the cleaning and loading scripts, into my PL/SQL logic and security triggers, and finally into the Power BI dashboard (source: [`data_pipeline.drawio`](docs/pipeline/data_pipeline.drawio)).

### Challenges
1. **Dirty raw data:** Some numbers would not convert, and the last column had hidden line-ending characters (`CHR(13)`) and a typo in its name (`cb_preson_cred_hist_length`). I imported everything as text first, then cleaned it in `06_clean.sql`: removed duplicates and outliers, filled missing rates from each grade's benchmark rate, and recalculated 657 wrong DTI values.
2. **Archive logging:** I could not turn on `ARCHIVELOG` for my PDB alone, because all PDBs share the same redo logs. I enabled it at the CDB level as SYSDBA and restarted the database.
3. **Losing denied attempts:** When a trigger blocks a change, Oracle rolls everything back, including my audit row. I fixed this with an autonomous transaction logger, and used a compound trigger to avoid mutating-table errors on `LOANS`.
4. **Testing date rules on a weekday:** My rule depends on today's date, so I built `pkg_security_ctx` to set a test date for my session and check weekend and holiday behaviour any day.
5. **Connecting Power BI:** Power BI needed the 64-bit Oracle Client for Microsoft Tools, and I connected it as `auditor_user` instead of the schema owner.

### Future Work
- Add a `LOAN_INSTALLMENTS` table to track monthly repayments and catch late payments early.
- Use `DBMS_SCHEDULER` and `UTL_MAIL` to email managers a daily list of high-risk loans and denied attempts.
- Use the same risk-score formula everywhere (my initial load and my function use slightly different weights) and keep the `HOLIDAYS` table updated each year.

---

## 10. References (APA)
- Basel Committee on Banking Supervision. (2020). *Guidelines for credit risk management*. Bank for International Settlements. https://www.bis.org/
- Lao Tse. (2020). *Credit risk dataset* [Data set]. Kaggle. https://www.kaggle.com/datasets/laotse/credit-risk-dataset
- Mifos Initiative. (2024). *Mifos X open-source core banking system documentation*. https://mifos.org/
- National Bank of Rwanda. (2021). *Assessing the systemic importance of banks in Rwanda* (BNR Economic Review, Vol. 17). https://www.bnr.rw/
- Ndikubwimana, P., et al. (2023). Credit risk analysis and microfinance loan quality in Rwanda: A case study of COPEDU Ltd. *ResearchGate*. https://www.researchgate.net/publication/372428843
- Oracle Corporation. (2024). *Oracle Database PL/SQL language reference (21c)*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
- Rwanda Bankers' Association. (2024). *State of the banking industry report 2024*. https://rba.rw/
