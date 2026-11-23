/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 04_archive_log.sql - Check and enable CDB ARCHIVELOG mode
=====================================================================
*/

/*
Why I had to enable ARCHIVELOG mode at the CDB level:
In Oracle multitenant, my PDB doesn't have its own redo log files or control files. 
Every PDB inside the container writes changes to the same shared redo stream. 
Because of this shared architecture, archive logging cannot be turned on for just 
one PDB—it must be configured for the entire CDB (CDB$ROOT) by SYSDBA and requires 
a restart.
*/

-- Run on your LOCAL Oracle 21c XE installation in SQL*Plus as SYSDBA
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME;

-- 1. Check current archive log mode
SELECT name, log_mode, open_mode FROM v$database;
ARCHIVE LOG LIST;

-- 2. Enable ARCHIVELOG mode (local installation only)
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

-- 3. Confirm ARCHIVELOG mode is enabled and PDB auto-opened via saved state
ARCHIVE LOG LIST;
SELECT name, log_mode, open_mode FROM v$database;
SELECT name, open_mode
FROM v$pdbs
WHERE LOWER(name) = 'tue_29540_dorian_creditrisk_db';
