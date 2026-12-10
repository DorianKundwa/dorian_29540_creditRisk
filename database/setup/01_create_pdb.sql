/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_create_pdb.sql - Create, open, and save PDB state
=====================================================================
*/

-- Confirm you are connected to CDB$ROOT as SYS (SYSDBA)
SHOW CON_NAME;

-- 1. Create the pluggable database from PDB$SEED
-- Replace <your_password> with your own password before running (I never commit real passwords to GitHub)
CREATE PLUGGABLE DATABASE tue_29540_dorian_creditrisk_db
    ADMIN USER pdb_seed_admin IDENTIFIED BY <your_password>
    ROLES = (DBA)
    FILE_NAME_CONVERT = (
        'C:\APP\ADMIN\PRODUCT\21C\ORADATA\XE\PDBSEED\',
        'C:\APP\ADMIN\PRODUCT\21C\ORADATA\XE\TUE_29540_DORIAN_CREDITRISK_DB\'
    );

-- 2. Open the PDB in READ WRITE mode
ALTER PLUGGABLE DATABASE tue_29540_dorian_creditrisk_db OPEN;

-- 3. Save PDB state so it opens automatically after a restart
ALTER PLUGGABLE DATABASE tue_29540_dorian_creditrisk_db SAVE STATE;

-- 4. Verify the PDB is open and its state is saved
SELECT con_id, name, open_mode
FROM v$pdbs
WHERE LOWER(name) = 'tue_29540_dorian_creditrisk_db';

SELECT con_name, state
FROM dba_pdb_saved_states
WHERE LOWER(con_name) = 'tue_29540_dorian_creditrisk_db';
