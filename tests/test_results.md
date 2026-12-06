# Phase V Recorded Test Results (`creditRisk`)

- **Student:** Turashimye Kundwa Dorian (`29540`) | **Group:** TUE | **PDB:** `tue_29540_dorian_creditrisk_db`

I ran all four test scripts (`01_verify_compilation.sql` through `04_test_transaction_rollback.sql`) in Oracle SQL Developer connected as `dorian_admin` on `tue_29540_dorian_creditrisk_db`. Below are the exact outputs recorded from my screenshots so you can compare every expected result against the actual run.

| Test ID | Subprogram Tested | Category | Input Summary | Expected Result | Actual Result | Pass? |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: |
| T01 | `fn_calc_dti_ratio` | Normal | `10000, 50000` | Returns `0.2` | `.2` (`0.2`) | PASS |
| T02 | `fn_calc_dti_ratio` | Edge | `25000, 50000` | Returns `0.5` | `.5` (`0.5`) | PASS |
| T03 | `fn_calc_dti_ratio` | Invalid | `10000, 0` | Rejects `ORA-20001` (`ZERO_DIVIDE`) | `ORA-20001: Annual income cannot be zero when calculating DTI ratio.` | PASS |
| T04 | `fn_lookup_grade_rate` | Normal | `'B'` | Returns `10.99` | `10.99` | PASS |
| T05 | `fn_lookup_grade_rate` | Edge | `' g '` (lowercase + spaces) | Returns `20.25` | `20.25` | PASS |
| T06 | `fn_lookup_grade_rate` | Invalid | `'Z'` | Rejects `ORA-20003` (`NO_DATA_FOUND`) | `ORA-20003: Credit grade "Z" does not exist in LOAN_GRADES.` | PASS |
| T07 | `fn_validate_loan_dti` | Normal | Grade `A`, `20%` of income | Returns `'VALID'` | `VALID` | PASS |
| T08 | `fn_validate_loan_dti` | Edge | Grade `A`, exact `50%` boundary | Returns `'VALID'` | `VALID` | PASS |
| T09 | `fn_validate_loan_dti` | Invalid | Grade `A`, `55%` of income | Returns `'EXCEEDS_LIMIT'` | `EXCEEDS_LIMIT` | PASS |
| T10 | `fn_get_borrower_risk_score` | Normal | Valid `loan_id` (`1150`) | Integer between `0` and `100` | `Loan 1150 Score (0..100) Actual=32` | PASS |
| T11 | `fn_get_borrower_risk_score` | Invalid | `loan_id = -99999` | Rejects `ORA-20003` | `ORA-20003: Loan ID -99999 does not exist.` | PASS |
| T12 | `pkg_credit_risk.proc_register_loan` | Normal | Grade `B`, `20%` income, `NULL` rate | Inserts loan, review & audit; auto-looks up rate `10.99` | `PKG SUCCESS: Loan 32412 (AUTO_APPROVED, Score=21)` | PASS |
| T13 | `pkg_credit_risk.proc_register_loan` | Edge | Grade `A`, exact `50%` boundary | Allowed and registered | `PKG SUCCESS: Loan 32413 (AUTO_APPROVED, Score=33)` | PASS |
| T14 | `pkg_credit_risk.proc_register_loan` | Invalid | Grade `D`, `60%` income (`> 0.40`) | Rejects `ORA-20002`, rolls back | `ORA-20002: Proposed loan violates max_allowed_dti for grade D` | PASS |
| T15 | `pkg_credit_risk.proc_review_loan_status` | Normal | `Loan 32412`, `p_loan_status => 1` (`IN OUT`) | Updates status to `1`, logs `FLAGGED_DEFAULT` | `Loan 32412 updated -> Status=1, Outcome=FLAGGED_DEFAULT` | PASS |
| T16 | `pkg_credit_risk.proc_review_loan_status` | Invalid | `p_loan_status => 9` | Rejects `ORA-20004` | `ORA-20004: Invalid loan status or reviewer role.` | PASS |
| T17 | `proc_adjust_borrower_income` | Normal | `income + 5000.456` (`IN OUT`) | Rounds to 2 decimals, recalculates loans | `Adjusted Income=25000.46 \| Loans recalculated=3` | PASS |
| T18 | `proc_adjust_borrower_income` | Invalid | `income = -1000` | Rejects `ORA-20001` | `ORA-20001: Borrower ID must be valid and annual income must be greater than zero.` | PASS |
| T19 | `proc_batch_flag_high_risk` | Normal | Grade `D`, `DTI >= 0.45`, max 25 | Bulk inserts via `BULK COLLECT` + `FORALL` | `Count=25` | PASS |
| T20 | `proc_batch_flag_high_risk` | Edge | Grade `A`, `DTI >= 1.00` | Returns `0` rows, closes cursor cleanly | `Count=0` | PASS |
| T21 | Atomic Rollback Proof | Transaction | Step 1 succeeds (`Loan 32415`), Step 2 fails (`ORA-20002`) | `BEFORE` counts == `AFTER` counts on all 3 tables | `BEFORE (32409 / 1000 / 1)` == `AFTER (32409 / 1000 / 1)` (`PROOF PASSED`) | PASS |
