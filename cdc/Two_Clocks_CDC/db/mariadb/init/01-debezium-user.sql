-- Local, isolated Compose network only. No database or table creation here.
USE two_clocks;

CREATE USER 'debezium'@'%' IDENTIFIED BY 'dbz';
GRANT SELECT ON `two\_clocks`.* TO 'debezium'@'%';
GRANT RELOAD, SHOW DATABASES, REPLICATION SLAVE, BINLOG MONITOR
    ON *.* TO 'debezium'@'%';

CREATE USER 'app'@'%' IDENTIFIED BY 'app';
