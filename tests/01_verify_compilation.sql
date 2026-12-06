/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_verify_compilation.sql - Verify all PL/SQL objects are VALID
=====================================================================
*/

SHOW USER;
SHOW CON_NAME;

-- Check that every function, procedure, and package compiled as VALID
SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
ORDER BY object_type, object_name;

-- Confirm zero compilation errors exist
SELECT COUNT(*) AS compilation_error_count
FROM user_errors;

SELECT name, type, line, text
FROM user_errors
ORDER BY name, sequence;
