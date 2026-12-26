-- Smoke-test schema: the ward-head example from lecture 1, bitemporal, MySQL 8 dialect.
-- Replace with the student's Assignment 1 schema (10_schema.sql / 11_data.sql).
USE university;

CREATE TABLE IF NOT EXISTS tx_registry (
    tx_id    BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    tx_time  DATETIME(6)  NOT NULL,
    author   VARCHAR(50)  NOT NULL,
    reason   VARCHAR(200) NOT NULL
);

CREATE TABLE IF NOT EXISTS ward (
    ward_id  INT          NOT NULL PRIMARY KEY,
    code     VARCHAR(10)  NOT NULL
);

CREATE TABLE IF NOT EXISTS ward_head_version (
    version_id  BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    ward_id     INT          NOT NULL,
    doctor      VARCHAR(50)  NOT NULL,
    valid_from  DATE         NOT NULL,
    valid_to    DATE         NOT NULL DEFAULT '9999-12-31',
    tx_from     DATETIME(6)  NOT NULL,
    tx_to       DATETIME(6)  NOT NULL DEFAULT '9999-12-31 23:59:59',
    tx_id       BIGINT       NOT NULL,
    FOREIGN KEY (ward_id) REFERENCES ward (ward_id),
    FOREIGN KEY (tx_id)   REFERENCES tx_registry (tx_id),
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to),
    INDEX ix_whv_asof (ward_id, tx_to, valid_from)
);

-- E1: initial load, 2 Jan 09:00 — Rusu heads W1
INSERT INTO ward (ward_id, code) VALUES (1, 'W1');
INSERT INTO tx_registry (tx_time, author, reason) VALUES ('2026-01-02 09:00:00', 'init', 'go-live');
INSERT INTO ward_head_version (ward_id, doctor, valid_from, tx_from, tx_id)
VALUES (1, 'Rusu', '2026-01-02', '2026-01-02 09:00:00', 1);
