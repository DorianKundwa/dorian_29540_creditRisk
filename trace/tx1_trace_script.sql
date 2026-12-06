/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : tx1_trace_script.sql - Transaction 1: Row-by-row lookup & full scan
=====================================================================
*/

SET SERVEROUTPUT ON;

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TX1_ROW_BY_ROW';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => TRUE);

-- Transaction 1: Row-by-row loop running a separate lookup query for each loan
DECLARE
    v_total_exposure NUMBER := 0;
    v_rate           NUMBER;
    v_count          NUMBER := 0;
BEGIN
    FOR rec IN (
        SELECT /*+ FULL(l) */ l.loan_id, l.grade_code, l.loan_amount
        FROM loans l
        WHERE l.loan_status = 1 AND l.loan_percent_income > 0.45
    ) LOOP
        SELECT standard_int_rate INTO v_rate
        FROM loan_grades
        WHERE grade_code = rec.grade_code;

        v_total_exposure := v_total_exposure + rec.loan_amount;
        v_count := v_count + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('TX1 Processed ' || v_count || ' loans | Exposure=' || v_total_exposure);
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE;

-- Print the path to the generated trace file (.trc)
COLUMN tracefile FORMAT A110
SELECT p.tracefile
FROM v$process p
JOIN v$session s ON p.addr = s.paddr
WHERE s.audsid = SYS_CONTEXT('USERENV', 'SESSIONID');
