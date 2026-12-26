-- PLACE ONE STUDENT'S ASSIGNMENT 1 SCRIPTS HERE:
--   01_schema.sql  -> copy into this folder as 10_schema.sql (add `USE university;` at the top)
--   02_data.sql    -> copy as 11_data.sql (initial load, event E1)
-- Init scripts run in alphabetical order, once, on the first start.
-- The timeline (03_timeline.sql) is NOT loaded here: it is replayed later,
-- while Debezium is capturing, so that every event becomes a change record.
--
-- Until you add your scripts, the smoke-test schema in 90-example-ward-head.sql is
-- created. Delete that file when you add your own.
USE university;
