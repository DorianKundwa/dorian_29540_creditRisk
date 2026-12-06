/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_compound_trigger_loans.sql - Compound Trigger on LOANS
=====================================================================
*/

CREATE OR REPLACE TRIGGER trg_loans_security_compound
FOR INSERT OR UPDATE OR DELETE ON loans
COMPOUND TRIGGER

    -- Shared collection across all 4 timing points
    TYPE t_audit_rec IS RECORD (
        op_type    VARCHAR2(10),
        loan_id    VARCHAR2(50),
        detail_msg VARCHAR2(300)
    );
    TYPE t_audit_tab IS TABLE OF t_audit_rec INDEX BY PLS_INTEGER;

    g_audit_rows t_audit_tab;
    g_idx        PLS_INTEGER := 0;
    g_op_name    VARCHAR2(10);

    -- 1. Check weekday and upcoming-month holiday rule once per statement
    BEFORE STATEMENT IS
        v_check VARCHAR2(300);
    BEGIN
        g_audit_rows.DELETE;
        g_idx := 0;
        g_op_name := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;

        v_check := fn_check_dml_restriction;
        IF v_check <> 'ALLOWED' THEN
            proc_log_security_audit('LOANS', g_op_name, 'DENIED', 'STATEMENT', v_check);
            RAISE_APPLICATION_ERROR(-20101, v_check);
        END IF;
    END BEFORE STATEMENT;

    -- 2. Block any new loan where loan_percent_income is over 0.50
    BEFORE EACH ROW IS
    BEGIN
        IF INSERTING AND :NEW.loan_percent_income > 0.50 THEN
            proc_log_security_audit(
                'LOANS', 'INSERT', 'DENIED', TO_CHAR(:NEW.loan_id),
                'DENIED: New loan DTI (' || :NEW.loan_percent_income || ') exceeds 0.50 maximum safety threshold.'
            );
            RAISE_APPLICATION_ERROR(
                -20102,
                'DENIED: Loan rejected because loan_percent_income (' || :NEW.loan_percent_income || ') exceeds 0.50.'
            );
        END IF;
    END BEFORE EACH ROW;

    -- 3. Collect allowed row details into memory (avoids mutating table errors)
    AFTER EACH ROW IS
    BEGIN
        g_idx := g_idx + 1;
        g_audit_rows(g_idx).op_type := g_op_name;
        g_audit_rows(g_idx).loan_id := TO_CHAR(NVL(:NEW.loan_id, :OLD.loan_id));

        IF INSERTING THEN
            g_audit_rows(g_idx).detail_msg :=
                'ALLOWED INSERT: borrower=' || :NEW.borrower_id || ', amount=' || :NEW.loan_amount || ', dti=' || :NEW.loan_percent_income;
        ELSIF UPDATING THEN
            g_audit_rows(g_idx).detail_msg :=
                'ALLOWED UPDATE: status ' || :OLD.loan_status || ' -> ' || :NEW.loan_status || ', amount ' || :OLD.loan_amount || ' -> ' || :NEW.loan_amount;
        ELSE
            g_audit_rows(g_idx).detail_msg :=
                'ALLOWED DELETE: removed loan_id=' || :OLD.loan_id || ' (amount=' || :OLD.loan_amount || ')';
        END IF;
    END AFTER EACH ROW;

    -- 4. Write all collected ALLOWED audit rows after the statement finishes
    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1 .. g_audit_rows.COUNT LOOP
            proc_log_security_audit(
                'LOANS',
                g_audit_rows(i).op_type,
                'ALLOWED',
                g_audit_rows(i).loan_id,
                g_audit_rows(i).detail_msg
            );
        END LOOP;
        g_audit_rows.DELETE;
    END AFTER STATEMENT;

END trg_loans_security_compound;
/
SHOW ERRORS TRIGGER trg_loans_security_compound;
