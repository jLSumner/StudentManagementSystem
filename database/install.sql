-- =============================================================
-- Student Management System — Master Install Script
-- Run this file to build the full database from scratch.
-- Usage:  mysql -u root -p < install.sql
-- =============================================================

SOURCE 01_schema.sql;
SOURCE 02_triggers.sql;
SOURCE 03_stored_procs.sql;
SOURCE 04_views.sql;
SOURCE 05_seed_data.sql;

SELECT 'Installation complete.' AS status;
