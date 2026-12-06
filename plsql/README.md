# Phase V - PL/SQL Business Logic Design (`creditRisk`)

- **Student Name:** Turashimye Kundwa Dorian
- **Student ID:** 29540
- **Group:** Group B (Tuesday - TUE)
- **PDB:** `tue_29540_dorian_creditrisk_db` (`dorian_admin`)

---

## Answers to Phase V Design Questions

### 1. Which business problem does each procedure and function solve, and why should this logic live in the database rather than in the application?

Before writing any code, I mapped each task in the loan workflow to a specific PL/SQL subprogram:

- **My Functions:**
  - `fn_calc_dti_ratio` — Takes a loan amount and annual income and calculates the debt-to-income (DTI) ratio consistently (`loan_amount / person_income`), so loan officers don't make manual math mistakes in spreadsheets.
  - `fn_lookup_grade_rate` — Pulls the official benchmark interest rate for a credit grade (`A`–`G`) straight from `LOAN_GRADES`, preventing manual rate typos.
  - `fn_validate_loan_dti` — Checks a new loan's DTI against the maximum limit allowed for its grade before any money is approved.
  - `fn_get_borrower_risk_score` — Calculates a 0–100 credit risk score using the borrower's DTI ratio, credit grade, and prior default flag (`default_on_file`).
- **My Procedures:**
  - `proc_register_loan` — Checks a new loan application, saves it to `LOANS`, records its initial risk score in `LOAN_RISK_REVIEWS`, and writes an entry to `CREDIT_AUDIT_LOG` all in one unit.
  - `proc_review_loan_status` — Lets a loan officer or credit manager update a loan's status (`0` Active / `1` Default) while keeping `LOAN_RISK_REVIEWS` and `CREDIT_AUDIT_LOG` up to date at the same time.
  - `proc_adjust_borrower_income` — Updates a borrower's verified income in `BORROWERS` and automatically recalculates `loan_percent_income` across all of their existing loans.
  - `proc_batch_flag_high_risk` — Uses an explicit cursor with `BULK COLLECT` and `FORALL` to scan active loans in batches and flag accounts that are getting close to or breaking their grade's DTI cap.

**Why I put this inside the database instead of application code:**  
Keeping this logic inside Oracle means **everyone**—whether using SQL Developer, Power BI, a future web app, or a batch script—follows the exact same lending rules with zero loopholes. It also runs faster because the data stays on the database server instead of bouncing back and forth over the network. Plus, I can grant `EXECUTE` on `pkg_credit_risk` (`AUTHID DEFINER`) to staff without letting them run raw `UPDATE` or `DELETE` commands directly on financial tables.

---

### 2. How will your code keep working if the data type or size of a column changes later?

I avoided hardcoding sizes like `NUMBER(12,2)` or `VARCHAR2(20)` on parameters and variables that come from tables. Instead, I anchored them directly to the table columns using **`%TYPE`** (for example, `loans.loan_amount%TYPE` and `borrowers.person_income%TYPE`) and **`%ROWTYPE`**. That way, if we ever expand a column like `person_income` to `NUMBER(15,2)` later, recompiling the PL/SQL units picks up the new size automatically without breaking or needing manual edits.

---

### 3. Which values in your code might change in the future, and how will you avoid writing them directly into the code?

Lending policies change as the market shifts—especially **maximum allowed DTI caps** (`0.50` for Grades A/B down to `0.25` for Grade G), **benchmark interest rates**, and **sector priority review flags**. Instead of burying those numbers inside `IF` statements, I made my subprograms look up `max_allowed_dti` and `standard_int_rate` directly from **`LOAN_GRADES`** and `priority_review_flag` from **`LOAN_INTENTS`**. For shared settings like the auto-approval risk cutoff (`40`) and the bulk batch size (`500`), I declared them once as package constants in `pkg_credit_risk` so changing a rule only takes one table update or one constant edit.

---

### 4. Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?

When something goes wrong, raw Oracle stack errors are confusing for a loan officer. I handle both built-in and custom errors clearly:

- **Built-in Oracle exceptions I catch:** `NO_DATA_FOUND` (missing `borrower_id`, `loan_id`, or `grade_code`), `TOO_MANY_ROWS`, `ZERO_DIVIDE` (income = 0 when calculating DTI), `VALUE_ERROR` (overflow or bad format), and `DUP_VAL_ON_INDEX`.
- **Custom business errors I defined (`RAISE_APPLICATION_ERROR` with `PRAGMA EXCEPTION_INIT`):**
  - `-20001`: Invalid numeric input (such as a loan amount or income `<= 0`).
  - `-20002`: Loan DTI is over the grade's `max_allowed_dti` limit.
  - `-20003`: Referenced record not found (`borrower_id`, `loan_id`, `grade_code`, or `intent_code`).
  - `-20004`: Invalid loan status (must be `0` or `1`) or unrecognized reviewer role.
  - `-20005`: Business rule error during an atomic update or batch review.

In every subprogram, I catch specific errors as well as `WHEN OTHERS`, roll back any partial changes to the `SAVEPOINT`, and pass back a plain-English message explaining exactly what failed and why.

---

### 5. Where should each COMMIT happen: inside the procedure or in the program that calls it? Why?

For my reusable transactional procedures (`proc_register_loan`, `proc_review_loan_status`, `proc_adjust_borrower_income`), **the `COMMIT` belongs in the calling script or app, not inside the procedure**. Inside each procedure, I place a **`SAVEPOINT`** right before changing any data and run **`ROLLBACK TO <savepoint>`** in the `EXCEPTION` block if anything fails. Leaving `COMMIT` to the caller lets us chain multiple procedures together as a single all-or-nothing transaction, and it also lets me run full multi-table tests and roll them back cleanly without leaving fake rows inside our 32,000+ real Kaggle records.

---

### 6. What does each window-function result tell you about your business, and what decision could someone make from it?

I built 4 analytical window-function queries in `plsql/analytics/01_window_functions.sql` to answer real lending questions:

1. **Top 3 Defaulted Loans per Intent (`DENSE_RANK` / `ROW_NUMBER`):** Shows the biggest defaulted loan amounts inside each category (`MEDICAL`, `VENTURE`, `DEBTCONSOLIDATION`). A manager can use this to cap maximum loan sizes in high-loss sectors.
2. **Loan Amount vs. Grade Average (`AVG() OVER (PARTITION BY grade_code)`):** Compares each loan against the average loan size of its credit grade, making it easy to spot oversized loans in risky grades (`D`–`G`) that need senior sign-off.
3. **Adjacent Loan DTI Jumps (`LAG` / `LEAD`):** Tracks how the debt-to-income ratio shifts between consecutive loan amounts inside the same grade, helping analysts see the exact loan-amount point where borrower strain spikes.
4. **Cumulative Default Exposure Across Grades A–G (`SUM() OVER (ORDER BY grade_code)`):** Adds up total defaulted dollars step-by-step from Prime (`A`) to Subprime (`G`) with running percentage shares so management knows how much capital reserve to hold per risk tier.

---

### 7. How will you prove that every object you created compiled without errors?

After running all scripts in `plsql/`, I run `tests/01_verify_compilation.sql`, which checks Oracle's **`USER_OBJECTS`** view to confirm every function, procedure, package spec, and package body has `STATUS = 'VALID'`, and queries **`USER_ERRORS`** to confirm `0` rows returned. I also capture a screenshot of that output showing the PDB name `TUE_29540_DORIAN_CREDITRISK_DB`.

---

### 8. What naming convention will you use and why does a convention matter?

To keep the code readable and avoid subtle PL/SQL bugs, I followed one consistent prefix pattern across every file:

- **Procedures:** `proc_<verb>_<noun>` (e.g., `proc_register_loan`)
- **Functions:** `fn_<verb>_<noun>` (e.g., `fn_calc_dti_ratio`)
- **Packages:** `pkg_<domain>` (e.g., `pkg_credit_risk`)
- **Private Package Helpers:** `priv_<verb>_<noun>` (e.g., `priv_write_audit_log`)
- **Explicit Cursors:** `cur_<description>` (e.g., `cur_high_risk_loans`)
- **Parameters:** `p_<name>` (prevents naming collisions with table column names inside SQL queries!)
- **Local Variables / Constants / Exceptions:** `v_<name>`, `c_<name>`, `e_<name>`

Using prefixes matters because if a parameter shares the exact same name as a table column in a `WHERE` clause, Oracle silently resolves it to the column and causes hard-to-spot bugs. Consistent names also make it easy to scan `USER_OBJECTS` and maintain the project later.

---

## Explicit Cursor vs. Bulk Processing Rationale

Looping through rows one by one with a standard cursor switches back and forth between the PL/SQL engine and the SQL engine on every single `INSERT` or `UPDATE`. Since `LOANS` holds over 32,000 records, doing that row by row would be slow. Instead, `proc_batch_flag_high_risk` uses an explicit parameterized cursor (`cur_high_risk_loans`) paired with **`FETCH ... BULK COLLECT INTO ... LIMIT 500`** and **`FORALL ... SAVE EXCEPTIONS`**. This processes 500 rows per memory batch with minimal context switching while keeping memory usage steady.
