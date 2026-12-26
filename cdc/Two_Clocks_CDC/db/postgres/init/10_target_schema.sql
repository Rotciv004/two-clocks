-- Two Clocks, Assignment 1. Destinația primește toate cheile din MariaDB.
-- Cont exclusiv pentru laborator. Proprietarul tabelelor poate adăuga coloane.
CREATE ROLE tc_sink LOGIN PASSWORD 'cabd-lab-sink' NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT CONNECT ON DATABASE target TO tc_sink;
GRANT USAGE, CREATE ON SCHEMA public TO tc_sink;
ALTER ROLE tc_sink IN DATABASE target SET search_path = public;

SET ROLE tc_sink;
SET search_path = public;

-- Fiecare tabel are un topic separat. Verificăm cele 11 relații după sincronizare.
CREATE TABLE player (
    player_id NUMERIC(20,0) NOT NULL CHECK (player_id BETWEEN 0 AND 18446744073709551615),
    player_code VARCHAR(32) NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    birth_date DATE NOT NULL,
    CONSTRAINT pk_player PRIMARY KEY (player_id),
    CONSTRAINT uq_player_code UNIQUE (player_code)
);

CREATE TABLE coach (
    coach_id NUMERIC(20,0) NOT NULL CHECK (coach_id BETWEEN 0 AND 18446744073709551615),
    coach_code VARCHAR(32) NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    birth_date DATE NOT NULL,
    CONSTRAINT pk_coach PRIMARY KEY (coach_id),
    CONSTRAINT uq_coach_code UNIQUE (coach_code)
);

CREATE TABLE club (
    club_id NUMERIC(20,0) NOT NULL CHECK (club_id BETWEEN 0 AND 18446744073709551615),
    club_code VARCHAR(32) NOT NULL,
    CONSTRAINT pk_club PRIMARY KEY (club_id),
    CONSTRAINT uq_club_code UNIQUE (club_code)
);

CREATE TABLE season (
    season_id NUMERIC(20,0) NOT NULL CHECK (season_id BETWEEN 0 AND 18446744073709551615),
    season_name VARCHAR(32) NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    CONSTRAINT pk_season PRIMARY KEY (season_id),
    CONSTRAINT uq_season_name UNIQUE (season_name),
    CONSTRAINT ck_season_period CHECK (period_start < period_end)
);

CREATE TABLE contract (
    contract_id NUMERIC(20,0) NOT NULL CHECK (contract_id BETWEEN 0 AND 18446744073709551615),
    player_id NUMERIC(20,0) NOT NULL CHECK (player_id BETWEEN 0 AND 18446744073709551615),
    club_id NUMERIC(20,0) NOT NULL CHECK (club_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_contract PRIMARY KEY (contract_id),
    CONSTRAINT uq_contract_pair UNIQUE (player_id, club_id)
);
CREATE INDEX ix_contract_club ON contract (club_id);

CREATE TABLE head_coach_role (
    role_id NUMERIC(20,0) NOT NULL CHECK (role_id BETWEEN 0 AND 18446744073709551615),
    club_id NUMERIC(20,0) NOT NULL CHECK (club_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_head_coach_role PRIMARY KEY (role_id),
    CONSTRAINT uq_head_coach_role_club UNIQUE (club_id)
);

CREATE TABLE tx_registry (
    tx_id NUMERIC(20,0) NOT NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    tx_time TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    author VARCHAR(128) NOT NULL,
    reason TEXT NOT NULL,
    CONSTRAINT pk_tx_registry PRIMARY KEY (tx_id)
);

CREATE TABLE tx_event_tag (
    tx_id NUMERIC(20,0) NOT NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    event_code CHAR(2) NOT NULL,
    CONSTRAINT pk_tx_event_tag PRIMARY KEY (tx_id, event_code),
    CONSTRAINT ck_tx_event_tag_code CHECK (event_code IN ('E1','E2','E3','E4','E5','E6','E7','E8','E9'))
);

CREATE TABLE club_version (
    version_id NUMERIC(20,0) NOT NULL CHECK (version_id BETWEEN 0 AND 18446744073709551615),
    club_id NUMERIC(20,0) NOT NULL CHECK (club_id BETWEEN 0 AND 18446744073709551615),
    club_name VARCHAR(120) NOT NULL,
    budget_eur NUMERIC(14,2) NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL DEFAULT '9999-12-31',
    tx_from TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    tx_to TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id NUMERIC(20,0) NOT NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_club_version PRIMARY KEY (version_id),
    CONSTRAINT ck_club_version_valid CHECK (valid_from < valid_to),
    CONSTRAINT ck_club_version_tx CHECK (tx_from < tx_to),
    CONSTRAINT ck_club_version_budget CHECK (budget_eur >= 0)
);
CREATE INDEX ix_club_version_asof ON club_version (club_id, tx_to, valid_from);
CREATE INDEX ix_club_version_tx ON club_version (tx_id);

CREATE TABLE contract_version (
    version_id NUMERIC(20,0) NOT NULL CHECK (version_id BETWEEN 0 AND 18446744073709551615),
    contract_id NUMERIC(20,0) NOT NULL CHECK (contract_id BETWEEN 0 AND 18446744073709551615),
    agreement_kind VARCHAR(9) NOT NULL,
    salary_eur NUMERIC(12,2) NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL DEFAULT '9999-12-31',
    tx_from TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    tx_to TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id NUMERIC(20,0) NOT NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_contract_version PRIMARY KEY (version_id),
    CONSTRAINT ck_contract_version_valid CHECK (valid_from < valid_to),
    CONSTRAINT ck_contract_version_tx CHECK (tx_from < tx_to),
    CONSTRAINT ck_contract_version_kind CHECK (agreement_kind IN ('PERMANENT', 'LOAN')),
    CONSTRAINT ck_contract_version_salary CHECK (salary_eur >= 0)
);
CREATE INDEX ix_contract_version_asof ON contract_version (contract_id, tx_to, valid_from);
CREATE INDEX ix_contract_version_tx ON contract_version (tx_id);

CREATE TABLE head_coach_role_version (
    version_id NUMERIC(20,0) NOT NULL CHECK (version_id BETWEEN 0 AND 18446744073709551615),
    role_id NUMERIC(20,0) NOT NULL CHECK (role_id BETWEEN 0 AND 18446744073709551615),
    coach_id NUMERIC(20,0) NOT NULL CHECK (coach_id BETWEEN 0 AND 18446744073709551615),
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL DEFAULT '9999-12-31',
    tx_from TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    tx_to TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id NUMERIC(20,0) NOT NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_head_coach_role_version PRIMARY KEY (version_id),
    CONSTRAINT ck_head_coach_role_version_valid CHECK (valid_from < valid_to),
    CONSTRAINT ck_head_coach_role_version_tx CHECK (tx_from < tx_to)
);
CREATE INDEX ix_head_coach_role_version_asof ON head_coach_role_version (role_id, tx_to, valid_from);
CREATE INDEX ix_head_coach_role_version_tx ON head_coach_role_version (tx_id);
CREATE INDEX ix_head_coach_role_version_coach ON head_coach_role_version (coach_id);

CREATE TABLE query_params (
    params_id SMALLINT NOT NULL,
    valid_at DATE NOT NULL,
    known_at TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    subject_id NUMERIC(20,0) NOT NULL CHECK (subject_id BETWEEN 0 AND 18446744073709551615),
    CONSTRAINT pk_query_params PRIMARY KEY (params_id),
    CONSTRAINT ck_query_params_singleton CHECK (params_id = 1),
    CONSTRAINT ck_query_params_period CHECK (period_start < period_end)
);

CREATE TABLE tc_write_context (
    connection_id NUMERIC(20,0) NOT NULL CHECK (connection_id BETWEEN 0 AND 18446744073709551615),
    tx_id NUMERIC(20,0) NULL CHECK (tx_id BETWEEN 0 AND 18446744073709551615),
    tx_time TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    armed SMALLINT NOT NULL DEFAULT 0 CHECK (armed IN (0, 1)),
    operations INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT pk_tc_write_context PRIMARY KEY (connection_id)
);

-- Sonda va primi id și sent de la sursă. Ora sosirii aparține PostgreSQL.
CREATE TABLE latency_probe (
    id INTEGER PRIMARY KEY,
    sent TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL,
    arrived TIMESTAMP(6) WITHOUT TIME ZONE NOT NULL DEFAULT (clock_timestamp() AT TIME ZONE 'UTC')
);

RESET ROLE;
