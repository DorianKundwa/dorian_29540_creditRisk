/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 05_verify.sql - Verify PDB, admin user, tablespaces, and archive log mode
=====================================================================
*/

SET LINESIZE 200
SET PAGESIZE 100
COLUMN pdb_name             FORMAT A32
COLUMN username             FORMAT A18
COLUMN default_tablespace   FORMAT A20
COLUMN temporary_tablespace FORMAT A20
COLUMN tablespace_name      FORMAT A20
COLUMN autoextensible       FORMAT A5
COLUMN log_mode             FORMAT A15

-- Run on connection: dorian_creditrisk_pdb (press F5 in SQL Developer)

-- Timestamp, current user, and current PDB
SELECT TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS verification_time,
       USER AS current_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM dual;

-- 1. Confirm PDB exists and is OPEN
SELECT con_id, name AS pdb_name, open_mode
FROM v$pdbs;

-- 2. Confirm admin user's default & temporary tablespaces + unlimited quotas
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'DORIAN_ADMIN';

SELECT username,
       tablespace_name,
       CASE WHEN max_bytes = -1 THEN 'UNLIMITED'
            ELSE TO_CHAR(ROUND(max_bytes / 1024 / 1024, 2)) || ' MB'
       END AS quota_limit
FROM dba_ts_quotas
WHERE username = 'DORIAN_ADMIN'
ORDER BY tablespace_name;

-- 3. Confirm permanent tablespaces (size, autoextend, next increment, max size)
SELECT tablespace_name,
       ROUND(bytes / 1024 / 1024, 2) AS size_mb,
       autoextensible,
       ROUND((increment_by * (SELECT value FROM v$parameter WHERE name = 'db_block_size')) / 1024 / 1024, 2) AS next_mb,
       ROUND(maxbytes / 1024 / 1024, 2) AS max_mb
FROM dba_data_files
WHERE tablespace_name IN ('CREDITRISK_DATA', 'CREDITRISK_IDX')
ORDER BY tablespace_name;

-- Confirm temporary tablespace (size, autoextend, next increment, max size)
SELECT tablespace_name,
       ROUND(bytes / 1024 / 1024, 2) AS size_mb,
       autoextensible,
       ROUND((increment_by * (SELECT value FROM v$parameter WHERE name = 'db_block_size')) / 1024 / 1024, 2) AS next_mb,
       ROUND(maxbytes / 1024 / 1024, 2) AS max_mb
FROM dba_temp_files
WHERE tablespace_name = 'CREDITRISK_TEMP';

-- 4. Confirm archive log mode of the database
SELECT name AS db_name, log_mode, open_mode
FROM v$database;
