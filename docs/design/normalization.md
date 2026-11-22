# Database Normalization – creditRisk

- **Student:** Turashimye Kundwa Dorian (ID: 29540)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha

---

## Section 1: Entity Identification & Anomaly Prevention

When I first opened the Kaggle dataset, all 32,581 records were stored in a single flat CSV file. While having everything in one table is easy to browse, I realized it causes three major database anomalies that would break the system in production:

### 1. Database Anomalies in a Flat Table
- **Insertion Anomaly:** In a flat table, I cannot register a new credit grade (`LOAN_GRADES`) or loan category (`LOAN_INTENTS`) without inserting a fake loan row with NULL values. For example, if the bank creates a new Grade `H`, I would be forced to create a dummy borrower just to store the grade policy.
- **Update Anomaly:** If a borrower's income changes or a credit grade's standard interest rate changes, I would have to update dozens of repeated rows; missing even one creates conflicting data in the database.
- **Deletion Anomaly:** If a borrower's only loan record is deleted from a flat table, their entire credit bureau profile (`default_on_file`, `cred_hist_years`) is wiped out with it, losing all history on that customer.

---

### 2. The 6 Normalized 3NF Entities I Designed

To fix these anomalies, I broke the flat structure down into 6 clean, related tables in Third Normal Form (3NF):

1. **`BORROWERS` (Parent table):** Holds unique borrower profiles and credit bureau records (`borrower_id` PK, `person_age`, `person_income`, `home_ownership`, `emp_length_years`, `cred_hist_years`, `default_on_file`).
2. **`LOAN_GRADES` (Parent lookup table):** Stores credit grades A through G along with risk categories, standard interest rates, and maximum allowed DTI ratios (`grade_code` PK, `risk_level`, `standard_int_rate`, `max_allowed_dti`).
3. **`LOAN_INTENTS` (Parent lookup table):** Classifies loan purposes and maps them to their economic sectors (`intent_code` PK, `intent_name`, `sector_category`).
4. **`LOANS` (Child transactional table):** Stores individual loan applications, connecting each loan to the borrower, grade, and intent via foreign keys (`loan_id` PK, `borrower_id` FK, `grade_code` FK, `intent_code` FK, `loan_amount`, `interest_rate`, `loan_percent_income`, `loan_status`).
5. **`LOAN_RISK_REVIEWS` (Child table):** Records periodic PL/SQL risk calculations, review decisions, and notes for each loan (`review_id` PK, `loan_id` FK, `calculated_risk_score`, `review_status`, `review_date`, `reviewed_by`).
6. **`CREDIT_AUDIT_LOG` (Audit child table):** Captures blocked high-DTI loan applications stopped by triggers and logs administrative DML actions (`audit_id` PK, `table_name`, `action_type`, `db_user`, `action_date`, `record_id`, `details`).

---

## Section 2: Step-by-Step Normalization ($UNF \rightarrow 1NF \rightarrow 2NF \rightarrow 3NF$)

Here is how I walked through each normal form step-by-step using real sample rows from the raw dataset.

---

### A. Unnormalized Form (UNF)

I started by grouping loan requests under their respective borrowers. This immediately showed me the repeating group problem: a single customer can have a list of multiple loan applications stored inside one record.

| borrower_id | person_age | person_income | home_ownership | emp_length | default_on_file | cred_hist | loan_applications_list (Repeating Group) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `BRW-101` | 22 | 59,000 | RENT | 12.0 | Y | 3 | `[(LN-1001, PERSONAL, D, 35000, 16.02%, 0.59, 1)]` |
| `BRW-102` | 21 | 9,600 | OWN | 5.0 | N | 2 | `[(LN-1002, EDUCATION, B, 1000, 11.14%, 0.10, 0), (LN-1003, VENTURE, A, 1600, 7.90%, 0.17, 0)]` |
| `BRW-103` | 25 | 9,600 | MORTGAGE | 1.0 | N | 3 | `[(LN-1004, MEDICAL, C, 5500, 12.87%, 0.57, 1)]` |
| `BRW-104` | 23 | 65,500 | RENT | 4.0 | N | 2 | `[(LN-1005, MEDICAL, C, 35000, 15.23%, 0.53, 1)]` |

*What I saw here:* Borrower `BRW-102` holds two loans inside a list in one cell, which directly violates First Normal Form.

---

### B. First Normal Form (1NF)

> **Rule:** We remove the repeating group of multiple loans per borrower by giving each loan its own row so every cell holds a single atomic value under the composite primary key (`borrower_id`, `loan_id`).

#### How I verified the 4 Rules of 1NF:
1. **Atomic values:** I flattened the nested list so each cell holds only one scalar value.
2. **Consistent data types:** Each column contains values of the same type.
3. **Unique column names:** Every column has its own distinct name.
4. **Order independence:** The order of the rows and columns does not affect the data.

#### Table: `FLAT_LOANS_1NF`
*Composite Primary Key:* (`borrower_id`, `loan_id`)

| borrower_id (PK) | loan_id (PK) | person_age | person_income | home_ownership | emp_length | default_on_file | cred_hist | loan_intent | loan_grade | loan_amnt | loan_int_rate | loan_dti | loan_status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `BRW-101` | `LN-1001` | 22 | 59,000 | RENT | 12.0 | Y | 3 | PERSONAL | D | 35,000 | 16.02 | 0.59 | 1 |
| `BRW-102` | `LN-1002` | 21 | 9,600 | OWN | 5.0 | N | 2 | EDUCATION | B | 1,000 | 11.14 | 0.10 | 0 |
| `BRW-102` | `LN-1003` | 21 | 9,600 | OWN | 5.0 | N | 2 | VENTURE | A | 1,600 | 7.90 | 0.17 | 0 |
| `BRW-103` | `LN-1004` | 25 | 9,600 | MORTGAGE | 1.0 | N | 3 | MEDICAL | C | 5,500 | 12.87 | 0.57 | 1 |
| `BRW-104` | `LN-1005` | 23 | 65,500 | RENT | 4.0 | N | 2 | MEDICAL | C | 35,000 | 15.23 | 0.53 | 1 |

*The remaining issue:* Even though the cells are now atomic, `BRW-102`'s personal details (age, income, job length) are duplicated across two rows. Those attributes depend only on `borrower_id`, not the full composite key. That is a partial dependency.

---

### C. Second Normal Form (2NF)

> **Rule:** We remove partial dependencies on the composite primary key (`borrower_id`, `loan_id`) because applicant attributes (`person_age`, `person_income`, `home_ownership`, `emp_length_years`, `default_on_file`, `cred_hist_years`) depend only on `borrower_id`, so they move to `BORROWERS` while loan details stay in `LOANS`.

To reach 2NF, I split the table into two: one for the borrower's personal profile and one for their loans.

#### Table 1: `BORROWERS`
*Primary Key:* `borrower_id`

| borrower_id (PK) | person_age | person_income | home_ownership | emp_length_years | default_on_file | cred_hist_years |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `BRW-101` | 22 | 59,000 | RENT | 12.0 | Y | 3 |
| `BRW-102` | 21 | 9,600 | OWN | 5.0 | N | 2 |
| `BRW-103` | 25 | 9,600 | MORTGAGE | 1.0 | N | 3 |
| `BRW-104` | 23 | 65,500 | RENT | 4.0 | N | 2 |

#### Table 2: `LOANS_2NF`
*Primary Key:* `loan_id` | *Foreign Key:* `borrower_id`

| loan_id (PK) | borrower_id (FK) | loan_intent | loan_grade | loan_amount | interest_rate | loan_percent_income | loan_status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `LN-1001` | `BRW-101` | PERSONAL | D | 35,000 | 16.02 | 0.59 | 1 |
| `LN-1002` | `BRW-102` | EDUCATION | B | 1,000 | 11.14 | 0.10 | 0 |
| `LN-1003` | `BRW-102` | VENTURE | A | 1,600 | 7.90 | 0.17 | 0 |
| `LN-1004` | `BRW-103` | MEDICAL | C | 5,500 | 12.87 | 0.57 | 1 |
| `LN-1005` | `BRW-104` | MEDICAL | C | 35,000 | 15.23 | 0.53 | 1 |

*The remaining issue:* In `LOANS_2NF`, attributes like credit grade policies (standard rate, risk level) and loan purpose sectors still depend on `loan_grade` and `loan_intent` rather than directly on `loan_id`. These are transitive dependencies.

---

### D. Third Normal Form (3NF)

> **Rule:** We remove transitive dependencies (where a non-key attribute depends on another non-key attribute) by moving grade policy attributes (`risk_level`, `standard_int_rate`, `max_allowed_dti`) that depend on `grade_code` into `LOAN_GRADES`, moving sector attributes (`intent_name`, `sector_category`) that depend on `intent_code` into `LOAN_INTENTS`, and separating review/audit history into `LOAN_RISK_REVIEWS` and `CREDIT_AUDIT_LOG`.

By peeling off these lookup and operational tables, I reached the final 6 normalized tables where every non-key column depends solely on the primary key.

#### 1. `BORROWERS` (Applicant Profiles)
*Primary Key:* `borrower_id`

| borrower_id (PK) | person_age | person_income | home_ownership | emp_length_years | cred_hist_years | default_on_file |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `BRW-101` | 22 | 59,000.00 | RENT | 12.0 | 3 | Y |
| `BRW-102` | 21 | 9,600.00 | OWN | 5.0 | 2 | N |
| `BRW-103` | 25 | 9,600.00 | MORTGAGE | 1.0 | 3 | N |
| `BRW-104` | 23 | 65,500.00 | RENT | 4.0 | 2 | N |

#### 2. `LOAN_GRADES` (Policy Lookup)
*Primary Key:* `grade_code`

| grade_code (PK) | risk_level | standard_int_rate (%) | max_allowed_dti |
| :--- | :--- | :--- | :--- |
| `A` | LOW | 7.90 | 0.50 |
| `B` | MODERATE | 11.14 | 0.45 |
| `C` | MEDIUM | 13.49 | 0.40 |
| `D` | HIGH | 16.02 | 0.35 |
| `E` | VERY HIGH | 18.25 | 0.30 |

#### 3. `LOAN_INTENTS` (Loan Categories)
*Primary Key:* `intent_code`

| intent_code (PK) | intent_name | sector_category |
| :--- | :--- | :--- |
| `EDU` | EDUCATION | Education & Training |
| `MED` | MEDICAL | Healthcare & Emergency |
| `VEN` | VENTURE | SME Business Investment |
| `PER` | PERSONAL | Consumer Credit |
| `HOM` | HOMEIMPROVEMENT | Housing & Construction |

#### 4. `LOANS` (Active Loan Contracts)
*Primary Key:* `loan_id`  
*Foreign Keys:* `borrower_id` $\rightarrow$ `BORROWERS`, `grade_code` $\rightarrow$ `LOAN_GRADES`, `intent_code` $\rightarrow$ `LOAN_INTENTS`

| loan_id (PK) | borrower_id (FK) | grade_code (FK) | intent_code (FK) | loan_amount | interest_rate (%) | loan_percent_income | loan_status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `LN-1001` | `BRW-101` | `D` | `PER` | 35,000.00 | 16.02 | 0.59 | 1 |
| `LN-1002` | `BRW-102` | `B` | `EDU` | 1,000.00 | 11.14 | 0.10 | 0 |
| `LN-1003` | `BRW-102` | `A` | `VEN` | 1,600.00 | 7.90 | 0.17 | 0 |
| `LN-1004` | `BRW-103` | `C` | `MED` | 5,500.00 | 12.87 | 0.57 | 1 |
| `LN-1005` | `BRW-104` | `C` | `MED` | 35,000.00 | 15.23 | 0.53 | 1 |

#### 5. `LOAN_RISK_REVIEWS` (Monitoring & Scoring)
*Primary Key:* `review_id` | *Foreign Key:* `loan_id` $\rightarrow$ `LOANS`

| review_id (PK) | loan_id (FK) | calculated_risk_score | review_status | review_date | reviewed_by |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `REV-2001` | `LN-1001` | 84.50 | HIGH_RISK_DEFAULT | 2026-11-15 | `SYSTEM_PLSQL` |
| `REV-2002` | `LN-1002` | 18.20 | APPROVED_CURRENT | 2026-11-16 | `LOAN_OFFICER_1` |
| `REV-2003` | `LN-1003` | 22.00 | APPROVED_CURRENT | 2026-11-16 | `LOAN_OFFICER_1` |
| `REV-2004` | `LN-1004` | 76.80 | OVERDUE_ALERT | 2026-11-17 | `CREDIT_MGR_2` |
| `REV-2005` | `LN-1005` | 72.40 | ESCALATED_NPL | 2026-11-18 | `CREDIT_MGR_2` |

#### 6. `CREDIT_AUDIT_LOG` (Security & Trigger Alerts)
*Primary Key:* `audit_id`

| audit_id (PK) | table_name | action_type | db_user | action_date | record_id | details |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `AUD-9001` | `LOANS` | `BLOCKED_INSERT` | `LOAN_OFFICER_3` | 2026-11-19 09:24 | `LN-1001` | `trg_block_high_dti_loan blocked loan: DTI 0.59 exceeds 0.50 threshold` |
| `AUD-9002` | `LOANS` | `BLOCKED_INSERT` | `LOAN_OFFICER_4` | 2026-11-19 11:42 | `LN-1004` | `trg_block_high_dti_loan blocked loan: DTI 0.57 exceeds 0.50 threshold` |
| `AUD-9003` | `BORROWERS`| `UPDATE` | `SEC_ADMIN` | 2026-11-20 14:15 | `BRW-101` | `Updated borrower income verification` |

---

### Bonus BCNF (3.5NF) Sanity Check
Finally, I checked each of my 6 tables against Boyce-Codd Normal Form (BCNF). Because every determinant in all 6 tables is a candidate key (or superkey), the schema satisfies both **3NF** and **BCNF**.

---

## Section 3: Raw Field Mapping & Phase IV Cleaning Checklist (Task 5)

Before jumping into building the database and writing the ETL migration script in Phase IV, I made sure to map out every single column from the raw `credit_risk_dataset.csv` file. This ensured that no useful data gets dropped unintentionally and that every quality issue I uncovered during my Step 2 audit has a clear cleaning rule ready.

Here is the complete 12-row mapping table I designed:

| Raw CSV Column | Target 3NF Table | Target Column | Dropped? | Phase IV Type Conversion & Cleaning Rule |
| :--- | :--- | :--- | :---: | :--- |
| `person_age` | `BORROWERS` | `person_age` | No | Text $\rightarrow$ Integer; filter/clean 5 rows with impossible ages > 100 (e.g. 144, 123) |
| `person_income` | `BORROWERS` | `person_income` | No | Text $\rightarrow$ Positive Number (`NUMBER(12,2)` > 0) |
| `person_home_ownership` | `BORROWERS` | `home_ownership` | No | Trim whitespace; validate allowed values (`RENT`, `OWN`, `MORTGAGE`, `OTHER`) |
| `person_emp_length` | `BORROWERS` | `emp_length_years` | No | Text $\rightarrow$ Number; impute/handle 895 NULLs & clean 2 impossible outliers (123.0 years) |
| `loan_intent` | `LOAN_INTENTS` & `LOANS` | `intent_name` / `intent_code` (FK) | No | Map the 6 text purpose labels to standardized lookup keys (`EDU`, `MED`, `VEN`, etc.) |
| `loan_grade` | `LOAN_GRADES` & `LOANS` | `grade_code` (PK / FK) | No | Validate single letter grade (`A`–`G`) linking to grade policies |
| `loan_amnt` | `LOANS` | `loan_amount` | No | Text $\rightarrow$ Positive Number (`NUMBER(12,2)` > 0) |
| `loan_int_rate` | `LOANS` | `interest_rate` | No | Text $\rightarrow$ Decimal; impute or flag 3,116 NULL values using benchmark rates from `LOAN_GRADES` |
| `loan_status` | `LOANS` | `loan_status` | No | Text digit $\rightarrow$ Integer (binary flag: `0` for non-default, `1` for default) |
| `loan_percent_income` | `LOANS` | `loan_percent_income` | No | Text $\rightarrow$ Decimal (0.00–1.00); verify 3,682 precision/rounding mismatches |
| `cb_person_default_on_file` | `BORROWERS` | `default_on_file` | No | Validate standard flag ('Y' or 'N') |
| `cb_preson_cred_hist_length` | `BORROWERS` | `cred_hist_years` | No | Fix the raw column header typo (`preson` $\rightarrow$ `person`); convert Text $\rightarrow$ Integer |

