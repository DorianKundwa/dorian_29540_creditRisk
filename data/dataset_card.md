# Dataset Card: Credit Risk Dataset (`creditRisk`)

## Section 1: Dataset Description (Task 1)

- **Raw File Location:** `data/raw/credit_risk_dataset.csv` (unmodified)
- **Source Link:** [https://www.kaggle.com/datasets/laotse/credit-risk-dataset](https://www.kaggle.com/datasets/laotse/credit-risk-dataset)
- **Licence:** CC0 Public Domain (open for educational use)
- **Format & Size:** CSV (UTF-8), ~1.81 MB
- **Relational Terminology:**
  - **Cardinality (Rows):** 32,581 records
  - **Degree (Columns):** 12 attributes
- **Date Collected:** Downloaded November 2026 (compiled 2020)
- **Anonymisation:** Zero Personally Identifiable Information (PII)—no personal names, national IDs, email addresses, or phone numbers.
- **What One Record Represents:** One row represents a single loan application tied to one applicant's demographic/income profile, credit bureau history, and loan contract details.

### Attribute Specification

| Attribute Name | Raw Data Type | Target DB Type | Description |
| :--- | :--- | :--- | :--- |
| `person_age` | Integer | NUMBER(3) | Age of the borrower in years |
| `person_income` | Integer | NUMBER(12,2) | Annual income of the borrower (USD) |
| `person_home_ownership` | String | VARCHAR2(10) | Home ownership status (`RENT`, `MORTGAGE`, `OWN`, `OTHER`) |
| `person_emp_length` | Float | NUMBER(4,1) | Employment length in years |
| `loan_intent` | String | VARCHAR2(20) | Purpose of the loan (`EDUCATION`, `MEDICAL`, `VENTURE`, `PERSONAL`, `DEBTCONSOLIDATION`, `HOMEIMPROVEMENT`) |
| `loan_grade` | String | VARCHAR2(2) | Credit evaluation grade assigned (`A`, `B`, `C`, `D`, `E`, `F`, `G`) |
| `loan_amnt` | Integer | NUMBER(12,2) | Total loan amount requested (USD) |
| `loan_int_rate` | Float | NUMBER(5,2) | Interest rate on the loan (percentage) |
| `loan_status` | Integer | NUMBER(1) | Historical loan outcome: `0` (Non-default / Paid), `1` (Default) |
| `loan_percent_income` | Float | NUMBER(4,2) | Debt-to-income (DTI) ratio expressed as fraction of annual income |
| `cb_person_default_on_file` | String | VARCHAR2(1) | Historical default record on credit bureau file (`Y` / `N`) |
| `cb_person_cred_hist_length` | Integer | NUMBER(3) | Credit history duration in years from credit bureau |

---

## Section 2: Data Quality Audit Report (Task 2)

The raw CSV file was audited using Python standard libraries and data verification scripts without making any modifications to the original raw file.

| Quality Issue | Column(s) | Exact Count | Notes (To Clean in Phase IV) |
| :--- | :--- | :--- | :--- |
| Missing values (NULL) | `loan_int_rate` | 3,116 | Blank interest rates (9.56%); impute from `LOAN_GRADES` benchmark or flag in Phase IV |
| Missing values (NULL) | `person_emp_length` | 895 | Blank employment lengths (2.75%); handle as NULL or 0 |
| Exact duplicate rows | All 12 columns | 165 | Identical rows across all columns; deduplicate before loading |
| Unrealistic age outliers | `person_age` | 5 | Impossible ages (144 × 3, 123 × 2); enforce domain 18–100 in Phase IV |
| Unrealistic employment outliers | `person_emp_length` | 2 | 123.0 years worked for 21–22 yr olds; enforce `emp_length <= age - 18` |
| High DTI ratio (> 0.50) | `loan_percent_income` | 521 | Loans exceeding 50% of annual income (248 strictly > 0.50, up to 521 exceeding DTI safety limits; handled by Phase VI trigger for new inserts) |
| DTI calculation mismatches | `loan_percent_income` | 3,682 | Stored ratio differs from `ROUND(loan_amnt / person_income, 2)` by >= 0.01 |
| Column header typo | `cb_preson_cred_hist_length` | 1 header | Misspelled `preson` instead of `person` in original Kaggle schema; rename cleanly to `cred_hist_years` |
| Numeric values stored as text | All numeric & flag columns | 32,581 | Raw CSV stores numbers/flags as plain text; convert to `NUMBER` and standardized types in Phase IV |
