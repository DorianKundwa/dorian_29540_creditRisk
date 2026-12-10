/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_create_user.sql - Create PDB admin user and grant DBA role
=====================================================================
*/

-- Run in SQL Developer on your SYS_CDB_ROOT connection (SYSDBA)
ALTER SESSION SET CONTAINER = tue_29540_dorian_creditrisk_db;
SHOW CON_NAME;

-- Create the PDB admin user
-- Lab convention: the password is my first name. I removed it from GitHub per Phase VII rules,
-- so replace <your_password> before running.
CREATE USER dorian_admin IDENTIFIED BY <your_password>;

-- Grant DBA role inside the PDB
GRANT DBA TO dorian_admin;

-- Confirm user creation and DBA privilege
SELECT username, account_status, created
FROM dba_users
WHERE username = 'DORIAN_ADMIN';

SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'DORIAN_ADMIN';
