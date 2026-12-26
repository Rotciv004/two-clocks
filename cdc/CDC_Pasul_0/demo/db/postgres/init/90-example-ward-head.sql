-- Smoke-test target schema, PostgreSQL 17 dialect. Same tables, no data: the data
-- arrives through Debezium. No foreign keys here on purpose: during the snapshot the
-- sink may write a child row before its parent (INSTRUCTIONS.md, step 3).
CREATE TABLE IF NOT EXISTS tx_registry (
    tx_id    BIGINT        NOT NULL PRIMARY KEY,
    tx_time  TIMESTAMP(6)  NOT NULL,
    author   VARCHAR(50)   NOT NULL,
    reason   VARCHAR(200)  NOT NULL
);

CREATE TABLE IF NOT EXISTS ward (
    ward_id  INT          NOT NULL PRIMARY KEY,
    code     VARCHAR(10)  NOT NULL
);

CREATE TABLE IF NOT EXISTS ward_head_version (
    version_id  BIGINT        NOT NULL PRIMARY KEY,
    ward_id     INT           NOT NULL,
    doctor      VARCHAR(50)   NOT NULL,
    valid_from  DATE          NOT NULL,
    valid_to    DATE          NOT NULL,
    tx_from     TIMESTAMP(6)  NOT NULL,
    tx_to       TIMESTAMP(6)  NOT NULL,
    tx_id       BIGINT        NOT NULL,
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);
CREATE INDEX IF NOT EXISTS ix_whv_asof ON ward_head_version (ward_id, tx_to, valid_from);
