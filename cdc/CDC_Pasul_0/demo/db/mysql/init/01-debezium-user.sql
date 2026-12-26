-- Runs once, on first start of the MySQL container.
-- Replication user for Debezium (least privilege for the MySQL connector).
CREATE USER IF NOT EXISTS 'debezium'@'%' IDENTIFIED BY 'dbz';
GRANT SELECT, RELOAD, SHOW DATABASES, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'debezium'@'%';

-- Application user used to replay the Assignment 1 timeline (keeps root out of scripts).
CREATE USER IF NOT EXISTS 'app'@'%' IDENTIFIED BY 'app';
GRANT ALL PRIVILEGES ON university.* TO 'app'@'%';

-- Target database for the reverse direction (PostgreSQL -> MySQL).
CREATE DATABASE IF NOT EXISTS target;
GRANT ALL PRIVILEGES ON target.* TO 'app'@'%';
FLUSH PRIVILEGES;
