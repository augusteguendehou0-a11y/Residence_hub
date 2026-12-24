-- Run from the project folder: mysql -u root -p -t < run_all.sql
-- CAUTION: this deletes and recreates the residencehub_project database.
SOURCE sql/01_schema.sql;
SOURCE sql/02_triggers_procedures.sql;
SOURCE sql/03_views.sql;
SOURCE sql/04_seed_data.sql;
SOURCE sql/05_queries.sql;
SOURCE sql/06_demo_tests.sql;
