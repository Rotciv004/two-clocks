-- Runs once, on first start of the PostgreSQL container, connected to database `target`.
-- Debezium role for the reverse direction (PostgreSQL as source).
CREATE ROLE debezium WITH LOGIN REPLICATION PASSWORD 'dbz';
GRANT USAGE ON SCHEMA public TO debezium;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO debezium;

-- Source database for the reverse direction: a PostgreSQL Assignment 1 goes here.
CREATE DATABASE university;
