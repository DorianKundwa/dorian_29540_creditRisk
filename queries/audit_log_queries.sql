/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : audit_log_queries.sql - Audit log inspection & summary reports
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- 1. Full timeline of all ALLOWED and DENIED attempts
SELECT audit_id,
       db_user,
       TO_CHAR(event_time, 'YYYY-MM-DD HH24:MI:SS') AS event_time,
       table_name,
       operation_type,
       result_status,
       affected_id,
       reason_details
FROM security_audit_log
ORDER BY audit_id DESC;

-- 2. Count of ALLOWED vs. DENIED operations grouped by user and table
SELECT db_user,
       table_name,
       operation_type,
       result_status,
       COUNT(*) AS attempt_count
FROM security_audit_log
GROUP BY db_user, table_name, operation_type, result_status
ORDER BY table_name, result_status;

-- 3. Blocked attempts only (weekdays, public holidays, and SQL injection attempts)
SELECT audit_id,
       db_user,
       TO_CHAR(event_time, 'YYYY-MM-DD HH24:MI:SS') AS event_time,
       table_name,
       operation_type,
       reason_details
FROM security_audit_log
WHERE result_status = 'DENIED'
ORDER BY audit_id DESC;
