/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : tx2_trace_script.sql - Transaction 2: Indexed JOIN with BULK COLLECT
=====================================================================
*/

SET SERVEROUTPUT ON;

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TX2_BULK_INDEXED';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => TRUE);

-- Transaction 2: Single set-based indexed JOIN + BULK COLLECT (minimal context switching)
DECLARE
    TYPE t_amt_tab IS TABLE OF loans.loan_amount%TYPE;
    v_amounts        t_amt_tab;
    v_total_exposure NUMBER := 0;
BEGIN
    SELECT l.loan_amount
    BULK COLLECT INTO v_amounts
    FROM loans l
    JOIN loan_grades g ON l.grade_code = g.grade_code
    WHERE l.loan_status = 1
      AND l.loan_percent_income > 0.45;

    FOR i IN 1 .. v_amounts.COUNT LOOP
        v_total_exposure := v_total_exposure + v_amounts(i);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('TX2 Processed ' || v_amounts.COUNT || ' loans | Exposure=' || v_total_exposure);
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE;

-- Print exact path to Transaction 2 trace file (.trc)
COLUMN tracefile FORMAT A110
SELECT p.tracefile
FROM v$process p
JOIN v$session s ON p.addr = s.paddr
WHERE s.audsid = SYS_CONTEXT('USERENV', 'SESSIONID');
