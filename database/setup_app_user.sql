
-- ============================================================
-- TECH CHALLENGE 1 V2
-- PostgreSQL Application User Security
-- ============================================================

-- Run this script as the RDS PostgreSQL master user.
-- Execute with psql, not a generic SQL query editor.
--
-- The database must already exist.
-- No AWS deployment is performed by saving this file.

-- ============================================================
-- 1. CREATE APPLICATION ROLE
-- ============================================================

-- Create a dedicated login role without administrator access.

CREATE ROLE techchallenge1_app
WITH
    LOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOREPLICATION
    INHERIT;

-- Prompt securely for the application account password.
-- psql does not echo the entered password.

\password techchallenge1_app

-- ============================================================
-- 2. GRANT DATABASE CONNECTION
-- ============================================================

GRANT CONNECT
ON DATABASE techchallenge1
TO techchallenge1_app;

-- Ensure subsequent permissions apply to our application DB.

\connect techchallenge1

-- ============================================================
-- 3. GRANT SCHEMA ACCESS
-- ============================================================

GRANT USAGE
ON SCHEMA public
TO techchallenge1_app;

-- ============================================================
-- 4. GRANT APPLICATION DATA PERMISSIONS
-- ============================================================

-- Allow the application to read and modify table data.
-- No table ownership or schema modification permissions.

GRANT SELECT, INSERT, UPDATE, DELETE
ON ALL TABLES IN SCHEMA public
TO techchallenge1_app;

-- Allow access to sequences used by generated IDs.

GRANT USAGE, SELECT
ON ALL SEQUENCES IN SCHEMA public
TO techchallenge1_app;

-- ============================================================
-- 5. PERMISSIONS FOR FUTURE TABLES
-- ============================================================

-- Apply permissions to future objects created by postgres.

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
GRANT SELECT, INSERT, UPDATE, DELETE
ON TABLES
TO techchallenge1_app;

ALTER DEFAULT PRIVILEGES
FOR ROLE postgres
IN SCHEMA public
GRANT USAGE, SELECT
ON SEQUENCES
TO techchallenge1_app;

-- ============================================================
-- 6. VERIFY APPLICATION ROLE
-- ============================================================

SELECT
    rolname,
    rolcanlogin,
    rolsuper,
    rolcreatedb,
    rolcreaterole
FROM pg_roles
WHERE rolname = 'techchallenge1_app';
