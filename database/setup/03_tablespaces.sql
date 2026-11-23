/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 03_tablespaces.sql - Create data, index, temp tablespaces & assign quotas
=====================================================================
*/

-- Run in SQL Developer on your dorian_creditrisk_pdb connection (as dorian_admin)
SHOW CON_NAME;

-- 1. Data tablespace: 100M, AUTOEXTEND ON NEXT 10M MAXSIZE 1G
CREATE TABLESPACE creditrisk_data
    DATAFILE 'C:\APP\ADMIN\PRODUCT\21C\ORADATA\XE\TUE_29540_DORIAN_CREDITRISK_DB\creditrisk_data01.dbf'
    SIZE 100M
    AUTOEXTEND ON NEXT 10M MAXSIZE 1G
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

-- 2. Index tablespace: 50M, AUTOEXTEND ON NEXT 10M MAXSIZE 500M
CREATE TABLESPACE creditrisk_idx
    DATAFILE 'C:\APP\ADMIN\PRODUCT\21C\ORADATA\XE\TUE_29540_DORIAN_CREDITRISK_DB\creditrisk_idx01.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 10M MAXSIZE 500M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

-- 3. Temporary tablespace: 50M, AUTOEXTEND ON NEXT 10M MAXSIZE 500M
CREATE TEMPORARY TABLESPACE creditrisk_temp
    TEMPFILE 'C:\APP\ADMIN\PRODUCT\21C\ORADATA\XE\TUE_29540_DORIAN_CREDITRISK_DB\creditrisk_temp01.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- 4. Set default & temporary tablespaces and unlimited quotas for dorian_admin
ALTER USER dorian_admin
    DEFAULT TABLESPACE creditrisk_data
    TEMPORARY TABLESPACE creditrisk_temp
    QUOTA UNLIMITED ON creditrisk_data
    QUOTA UNLIMITED ON creditrisk_idx;
