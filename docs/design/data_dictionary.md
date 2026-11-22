# Data Dictionary – creditRisk

- **Student:** Turashimye Kundwa Dorian (ID: 29540)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha

---

## 1. Overview & Entity Relationships

After drawing the complete Entity-Relationship Diagram (ERD) in draw.io with Crow's Foot notation, I created this data dictionary to define every entity, attribute, and business rule in my database.

I started by mapping the relationships between parent tables and child tables to make sure referential integrity is strictly enforced across the system:

### Relationships Summary Table

| Parent Table | Child Table | Relationship Verb | Cardinality | Optionality | Foreign Key Column | Description & Business Rule |
| :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| `BORROWERS` | `LOANS` | applies for | 1 : M | Mandatory One to Mandatory Many (`\|\|` to `\|<`) | `LOANS.borrower_id` $\rightarrow$ `BORROWERS.borrower_id` | Every loan must belong to an existing borrower. A borrower can apply for one or multiple loans over time. |
| `LOAN_GRADES` | `LOANS` | classifies | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOANS.grade_code` $\rightarrow$ `LOAN_GRADES.grade_code` | Every loan must have a valid credit grade (A–G). A grade policy can exist before any loans are assigned to it. |
| `LOAN_INTENTS` | `LOANS` | categorizes | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOANS.intent_code` $\rightarrow$ `LOAN_INTENTS.intent_code` | Every loan must have a declared intent category. An intent code can exist in the lookup table before loans use it. |
| `LOANS` | `LOAN_RISK_REVIEWS` | undergoes | 1 : 0..M | Mandatory One to Optional Many (`\|\|` to `o<`) | `LOAN_RISK_REVIEWS.loan_id` $\rightarrow$ `LOANS.loan_id` | Each review must reference an active loan contract. Newly created loans may not have a risk review record immediately. |
| `LOANS` | `CREDIT_AUDIT_LOG` | tracks events | 0..1 : 0..M | Optional One to Optional Many (`o\|` to `o<`) | `CREDIT_AUDIT_LOG.loan_id` $\rightarrow$ `LOANS.loan_id` | When a high-DTI loan is blocked by `trg_block_high_dti_loan`, no loan record is inserted into `LOANS`, so `loan_id` is left optional (NULL). |

---

## 2. Entity Attribute Specifications

Here are the detailed attribute specifications for each of my 6 normalized tables.

In accordance with relational design principles:
- **Primary Keys (PK):** Always `Required = Yes` and `Unique = Yes` (cannot be NULL and must be unique).
- **Alternate Keys (UK):** Candidate keys like `LOAN_INTENTS.intent_name` have `Required = Yes` and `Unique = Yes`.
- **Optional Columns (`Required = No`):** Kept strictly to only three fields that realistically allow NULLs based on my Step 2 data audit (`BORROWERS.emp_length_years`, `LOANS.interest_rate`, and `CREDIT_AUDIT_LOG.loan_id`). All other attributes across all tables are strictly required.

---

### Table 1: `BORROWERS` (Parent Table)
I designed this table to hold the primary profile and credit bureau track record for each loan applicant.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `borrower_id` | PK | Unique identifier assigned to each borrower | Yes | Yes |
| `person_age` | - | Age of the borrower in years | Yes | No |
| `person_income` | - | Annual gross income of the applicant in USD | Yes | No |
| `home_ownership` | - | Housing tenure status (RENT, OWN, MORTGAGE, OTHER) | Yes | No |
| `emp_length_years` | - | Number of continuous years the applicant has been employed | No | No |
| `cred_hist_years` | - | Length of credit history in years from credit bureau | Yes | No |
| `default_on_file` | - | Historical flag indicating if borrower has defaulted before (Y/N) | Yes | No |

---

### Table 2: `LOAN_GRADES` (Parent Lookup Table)
I created this reference table to store standard institutional credit grading policies, benchmark interest rates, and debt limits.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `grade_code` | PK | Standardized single-letter credit grade code (A through G) | Yes | Yes |
| `risk_level` | - | Qualitative risk category (LOW, MODERATE, MEDIUM, HIGH, VERY HIGH) | Yes | No |
| `standard_int_rate` | - | Institutional benchmark base interest rate for this grade | Yes | No |
| `max_allowed_dti` | - | Maximum allowed debt-to-income ratio permitted for this grade | Yes | No |

---

### Table 3: `LOAN_INTENTS` (Parent Lookup Table)
I created this table to normalize loan purposes into standardized categories and economic sectors.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `intent_code` | PK | Short unique uppercase code for the loan purpose (EDU, MED, VEN, PER, HOM, DEB) | Yes | Yes |
| `intent_name` | UK | Full name of the loan intent purpose (EDUCATION, MEDICAL, etc.) | Yes | Yes |
| `sector_category` | - | Broad economic or social lending sector grouping | Yes | No |
| `priority_review_flag` | - | Flag indicating whether this sector requires priority manager review (Y/N) | Yes | No |

---

### Table 4: `LOANS` (Child Transactional Table)
This is the core transactional table where individual loan contracts are recorded and linked to applicants, grades, and loan purposes.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `loan_id` | PK | Unique identifier assigned to each loan application | Yes | Yes |
| `borrower_id` | FK | References the applicant in BORROWERS who requested the loan | Yes | No |
| `grade_code` | FK | References the assigned credit grade policy in LOAN_GRADES | Yes | No |
| `intent_code` | FK | References the loan purpose classification in LOAN_INTENTS | Yes | No |
| `loan_amount` | - | Total principal loan amount requested in USD | Yes | No |
| `interest_rate` | - | Agreed annual interest percentage (imputed from grade if missing) | No | No |
| `loan_percent_income` | - | Debt-to-income ratio representing loan amount divided by annual income | Yes | No |
| `loan_status` | - | Repayment outcome flag (0 = Non-default / Active / Paid, 1 = Default) | Yes | No |

---

### Table 5: `LOAN_RISK_REVIEWS` (Child Operational Table)
I designed this table to store periodic evaluations, PL/SQL algorithmic risk scores, and officer review decisions per loan.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `review_id` | PK | Unique identifier assigned to each risk evaluation event | Yes | Yes |
| `loan_id` | FK | References the loan contract in LOANS undergoing evaluation | Yes | No |
| `calculated_risk_score` | - | Algorithmic risk score calculated by stored PL/SQL function (0–100) | Yes | No |
| `review_status` | - | Review decision status (APPROVED_CURRENT, OVERDUE_ALERT, ESCALATED_NPL) | Yes | No |
| `reviewer_role` | - | System or staff role executing review (SYSTEM_PLSQL, CREDIT_MGR, LOAN_OFFICER) | Yes | No |
| `review_date` | - | Date and time when the loan risk review took place | Yes | No |

---

### Table 6: `CREDIT_AUDIT_LOG` (Audit Operational Table)
I built this table to keep an immutable security log of all unsafe loan inserts rejected by database triggers and sensitive administrative changes.

| Column Name | Key | Meaning / Description | Required? | Unique? |
| :--- | :--- | :--- | :--- | :--- |
| `audit_id` | PK | Unique identifier for each logged audit event | Yes | Yes |
| `loan_id` | FK | References the loan in LOANS (NULL when insert was blocked before saving) | No | No |
| `table_name` | - | Name of database table where action or trigger violation occurred | Yes | No |
| `action_type` | - | Action classification (BLOCKED_INSERT, DTI_VIOLATION, UPDATE, DELETE) | Yes | No |
| `db_user` | - | Database username or application user session that triggered event | Yes | No |
| `action_date` | - | Timestamp when trigger blocked action or event was logged | Yes | No |
| `details` | - | Detailed diagnostic error message, violation rationale, or logged change | Yes | No |
