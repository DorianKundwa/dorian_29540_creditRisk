# Data Dictionary – creditRisk

- **Student:** Turashimye Kundwa Dorian (ID: 29540)
- **Group:** Group B (Tuesday - `tue`)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha
- **PDB:** `tue_29540_dorian_creditrisk_db`

---

## 1. Overview & Entity Relationships

After creating my Crow's Foot Entity-Relationship Diagram (`docs/design/erd.drawio` / `docs/design/erd.png`), I extended my Phase II logical data dictionary into this full physical Oracle 21c design. Here I document why each of my 6 normalized tables exists, how it satisfies 3NF, why I chose its keys, the exact physical Oracle data types and constraints for every column, and the referential delete rules protecting parent-child relationships.

### Relationships Summary Table

| Parent Table | Child Table | Relationship Verb | Cardinality | Optionality | Foreign Key Column | Delete Rule |
| :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| `BORROWERS` | `LOANS` | applies for | 1 : M | Mandatory One to Mandatory Many (`\|\|` to `\|<`) | `LOANS.borrower_id` $\rightarrow$ `BORROWERS.borrower_id` | `NO ACTION` |
| `LOAN_GRADES` | `LOANS` | classifies | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOANS.grade_code` $\rightarrow$ `LOAN_GRADES.grade_code` | `NO ACTION` |
| `LOAN_INTENTS` | `LOANS` | categorizes | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOANS.intent_code` $\rightarrow$ `LOAN_INTENTS.intent_code` | `NO ACTION` |
| `LOANS` | `LOAN_RISK_REVIEWS` | undergoes | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOAN_RISK_REVIEWS.loan_id` $\rightarrow$ `LOANS.loan_id` | `ON DELETE CASCADE` |
| `LOANS` | `CREDIT_AUDIT_LOG` | tracks events | 0..1 : 0..M | Optional One to Optional Many (`o\|` to `o<`) | `CREDIT_AUDIT_LOG.loan_id` $\rightarrow$ `LOANS.loan_id` | `ON DELETE SET NULL` |

---

## 2. Table Justifications & Physical Data Dictionary (Task 2)

### 2.1 `BORROWERS` (Parent Table)

- **Purpose:** Stores unique loan applicant demographic profiles and credit bureau history.
- **Normalization:** Satisfies 3NF; I split this out from the raw flat CSV in 2NF to remove partial dependencies on `borrower_id` so repeating customer profiles are not duplicated across multiple loans.
- **Keys:** I chose a surrogate primary key `borrower_id` (populated via `seq_borrowers`) because the anonymised Kaggle dataset has no national ID or natural customer identifier.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `borrower_id` | `NUMBER(10)` | No | `PK`, `DEFAULT seq_borrowers.NEXTVAL` | Unique surrogate identifier for each borrower profile. |
| `person_age` | `NUMBER(3)` | No | `NOT NULL`, `CHECK (18..100)` | Applicant age in years; blocks underage applicants and raw CSV outliers (123, 144). |
| `person_income` | `NUMBER(12,2)` | No | `NOT NULL`, `CHECK (> 0)` | Gross annual income; must be strictly positive to compute debt-to-income ratio. |
| `home_ownership` | `VARCHAR2(20)` | No | `NOT NULL`, `CHECK IN ('RENT','OWN','MORTGAGE','OTHER')` | Housing tenure restricted to valid codes (`RENT`, `OWN`, `MORTGAGE`, `OTHER`). |
| `emp_length_years` | `NUMBER(4,1)` | Yes | `CHECK (>= 0 AND <= 60)` | Years in current employment; nullable because 895 raw rows are blank, capped at 60 to reject the 123.0 outlier. |
| `cred_hist_years` | `NUMBER(3)` | No | `NOT NULL`, `CHECK (>= 0)` | Length of credit bureau history in years (renamed cleanly from raw CSV typo `cb_preson_cred_hist_length`). |
| `default_on_file` | `CHAR(1)` | No | `NOT NULL`, `DEFAULT 'N'`, `CHECK IN ('Y','N')` | Historical credit bureau default indicator (`Y` = prior default, `N` = clean). |
| `created_at` | `DATE` | No | `NOT NULL`, `DEFAULT SYSDATE` | Timestamp when the borrower record was loaded into Oracle. |

---

### 2.2 `LOAN_GRADES` (Parent Lookup Table)

- **Purpose:** Lookup table defining credit grades `A` through `G`, risk categories, benchmark rates, and DTI policy caps.
- **Normalization:** Satisfies 3NF; I created this table in 3NF to eliminate the transitive dependency where `risk_level`, `standard_int_rate`, and `max_allowed_dti` depended on `loan_grade` rather than `loan_id`.
- **Keys:** I chose a natural primary key `grade_code` (`A`–`G`) because credit grade letters are fixed, short, standard industry codes.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `grade_code` | `CHAR(1)` | No | `PK`, `CHECK IN ('A','B','C','D','E','F','G')` | Natural single-letter credit grade identifier (`A` lowest risk to `G` highest risk). |
| `risk_level` | `VARCHAR2(30)` | No | `NOT NULL` | Human-readable risk tier label used in reports and Power BI dashboards. |
| `standard_int_rate` | `NUMBER(5,2)` | No | `NOT NULL`, `CHECK (> 0 AND <= 40)` | Benchmark interest rate per grade used to impute the 3,116 missing rates during staging cleanup. |
| `max_allowed_dti` | `NUMBER(4,2)` | No | `NOT NULL`, `CHECK (> 0 AND <= 1)` | Maximum recommended debt-to-income policy cap for this grade. |

---

### 2.3 `LOAN_INTENTS` (Parent Lookup Table)

- **Purpose:** Reference table classifying loan purposes into economic lending sectors.
- **Normalization:** Satisfies 3NF; removes the transitive dependency where `sector_category` and `priority_review_flag` depend on the loan's purpose rather than `loan_id`.
- **Keys:** I used a short code `intent_code` as the primary key, along with a `UNIQUE` constraint on `intent_name` so duplicate purpose labels cannot be inserted.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `intent_code` | `VARCHAR2(10)` | No | `PK` | Short stable code for each loan purpose (e.g., `INT-EDU`, `INT-MED`, `INT-VEN`). |
| `intent_name` | `VARCHAR2(30)` | No | `NOT NULL`, `UNIQUE` | Exact loan intent label from the dataset (`EDUCATION`, `MEDICAL`, etc.); must be unique. |
| `sector_category` | `VARCHAR2(40)` | No | `NOT NULL` | Economic sector grouping for executive Power BI summaries. |
| `priority_review_flag` | `CHAR(1)` | No | `NOT NULL`, `DEFAULT 'N'`, `CHECK IN ('Y','N')` | Flags higher-volatility sectors (like `VENTURE`) that warrant manager review. |

---

### 2.4 `LOANS` (Child Transactional Table)

- **Purpose:** Core transactional entity storing each individual loan application/contract and its default status.
- **Normalization:** Satisfies 3NF; stores only attributes directly dependent on `loan_id` and links to parent tables via foreign keys.
- **Keys:** I used a surrogate primary key `loan_id` (populated via `seq_loans`) because raw rows have no unique loan contract number.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `loan_id` | `NUMBER(10)` | No | `PK`, `DEFAULT seq_loans.NEXTVAL` | Unique surrogate identifier for every loan contract. |
| `borrower_id` | `NUMBER(10)` | No | `NOT NULL`, `FK -> BORROWERS (NO ACTION)` | Links the loan to its applicant; borrower cannot be deleted while loans exist. |
| `grade_code` | `CHAR(1)` | No | `NOT NULL`, `FK -> LOAN_GRADES (NO ACTION)` | Assigns the loan's credit grade policy. |
| `intent_code` | `VARCHAR2(10)` | No | `NOT NULL`, `FK -> LOAN_INTENTS (NO ACTION)` | Links the loan to its purpose and sector. |
| `loan_amount` | `NUMBER(12,2)` | No | `NOT NULL`, `CHECK (> 0)` | Principal loan amount; must be strictly positive. |
| `interest_rate` | `NUMBER(5,2)` | No | `NOT NULL`, `CHECK (> 0 AND <= 40)` | Annual interest rate percentage (imputed from `LOAN_GRADES` when missing in raw data). |
| `loan_percent_income` | `NUMBER(5,2)` | No | `NOT NULL`, `CHECK (> 0 AND <= 1)` | Debt-to-income ratio (`loan_amount / person_income`); bounded between 0 and 1 (new inserts `> 0.50` blocked by Phase VI trigger). |
| `loan_status` | `NUMBER(1)` | No | `NOT NULL`, `DEFAULT 0`, `CHECK IN (0, 1)` | Loan outcome flag (`0` = Active/Paid, `1` = Default). |
| `application_date` | `DATE` | No | `NOT NULL`, `DEFAULT SYSDATE` | Date the loan contract was registered in the database. |

---

### 2.5 `LOAN_RISK_REVIEWS` (Child Operational Table)

- **Purpose:** Stores periodic credit risk score evaluations and approval/flagging decisions for each loan.
- **Normalization:** Satisfies 3NF; child table separating one-to-many historical risk reviews from the main `LOANS` row.
- **Keys:** I chose a surrogate key `review_id` (populated via `seq_reviews`) because one loan can undergo multiple reviews over time.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `review_id` | `NUMBER(10)` | No | `PK`, `DEFAULT seq_reviews.NEXTVAL` | Unique identifier for each risk evaluation record. |
| `loan_id` | `NUMBER(10)` | No | `NOT NULL`, `FK -> LOANS (ON DELETE CASCADE)` | References evaluated loan; reviews have no meaning if the parent loan is purged. |
| `calculated_risk_score` | `NUMBER(3)` | No | `NOT NULL`, `CHECK (0..100)` | Risk score (`0` = lowest risk, `100` = highest risk) computed from DTI, grade, and prior defaults. |
| `review_status` | `VARCHAR2(25)` | No | `NOT NULL`, `CHECK IN ('AUTO_APPROVED','MANAGER_APPROVED','REJECTED','FLAGGED_DEFAULT')` | Decision state (`AUTO_APPROVED`, `MANAGER_APPROVED`, `REJECTED`, `FLAGGED_DEFAULT`). |
| `reviewer_role` | `VARCHAR2(25)` | No | `NOT NULL`, `DEFAULT 'SYSTEM_PLSQL'` | Actor recording the review (`SYSTEM_PLSQL`, `LOAN_OFFICER`, `CREDIT_MANAGER`). |
| `review_date` | `DATE` | No | `NOT NULL`, `DEFAULT SYSDATE` | Date the review occurred. |

---

### 2.6 `CREDIT_AUDIT_LOG` (Audit Operational Table)

- **Purpose:** Immutable audit table logging blocked loan attempts, trigger violations, and sensitive DML actions.
- **Normalization:** Satisfies 3NF; standalone event table linked optionally to `LOANS`.
- **Keys:** I used a surrogate key `audit_id` (populated via `seq_audit_log`) for chronological event tracking.

| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `audit_id` | `NUMBER(10)` | No | `PK`, `DEFAULT seq_audit_log.NEXTVAL` | Unique identifier for each security/audit event. |
| `loan_id` | `NUMBER(10)` | Yes | `FK -> LOANS (ON DELETE SET NULL)` | Optional loan reference (`NULL` for blocked inserts or if a loan is removed so audit history stays intact). |
| `table_name` | `VARCHAR2(30)` | No | `NOT NULL` | Target table where the event occurred. |
| `action_type` | `VARCHAR2(25)` | No | `NOT NULL`, `CHECK IN ('INSERT','UPDATE','DELETE','BLOCKED_INSERT','ETL_LOAD')` | Event type (`INSERT`, `UPDATE`, `DELETE`, `BLOCKED_INSERT`, `ETL_LOAD`). |
| `db_user` | `VARCHAR2(30)` | No | `NOT NULL`, `DEFAULT USER` | Oracle database username that ran the statement. |
| `action_date` | `TIMESTAMP` | No | `NOT NULL`, `DEFAULT SYSTIMESTAMP` | Exact timestamp of the event. |
| `details` | `VARCHAR2(300)` | No | `NOT NULL` | Human-readable summary or trigger rejection reason. |

---

## 3. Referential Actions & Foreign-Key Decision Table (Task 4)

### 3.1 Oracle Referential Actions Explained

Before deciding on the delete rules for my project, I reviewed which referential actions Oracle 21c supports and how each rule behaves when a parent record changes or is deleted:

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
| :--- | :--- | :--- | :--- |
| `ON DELETE CASCADE` | Supported | Deleting a parent row automatically deletes all matching child rows referencing it. | Use when child rows are tightly owned by the parent and cannot exist meaningfully on their own (e.g., risk reviews belonging to a deleted draft loan). |
| `ON DELETE SET NULL` | Supported (FK column must be nullable) | Deleting a parent row keeps all child rows intact and automatically changes their FK column to `NULL`. | Use when historical or audit child records must be preserved even after a parent record is removed (e.g., keeping security audit entries when a loan is deleted). |
| `NO ACTION` / `RESTRICT` | `NO ACTION` is Oracle's default (no clause written). `RESTRICT` is not supported in Oracle. | Oracle rejects the `DELETE` on the parent row (`ORA-02292`) whenever at least one child row still references it. | Use on critical master/financial entities (like borrowers or reference lookup codes) so active loans and financial history can never be deleted accidentally. |
| `ON UPDATE CASCADE` | Not supported in Oracle | Updating a parent primary key that has existing child rows is rejected by Oracle (`ORA-02292`) instead of auto-propagating to children. | Not usable declaratively in Oracle; handled instead through immutable surrogate keys or controlled PL/SQL procedures. |

---

### 3.2 `creditRisk` Foreign-Key Decision Table

Here is the delete rule I chose for every foreign key across my schema and why each one fits the business logic:

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
| :--- | :--- | :--- | :--- | :--- |
| `fk_loans_borrowers` | `LOANS` | `BORROWERS` | `NO ACTION` | A borrower with active or historical loan contracts must never be deleted so credit history is never lost. |
| `fk_loans_loan_grades` | `LOANS` | `LOAN_GRADES` | `NO ACTION` | Credit grades currently assigned to loans must remain intact to preserve risk classification integrity. |
| `fk_loans_loan_intents` | `LOANS` | `LOAN_INTENTS` | `NO ACTION` | Loan purpose categories referenced by contracts cannot be deleted without breaking sector analytics. |
| `fk_loan_risk_reviews_loans` | `LOAN_RISK_REVIEWS` | `LOANS` | `ON DELETE CASCADE` | A risk review record belongs strictly to one loan and has no independent meaning if that loan is deleted. |
| `fk_credit_audit_log_loans` | `CREDIT_AUDIT_LOG` | `LOANS` | `ON DELETE SET NULL` | Audit trails must never be deleted; setting `loan_id` to `NULL` keeps the compliance event intact if a loan is purged. |

---

### 3.3 How Key Updates Are Handled in Oracle Without `ON UPDATE CASCADE`

Because Oracle does not support `ON UPDATE CASCADE`, the primary defense in `creditRisk` is using immutable surrogate primary keys (`borrower_id`, `loan_id`, `review_id`, `audit_id`) generated by sequences so primary keys never need to change after creation. If a natural lookup key such as `grade_code` or `intent_code` ever must be renamed, the update is executed inside a single atomic PL/SQL transaction using a `DEFERRABLE INITIALLY DEFERRED` foreign key—or by inserting the new parent code, updating all child rows to the new key, and then deleting the old parent key before issuing `COMMIT`.
