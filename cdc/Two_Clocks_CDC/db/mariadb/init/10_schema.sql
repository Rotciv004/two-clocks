USE two_clocks;
SET SESSION character_set_collations='utf8mb4=utf8mb4_unicode_ci';
-- Two Clocks / Part A. DESTRUCTIVE object recreation in the client-selected database.
-- Never run on an existing populated main database. DDL commits implicitly.
SET
NAMES utf8mb4;

SET
SESSION time_zone = '+00:00';

SET
SESSION sql_mode = 'STRICT_ALL_TABLES,NO_ZERO_DATE,NO_ZERO_IN_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

DROP VIEW IF EXISTS v_integrity_violations;

DROP TABLE IF EXISTS tc_write_context;
DROP TABLE IF EXISTS tx_event_tag;

DROP TABLE IF EXISTS head_coach_role_version;

DROP TABLE IF EXISTS contract_version;

DROP TABLE IF EXISTS club_version;

DROP TABLE IF EXISTS query_params;

DROP TABLE IF EXISTS head_coach_role;

DROP TABLE IF EXISTS contract;

DROP TABLE IF EXISTS season;

DROP TABLE IF EXISTS club;

DROP TABLE IF EXISTS coach;

DROP TABLE IF EXISTS player;

DROP TABLE IF EXISTS tx_registry;

DROP FUNCTION IF EXISTS fn_effective_time;

CREATE TABLE player (
  player_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  player_code VARCHAR(32) NOT NULL,
  full_name VARCHAR(120) NOT NULL,
  birth_date DATE NOT NULL,
  CONSTRAINT pk_player PRIMARY KEY (player_id),
  CONSTRAINT uq_player_code UNIQUE (player_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE coach (
  coach_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  coach_code VARCHAR(32) NOT NULL,
  full_name VARCHAR(120) NOT NULL,
  birth_date DATE NOT NULL,
  CONSTRAINT pk_coach PRIMARY KEY (coach_id),
  CONSTRAINT uq_coach_code UNIQUE (coach_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE club (
  club_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  club_code VARCHAR(32) NOT NULL,
  CONSTRAINT pk_club PRIMARY KEY (club_id),
  CONSTRAINT uq_club_code UNIQUE (club_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE season (
  season_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  season_name VARCHAR(32) NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  CONSTRAINT pk_season PRIMARY KEY (season_id),
  CONSTRAINT uq_season_name UNIQUE (season_name),
  CONSTRAINT ck_season_period CHECK (period_start < period_end)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE contract (
  contract_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  player_id BIGINT UNSIGNED NOT NULL,
  club_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_contract PRIMARY KEY (contract_id),
  CONSTRAINT uq_contract_pair UNIQUE (player_id, club_id),
  INDEX ix_contract_club (club_id),
  CONSTRAINT fk_contract_player_id FOREIGN KEY (player_id) REFERENCES player (player_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT,
		CONSTRAINT fk_contract_club_id FOREIGN KEY (club_id) REFERENCES club (club_id) ON
		DELETE
			RESTRICT ON
			UPDATE
				RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE head_coach_role (
  role_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  club_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_head_coach_role PRIMARY KEY (role_id),
  CONSTRAINT uq_head_coach_role_club UNIQUE (club_id),
  CONSTRAINT fk_head_coach_role_club_id FOREIGN KEY (club_id) REFERENCES club (club_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE tx_registry (
  tx_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  tx_time DATETIME(6) NOT NULL,
  author VARCHAR(128) NOT NULL,
  reason TEXT NOT NULL,
  CONSTRAINT pk_tx_registry PRIMARY KEY (tx_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE tx_event_tag (
  tx_id BIGINT UNSIGNED NOT NULL,
  event_code CHAR(2) NOT NULL,
  CONSTRAINT pk_tx_event_tag PRIMARY KEY (tx_id, event_code),
  CONSTRAINT fk_tx_event_tag_tx_id FOREIGN KEY (tx_id) REFERENCES tx_registry (tx_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT,
		CONSTRAINT ck_tx_event_tag_code CHECK (event_code IN ('E1', 'E2', 'E3', 'E4', 'E5', 'E6', 'E7', 'E8', 'E9'))
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE club_version (
  version_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  club_id BIGINT UNSIGNED NOT NULL,
  club_name VARCHAR(120) NOT NULL,
  budget_eur DECIMAL(14, 2) NOT NULL,
  valid_from DATE NOT NULL,
  valid_to DATE NOT NULL DEFAULT '9999-12-31',
  tx_from DATETIME(6) NOT NULL,
  tx_to DATETIME(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
  tx_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_club_version PRIMARY KEY (version_id),
  INDEX ix_club_version_asof (club_id,
tx_to,
valid_from),
  INDEX ix_club_version_tx (tx_id),
  CONSTRAINT fk_club_version_club_id FOREIGN KEY (club_id) REFERENCES club (club_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT,
		CONSTRAINT fk_club_version_tx_id FOREIGN KEY (tx_id) REFERENCES tx_registry (tx_id) ON
		DELETE
			RESTRICT ON
			UPDATE
				RESTRICT,
				CONSTRAINT ck_club_version_valid CHECK (valid_from < valid_to),
				CONSTRAINT ck_club_version_tx CHECK (tx_from < tx_to),
				CONSTRAINT ck_club_version_budget CHECK (budget_eur >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE contract_version (
  version_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  contract_id BIGINT UNSIGNED NOT NULL,
  agreement_kind VARCHAR(9) NOT NULL,
  salary_eur DECIMAL(12, 2) NOT NULL,
  valid_from DATE NOT NULL,
  valid_to DATE NOT NULL DEFAULT '9999-12-31',
  tx_from DATETIME(6) NOT NULL,
  tx_to DATETIME(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
  tx_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_contract_version PRIMARY KEY (version_id),
  INDEX ix_contract_version_asof (contract_id,
tx_to,
valid_from),
  INDEX ix_contract_version_tx (tx_id),
  CONSTRAINT fk_contract_version_contract_id FOREIGN KEY (contract_id) REFERENCES contract (contract_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT,
		CONSTRAINT fk_contract_version_tx_id FOREIGN KEY (tx_id) REFERENCES tx_registry (tx_id) ON
		DELETE
			RESTRICT ON
			UPDATE
				RESTRICT,
				CONSTRAINT ck_contract_version_valid CHECK (valid_from < valid_to),
				CONSTRAINT ck_contract_version_tx CHECK (tx_from < tx_to),
				CONSTRAINT ck_contract_version_kind CHECK (agreement_kind IN ('PERMANENT', 'LOAN')),
  CONSTRAINT ck_contract_version_salary CHECK (salary_eur >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE head_coach_role_version (
  version_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  role_id BIGINT UNSIGNED NOT NULL,
  coach_id BIGINT UNSIGNED NOT NULL,
  valid_from DATE NOT NULL,
  valid_to DATE NOT NULL DEFAULT '9999-12-31',
  tx_from DATETIME(6) NOT NULL,
  tx_to DATETIME(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
  tx_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_head_coach_role_version PRIMARY KEY (version_id),
  INDEX ix_head_coach_role_version_asof (role_id,
tx_to,
valid_from),
  INDEX ix_head_coach_role_version_tx (tx_id),
  CONSTRAINT fk_head_coach_role_version_role_id FOREIGN KEY (role_id) REFERENCES head_coach_role (role_id) ON
DELETE
	RESTRICT ON
	UPDATE
		RESTRICT,
		CONSTRAINT fk_head_coach_role_version_tx_id FOREIGN KEY (tx_id) REFERENCES tx_registry (tx_id) ON
		DELETE
			RESTRICT ON
			UPDATE
				RESTRICT,
				CONSTRAINT ck_head_coach_role_version_valid CHECK (valid_from < valid_to),
				CONSTRAINT ck_head_coach_role_version_tx CHECK (tx_from < tx_to),
				INDEX ix_head_coach_role_version_coach (coach_id),
				CONSTRAINT fk_head_coach_role_version_coach_id FOREIGN KEY (coach_id) REFERENCES coach (coach_id) ON
				DELETE
					RESTRICT ON
					UPDATE
						RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

CREATE TABLE query_params (
  params_id TINYINT UNSIGNED NOT NULL,
  valid_at DATE NOT NULL,
  known_at DATETIME(6) NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  CONSTRAINT pk_query_params PRIMARY KEY (params_id),
  CONSTRAINT ck_query_params_singleton CHECK (params_id = 1),
  CONSTRAINT ck_query_params_period CHECK (period_start < period_end)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

INSERT
	INTO
	query_params
VALUES (1,
'2026-03-02',
'2026-03-16 12:00:00.000000',
'2025-07-01',
'2026-07-01',
1);

DELIMITER $$
-- @sim_now is NULL/unset or a canonical UTC datetime with 0..6 fractional digits.
CREATE FUNCTION fn_effective_time() RETURNS DATETIME(6)
NOT DETERMINISTIC NO SQL SQL SECURITY INVOKER
BEGIN
	DECLARE v_text VARCHAR(128);

DECLARE v_time DATETIME(6);

DECLARE v_day INT;

DECLARE EXIT HANDLER FOR SQLWARNING,
SQLEXCEPTION
    SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOCK: invalid or future @sim_now';

IF @sim_now IS NULL THEN RETURN UTC_TIMESTAMP(6);
END IF;

SET
v_text = CAST(@sim_now AS CHAR);

IF v_text NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,6})?$'
  THEN SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOCK';
END IF;

SET
v_time = CAST(v_text AS DATETIME(6));

SET
v_day = CAST(SUBSTRING(v_text, 9, 2) AS UNSIGNED);

IF v_time IS NULL
OR YEAR(v_time) < 1000
OR MONTH(v_time) = 0
OR v_day < 1
OR LAST_DAY(v_time) IS NULL
OR v_day > DAY(LAST_DAY(v_time))
OR v_time > UTC_TIMESTAMP(6)
  THEN SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOCK';
END IF;

RETURN v_time;

END$$
DELIMITER ;

-- BEGIN GENERATED A1 API
-- A1 source of truth. Embedded byte-identically in 01 and 06 at build time.
-- Deployment: application gets EXECUTE on sp_* public API, SELECT, and
-- query_params UPDATE only. No direct DML/DDL/TEMPORARY privilege on context,
-- versions, registry or tags; no EXECUTE on tc_* internal helpers.
SET SESSION character_set_collations='utf8mb4=utf8mb4_unicode_ci';
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET SESSION time_zone='+00:00';
CREATE TABLE IF NOT EXISTS tc_write_context (
 connection_id BIGINT UNSIGNED PRIMARY KEY,
 tx_id BIGINT UNSIGNED NULL,
 tx_time DATETIME(6) NOT NULL,
 armed BOOLEAN NOT NULL DEFAULT FALSE,
 operations INT NOT NULL DEFAULT 0
) ENGINE=InnoDB;
DELIMITER $$
CREATE OR REPLACE PROCEDURE sp_abort_event()
SQL SECURITY DEFINER
BEGIN
 ROLLBACK;
 DO RELEASE_LOCK(CONCAT(DATABASE(),':tc_api'));
 SET @write_tx_id=NULL;
END$$
CREATE OR REPLACE PROCEDURE tc_require_context()
SQL SECURITY DEFINER
BEGIN
 IF NOT @@in_transaction OR NOT EXISTS(SELECT 1 FROM tc_write_context
 WHERE connection_id=CONNECTION_ID() AND tx_id IS NOT NULL AND armed=FALSE) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: begin an event first'; END IF;
END$$
CREATE OR REPLACE PROCEDURE sp_begin_event(IN p_author VARCHAR(128),IN p_reason TEXT,IN p_tags VARCHAR(64))
SQL SECURITY DEFINER
BEGIN
 DECLARE v_time DATETIME(6); DECLARE owns_event BOOLEAN DEFAULT FALSE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN IF owns_event THEN CALL sp_abort_event(); END IF; RESIGNAL; END;
 IF @@in_transaction THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_TRANSACTION: API owns the event transaction'; END IF;
 IF p_author IS NULL OR TRIM(p_author)='' OR p_reason IS NULL OR TRIM(p_reason)='' OR
 p_tags IS NULL OR p_tags NOT REGEXP '^E[1-9](,E[1-9])*$' THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_METADATA: author/reason/tags required'; END IF;
 IF GET_LOCK(CONCAT(DATABASE(),':tc_api'),30)<>1 THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_LOCK: event lock timeout'; END IF;
 SET owns_event=TRUE;
 START TRANSACTION;
 -- Named DB mutex protects E1 and new anchors too; existing anchors lock in
 -- club/player/coach/contract/role order, increasing PK within each family.
 BEGIN
  DECLARE k BIGINT; DECLARE finished BOOLEAN DEFAULT FALSE;
  DECLARE clubs CURSOR FOR SELECT club_id FROM club ORDER BY club_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
  OPEN clubs; lock_clubs: LOOP FETCH clubs INTO k; IF finished THEN LEAVE lock_clubs; END IF; END LOOP; CLOSE clubs;
 END;
 BEGIN
  DECLARE k BIGINT; DECLARE finished BOOLEAN DEFAULT FALSE;
  DECLARE players CURSOR FOR SELECT player_id FROM player ORDER BY player_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
  OPEN players; lock_players: LOOP FETCH players INTO k; IF finished THEN LEAVE lock_players; END IF; END LOOP; CLOSE players;
 END;
 BEGIN
  DECLARE k BIGINT; DECLARE finished BOOLEAN DEFAULT FALSE;
  DECLARE coaches CURSOR FOR SELECT coach_id FROM coach ORDER BY coach_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
  OPEN coaches; lock_coaches: LOOP FETCH coaches INTO k; IF finished THEN LEAVE lock_coaches; END IF; END LOOP; CLOSE coaches;
 END;
 BEGIN
  DECLARE k BIGINT; DECLARE finished BOOLEAN DEFAULT FALSE;
  DECLARE contracts CURSOR FOR SELECT contract_id FROM contract ORDER BY contract_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
  OPEN contracts; lock_contracts: LOOP FETCH contracts INTO k; IF finished THEN LEAVE lock_contracts; END IF; END LOOP; CLOSE contracts;
 END;
 BEGIN
  DECLARE k BIGINT; DECLARE finished BOOLEAN DEFAULT FALSE;
  DECLARE roles CURSOR FOR SELECT role_id FROM head_coach_role ORDER BY role_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
  OPEN roles; lock_roles: LOOP FETCH roles INTO k; IF finished THEN LEAVE lock_roles; END IF; END LOOP; CLOSE roles;
 END;
 SET v_time=fn_effective_time();
 IF EXISTS(SELECT 1 FROM tx_registry WHERE tx_time>=v_time) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_ORDER: strictly increasing event time required'; END IF;
 INSERT INTO tc_write_context VALUES(CONNECTION_ID(),NULL,v_time,TRUE,0);
 INSERT INTO tx_registry(tx_time,author,reason) VALUES(v_time,p_author,p_reason);
 SET @write_tx_id=LAST_INSERT_ID();
 UPDATE tc_write_context SET tx_id=@write_tx_id WHERE connection_id=CONNECTION_ID();
 tags: WHILE LENGTH(p_tags)>0 DO
  INSERT INTO tx_event_tag VALUES(@write_tx_id,SUBSTRING_INDEX(p_tags,',',1));
  SET p_tags=IF(LOCATE(',',p_tags),SUBSTRING(p_tags,LOCATE(',',p_tags)+1),'');
 END WHILE;
 UPDATE tc_write_context SET armed=FALSE WHERE connection_id=CONNECTION_ID();
END$$
CREATE OR REPLACE PROCEDURE sp_commit_event()
SQL SECURITY DEFINER
BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context();
 IF EXISTS(SELECT 1 FROM v_integrity_violations) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_INTEGRITY: Q0 violation, entire event rolled back'; END IF;
 IF (SELECT operations FROM tc_write_context WHERE connection_id=CONNECTION_ID())=0 THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_EMPTY: event has no facts'; END IF;
 DELETE FROM tc_write_context WHERE connection_id=CONNECTION_ID();
 COMMIT;
 DO RELEASE_LOCK(CONCAT(DATABASE(),':tc_api'));
 SET @write_tx_id=NULL;
END$$
CREATE OR REPLACE PROCEDURE tc_resolve(IN f VARCHAR(16),IN club_code_arg VARCHAR(32),IN subject_code VARCHAR(32),IN create_anchor BOOLEAN,OUT anchor BIGINT,OUT subject BIGINT)
SQL SECURITY DEFINER
BEGIN
 DECLARE club_key BIGINT;
 SET club_key=(SELECT club_id FROM club WHERE club_code=club_code_arg),anchor=NULL,subject=NULL;
 IF club_key IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_KEY: unknown club'; END IF;
 CASE f
 WHEN 'CLUB' THEN SET anchor=club_key;
 WHEN 'CONTRACT' THEN
  SET subject=(SELECT player_id FROM player WHERE player_code=subject_code);
  IF subject IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_KEY: unknown player'; END IF;
  IF create_anchor THEN INSERT INTO contract(player_id,club_id) VALUES(subject,club_key) ON DUPLICATE KEY UPDATE contract_id=contract_id; END IF;
  SET anchor=(SELECT contract_id FROM contract WHERE player_id=subject AND club_id=club_key);
 WHEN 'ROLE' THEN
  IF create_anchor THEN INSERT INTO head_coach_role(club_id) VALUES(club_key) ON DUPLICATE KEY UPDATE role_id=role_id; END IF;
  SET anchor=(SELECT role_id FROM head_coach_role WHERE club_id=club_key);
  IF subject_code IS NOT NULL THEN SET subject=(SELECT coach_id FROM coach WHERE coach_code=subject_code);
   IF subject IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_KEY: unknown coach'; END IF; END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_FAMILY: CLUB, CONTRACT or ROLE only';
 END CASE;
 IF anchor IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_KEY: missing anchor'; END IF;
END$$
CREATE OR REPLACE PROCEDURE tc_store(IN f VARCHAR(16),IN a BIGINT,IN s BIGINT,IN vf DATE,IN vt DATE,IN kind VARCHAR(9),IN amount DECIMAL(14,2),IN label VARCHAR(120))
SQL SECURITY DEFINER
BEGIN
 DECLARE t DATETIME(6); DECLARE x BIGINT;
 SELECT tx_time,tx_id INTO t,x FROM tc_write_context WHERE connection_id=CONNECTION_ID();
 IF vf IS NULL OR vt IS NULL OR vf>=vt THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_PERIOD: invalid VT'; END IF;
 UPDATE tc_write_context SET armed=TRUE WHERE connection_id=CONNECTION_ID();
 CASE f
 WHEN 'CLUB' THEN INSERT INTO club_version(club_id,club_name,budget_eur,valid_from,valid_to,tx_from,tx_to,tx_id) VALUES(a,label,amount,vf,vt,t,'9999-12-31 23:59:59.999999',x);
 WHEN 'CONTRACT' THEN INSERT INTO contract_version(contract_id,agreement_kind,salary_eur,valid_from,valid_to,tx_from,tx_to,tx_id) VALUES(a,kind,amount,vf,vt,t,'9999-12-31 23:59:59.999999',x);
 WHEN 'ROLE' THEN INSERT INTO head_coach_role_version(role_id,coach_id,valid_from,valid_to,tx_from,tx_to,tx_id) VALUES(a,s,vf,vt,t,'9999-12-31 23:59:59.999999',x);
 END CASE;
 UPDATE tc_write_context SET armed=FALSE,operations=operations+1 WHERE connection_id=CONNECTION_ID();
END$$
CREATE OR REPLACE PROCEDURE tc_close(IN f VARCHAR(16),IN v BIGINT)
SQL SECURITY DEFINER
BEGIN
 DECLARE t DATETIME(6);
 SET t=(SELECT tx_time FROM tc_write_context WHERE connection_id=CONNECTION_ID());
 UPDATE tc_write_context SET armed=TRUE WHERE connection_id=CONNECTION_ID();
 CASE f
 WHEN 'CLUB' THEN UPDATE club_version SET tx_to=t WHERE version_id=v AND tx_to='9999-12-31 23:59:59.999999';
 WHEN 'CONTRACT' THEN UPDATE contract_version SET tx_to=t WHERE version_id=v AND tx_to='9999-12-31 23:59:59.999999';
 WHEN 'ROLE' THEN UPDATE head_coach_role_version SET tx_to=t WHERE version_id=v AND tx_to='9999-12-31 23:59:59.999999';
 END CASE;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_STALE: one open belief required'; END IF;
 UPDATE tc_write_context SET armed=FALSE,operations=operations+1 WHERE connection_id=CONNECTION_ID();
END$$
CREATE OR REPLACE PROCEDURE sp_assert_fact(IN f VARCHAR(16),IN c VARCHAR(32),IN s VARCHAR(32),IN vf DATE,IN vt DATE,IN kind VARCHAR(9),IN amount DECIMAL(14,2),IN label VARCHAR(120))
SQL SECURITY DEFINER
BEGIN
 DECLARE a BIGINT; DECLARE sub BIGINT; DECLARE n INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context(); CALL tc_resolve(f,c,s,TRUE,a,sub);
 SELECT COUNT(*) INTO n FROM (
 SELECT valid_from,valid_to FROM club_version WHERE f='CLUB' AND club_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT valid_from,valid_to FROM contract_version WHERE f='CONTRACT' AND contract_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT valid_from,valid_to FROM head_coach_role_version WHERE f='ROLE' AND role_id=a AND tx_to='9999-12-31 23:59:59.999999') old
 WHERE old.valid_from<vt AND vf<old.valid_to;
 IF n<>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_OVERLAP: current VT already asserted'; END IF;
 CALL tc_store(f,a,sub,vf,vt,kind,amount,label);
END$$
CREATE OR REPLACE PROCEDURE sp_correct_fact(IN f VARCHAR(16),IN c VARCHAR(32),IN s VARCHAR(32),IN vf DATE,IN vt DATE,IN kind VARCHAR(9),IN amount DECIMAL(14,2),IN label VARCHAR(120))
SQL SECURITY DEFINER
BEGIN
 DECLARE a BIGINT; DECLARE sub BIGINT; DECLARE v BIGINT; DECLARE oldsub BIGINT;
 DECLARE oldf DATE; DECLARE oldt DATE; DECLARE covered DATE; DECLARE oldkind VARCHAR(9); DECLARE oldamount DECIMAL(14,2); DECLARE oldlabel VARCHAR(120);
 DECLARE finished BOOLEAN DEFAULT FALSE; DECLARE n INT DEFAULT 0;
 DECLARE affected CURSOR FOR
 SELECT * FROM (
 SELECT version_id,valid_from,valid_to,NULL AS subject,CAST(NULL AS CHAR(9)) AS kind,budget_eur AS amount,club_name AS label FROM club_version WHERE f='CLUB' AND club_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to,NULL,agreement_kind,salary_eur,NULL FROM contract_version WHERE f='CONTRACT' AND contract_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to,coach_id,NULL,NULL,NULL FROM head_coach_role_version WHERE f='ROLE' AND role_id=a AND tx_to='9999-12-31 23:59:59.999999') old
 WHERE old.valid_from<vt AND vf<old.valid_to ORDER BY valid_from,version_id;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished=TRUE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context(); CALL tc_resolve(f,c,s,FALSE,a,sub);
 IF vf IS NULL OR vt IS NULL OR vf>=vt THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_PERIOD: invalid correction'; END IF;
 SET covered=vf;
 OPEN affected;
 fragments: LOOP
  FETCH affected INTO v,oldf,oldt,oldsub,oldkind,oldamount,oldlabel;
  IF finished THEN LEAVE fragments; END IF;
  IF oldf>covered THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_COVERAGE: correction cannot fill an unasserted gap'; END IF;
  SET covered=GREATEST(covered,oldt),n=n+1;
  CALL tc_close(f,v);
  IF oldf<vf THEN CALL tc_store(f,a,oldsub,oldf,vf,oldkind,oldamount,oldlabel); END IF;
  IF vt<oldt THEN CALL tc_store(f,a,oldsub,vt,oldt,oldkind,oldamount,oldlabel); END IF;
 END LOOP; CLOSE affected;
 IF n=0 OR covered<vt THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_COVERAGE: correction must be fully covered'; END IF;
 CALL tc_store(f,a,sub,vf,vt,kind,amount,label);
END$$
CREATE OR REPLACE PROCEDURE sp_end_fact(IN f VARCHAR(16),IN c VARCHAR(32),IN s VARCHAR(32),IN ending DATE)
SQL SECURITY DEFINER
BEGIN
 DECLARE a BIGINT; DECLARE sub BIGINT; DECLARE v BIGINT; DECLARE vf DATE; DECLARE vt DATE; DECLARE oldsub BIGINT; DECLARE kind VARCHAR(9); DECLARE amount DECIMAL(14,2); DECLARE label VARCHAR(120);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context(); CALL tc_resolve(f,c,s,FALSE,a,sub);
 SELECT version_id,valid_from,valid_to,subject,k,amt,lbl INTO v,vf,vt,oldsub,kind,amount,label FROM (
 SELECT version_id,valid_from,valid_to,NULL AS subject,CAST(NULL AS CHAR(9)) AS k,budget_eur AS amt,club_name AS lbl FROM club_version WHERE f='CLUB' AND club_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to,NULL,agreement_kind,salary_eur,NULL FROM contract_version WHERE f='CONTRACT' AND contract_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to,coach_id,NULL,NULL,NULL FROM head_coach_role_version WHERE f='ROLE' AND role_id=a AND tx_to='9999-12-31 23:59:59.999999') old WHERE valid_from<ending AND ending<valid_to;
 IF v IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_END: ending must be inside one current belief'; END IF;
 CALL tc_close(f,v); CALL tc_store(f,a,oldsub,vf,ending,kind,amount,label);
END$$
CREATE OR REPLACE PROCEDURE sp_retract_fact(IN f VARCHAR(16),IN c VARCHAR(32),IN s VARCHAR(32),IN vf DATE,IN vt DATE)
SQL SECURITY DEFINER
BEGIN
 DECLARE a BIGINT; DECLARE sub BIGINT; DECLARE v BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context(); CALL tc_resolve(f,c,s,FALSE,a,sub);
 SELECT version_id INTO v FROM (
 SELECT version_id,valid_from,valid_to FROM club_version WHERE f='CLUB' AND club_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to FROM contract_version WHERE f='CONTRACT' AND contract_id=a AND tx_to='9999-12-31 23:59:59.999999'
 UNION ALL SELECT version_id,valid_from,valid_to FROM head_coach_role_version WHERE f='ROLE' AND role_id=a AND tx_to='9999-12-31 23:59:59.999999') old WHERE valid_from=vf AND valid_to=vt;
 IF v IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_RETRACT: exact current assertion required'; END IF;
 CALL tc_close(f,v);
END$$
CREATE OR REPLACE PROCEDURE sp_correct_boundary(IN c VARCHAR(32),IN left_coach VARCHAR(32),IN right_coach VARCHAR(32),IN previous_boundary DATE,IN new_boundary DATE)
SQL SECURITY DEFINER
BEGIN
 DECLARE a BIGINT; DECLARE lc BIGINT; DECLARE rc BIGINT; DECLARE lv BIGINT; DECLARE rv BIGINT; DECLARE vf DATE; DECLARE vt DATE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); RESIGNAL; END;
 CALL tc_require_context(); CALL tc_resolve('ROLE',c,left_coach,FALSE,a,lc);
 SET rc=(SELECT coach_id FROM coach WHERE coach_code=right_coach);
 SELECT version_id,valid_from INTO lv,vf FROM head_coach_role_version WHERE role_id=a AND coach_id=lc AND valid_to=previous_boundary AND tx_to='9999-12-31 23:59:59.999999';
 SELECT version_id,valid_to INTO rv,vt FROM head_coach_role_version WHERE role_id=a AND coach_id=rc AND valid_from=previous_boundary AND tx_to='9999-12-31 23:59:59.999999';
 IF lv IS NULL OR rv IS NULL OR new_boundary IS NULL OR new_boundary<=vf OR new_boundary>=vt OR new_boundary=previous_boundary THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_BOUNDARY: two adjacent beliefs and an interior new boundary required'; END IF;
 CALL tc_close('ROLE',lv); CALL tc_close('ROLE',rv);
 CALL tc_store('ROLE',a,lc,vf,new_boundary,NULL,NULL,NULL);
 CALL tc_store('ROLE',a,rc,new_boundary,vt,NULL,NULL,NULL);
END$$
DELIMITER ;

DELIMITER $$
CREATE OR REPLACE TRIGGER tr_tx_registry_insert BEFORE
INSERT
	ON
	tx_registry FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

SET
v_now = fn_effective_time();

IF NEW.tx_time > v_now
OR NEW.tx_time > UTC_TIMESTAMP(6)
OR (@sim_now IS NOT NULL
	AND NEW.tx_time <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_REGISTRY_TIME: expected effective UTC time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_time=NEW.tx_time) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: registry insert requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_tx_registry_update BEFORE
UPDATE
	ON
	tx_registry FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_METADATA: immutable tx_registry'$$
CREATE OR REPLACE TRIGGER tr_tx_registry_delete BEFORE
DELETE
	ON
	tx_registry FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_METADATA: immutable tx_registry'$$
CREATE OR REPLACE TRIGGER tr_tx_event_tag_update BEFORE
UPDATE
	ON
	tx_event_tag FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_METADATA: immutable tx_event_tag'$$
CREATE OR REPLACE TRIGGER tr_tx_event_tag_delete BEFORE
DELETE
	ON
	tx_event_tag FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_METADATA: immutable tx_event_tag'$$
CREATE OR REPLACE TRIGGER tr_contract_identity BEFORE
UPDATE
	ON
	contract FOR EACH ROW
BEGIN
		IF NOT (NEW.contract_id <=> OLD.contract_id)
		OR NOT (NEW.player_id <=> OLD.player_id)
		OR NOT (NEW.club_id <=> OLD.club_id) THEN SIGNAL SQLSTATE '45000' SET
		MESSAGE_TEXT = 'TC_ANCHOR: stable identity';
END IF;

END$$
CREATE OR REPLACE TRIGGER tr_head_coach_role_identity BEFORE
UPDATE
	ON
	head_coach_role FOR EACH ROW
BEGIN
		IF NOT (NEW.role_id <=> OLD.role_id)
		OR NOT (NEW.club_id <=> OLD.club_id) THEN SIGNAL SQLSTATE '45000' SET
		MESSAGE_TEXT = 'TC_ANCHOR: stable identity';
END IF;

END$$
CREATE OR REPLACE TRIGGER tr_club_version_insert BEFORE
INSERT
	ON
	club_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_registered DATETIME(6);

SET
v_now = fn_effective_time();

SET
v_registered = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = NEW.tx_id);

IF v_registered IS NULL
OR NEW.tx_from <> v_registered THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_TIME: tx_from must match registry';
END IF;

IF NEW.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_OPEN: new belief must be open';
END IF;

IF NEW.tx_from > v_now
OR NEW.tx_from > UTC_TIMESTAMP(6)
OR (@sim_now IS NOT NULL
	AND NEW.tx_from <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_FUTURE: invalid effective time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=NEW.tx_id AND tx_time=NEW.tx_from) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: insert requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_club_version_update BEFORE
UPDATE
	ON
	club_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_close DATETIME(6);

IF OLD.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSED: history is immutable';
END IF;

IF NOT (NEW.version_id <=> OLD.version_id)
OR
    NOT (NEW.club_id <=> OLD.club_id)
OR
    NOT (BINARY NEW.club_name <=> BINARY OLD.club_name)
OR
    NOT (NEW.budget_eur <=> OLD.budget_eur)
OR
    NOT (NEW.valid_from <=> OLD.valid_from)
OR
    NOT (NEW.valid_to <=> OLD.valid_to)
OR
    NOT (NEW.tx_from <=> OLD.tx_from)
OR
    NOT (NEW.tx_id <=> OLD.tx_id) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_COLUMNS: only tx_to may change';
END IF;

SET
v_now = fn_effective_time();

SET
v_close = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = @write_tx_id);

IF NEW.tx_to = '9999-12-31 23:59:59.999999'
OR NEW.tx_to <= OLD.tx_from THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_ORDER: closure must follow opening';
END IF;

IF NEW.tx_to > v_now
OR NEW.tx_to > UTC_TIMESTAMP(6) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_FUTURE: closure beyond effective time';
END IF;

IF v_close IS NULL
OR NEW.tx_to <> v_close
OR (@sim_now IS NOT NULL
	AND NEW.tx_to <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_REGISTRY: use @write_tx_id and its time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=@write_tx_id AND tx_time=NEW.tx_to) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: closure requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_club_version_delete BEFORE
DELETE
	ON
	club_version FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_DELETE: physical deletion forbidden'$$
CREATE OR REPLACE TRIGGER tr_contract_version_insert BEFORE
INSERT
	ON
	contract_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_registered DATETIME(6);

SET
v_now = fn_effective_time();

SET
v_registered = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = NEW.tx_id);

IF v_registered IS NULL
OR NEW.tx_from <> v_registered THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_TIME: tx_from must match registry';
END IF;

IF NEW.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_OPEN: new belief must be open';
END IF;

IF NEW.tx_from > v_now
OR NEW.tx_from > UTC_TIMESTAMP(6)
OR (@sim_now IS NOT NULL
	AND NEW.tx_from <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_FUTURE: invalid effective time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=NEW.tx_id AND tx_time=NEW.tx_from) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: insert requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_contract_version_update BEFORE
UPDATE
	ON
	contract_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_close DATETIME(6);

IF OLD.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSED: history is immutable';
END IF;

IF NOT (NEW.version_id <=> OLD.version_id)
OR
    NOT (NEW.contract_id <=> OLD.contract_id)
OR
    NOT (BINARY NEW.agreement_kind <=> BINARY OLD.agreement_kind)
OR
    NOT (NEW.salary_eur <=> OLD.salary_eur)
OR
    NOT (NEW.valid_from <=> OLD.valid_from)
OR
    NOT (NEW.valid_to <=> OLD.valid_to)
OR
    NOT (NEW.tx_from <=> OLD.tx_from)
OR
    NOT (NEW.tx_id <=> OLD.tx_id) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_COLUMNS: only tx_to may change';
END IF;

SET
v_now = fn_effective_time();

SET
v_close = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = @write_tx_id);

IF NEW.tx_to = '9999-12-31 23:59:59.999999'
OR NEW.tx_to <= OLD.tx_from THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_ORDER: closure must follow opening';
END IF;

IF NEW.tx_to > v_now
OR NEW.tx_to > UTC_TIMESTAMP(6) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_FUTURE: closure beyond effective time';
END IF;

IF v_close IS NULL
OR NEW.tx_to <> v_close
OR (@sim_now IS NOT NULL
	AND NEW.tx_to <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_REGISTRY: use @write_tx_id and its time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=@write_tx_id AND tx_time=NEW.tx_to) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: closure requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_contract_version_delete BEFORE
DELETE
	ON
	contract_version FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_DELETE: physical deletion forbidden'$$
CREATE OR REPLACE TRIGGER tr_head_coach_role_version_insert BEFORE
INSERT
	ON
	head_coach_role_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_registered DATETIME(6);

SET
v_now = fn_effective_time();

SET
v_registered = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = NEW.tx_id);

IF v_registered IS NULL
OR NEW.tx_from <> v_registered THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_TIME: tx_from must match registry';
END IF;

IF NEW.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_OPEN: new belief must be open';
END IF;

IF NEW.tx_from > v_now
OR NEW.tx_from > UTC_TIMESTAMP(6)
OR (@sim_now IS NOT NULL
	AND NEW.tx_from <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_INSERT_FUTURE: invalid effective time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=NEW.tx_id AND tx_time=NEW.tx_from) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: insert requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_head_coach_role_version_update BEFORE
UPDATE
	ON
	head_coach_role_version FOR EACH ROW
BEGIN
		DECLARE v_now DATETIME(6);

DECLARE v_close DATETIME(6);

IF OLD.tx_to <> '9999-12-31 23:59:59.999999' THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSED: history is immutable';
END IF;

IF NOT (NEW.version_id <=> OLD.version_id)
OR
    NOT (NEW.role_id <=> OLD.role_id)
OR
    NOT (NEW.coach_id <=> OLD.coach_id)
OR
    NOT (NEW.valid_from <=> OLD.valid_from)
OR
    NOT (NEW.valid_to <=> OLD.valid_to)
OR
    NOT (NEW.tx_from <=> OLD.tx_from)
OR
    NOT (NEW.tx_id <=> OLD.tx_id) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_COLUMNS: only tx_to may change';
END IF;

SET
v_now = fn_effective_time();

SET
v_close = (
SELECT
	tx_time
FROM
	tx_registry
WHERE
	tx_id = @write_tx_id);

IF NEW.tx_to = '9999-12-31 23:59:59.999999'
OR NEW.tx_to <= OLD.tx_from THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_ORDER: closure must follow opening';
END IF;

IF NEW.tx_to > v_now
OR NEW.tx_to > UTC_TIMESTAMP(6) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_FUTURE: closure beyond effective time';
END IF;

IF v_close IS NULL
OR NEW.tx_to <> v_close
OR (@sim_now IS NOT NULL
	AND NEW.tx_to <> v_now) THEN
 SIGNAL SQLSTATE '45000' SET
MESSAGE_TEXT = 'TC_CLOSE_REGISTRY: use @write_tx_id and its time';
END IF;


IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=@write_tx_id AND tx_time=NEW.tx_to) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: closure requires API'; END IF;
END$$
CREATE OR REPLACE TRIGGER tr_head_coach_role_version_delete BEFORE
DELETE
	ON
	head_coach_role_version FOR EACH ROW
SIGNAL SQLSTATE '45000' SET
	MESSAGE_TEXT = 'TC_DELETE: physical deletion forbidden'$$
CREATE OR REPLACE TRIGGER tr_tx_event_tag_insert BEFORE INSERT ON tx_event_tag FOR EACH ROW
BEGIN
 IF NOT EXISTS(SELECT 1 FROM tc_write_context WHERE connection_id=CONNECTION_ID() AND armed=TRUE AND tx_id=NEW.tx_id) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='TC_API_CONTEXT: tag insert requires API'; END IF;
END$$
DELIMITER ;
-- END GENERATED A1 API
-- Running MAX, not LAG(end): nested/overlapping parents must not create false gaps.
CREATE SQL SECURITY INVOKER VIEW v_integrity_violations AS
WITH parent_scan AS (
SELECT
	club_id,
	version_id,
	valid_from,
	valid_to,
	MAX(valid_to) OVER (PARTITION BY club_id
ORDER BY
	valid_from,
	version_id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_end
FROM
	club_version
WHERE
	tx_to = '9999-12-31 23:59:59.999999'
),
marked AS (
SELECT
	*,
	CASE
		WHEN prior_end IS NULL
			OR prior_end < valid_from THEN 1
			ELSE 0
		END AS new_island
	FROM
		parent_scan
),
numbered AS (
SELECT
	*,
	SUM(new_island) OVER (PARTITION BY club_id
ORDER BY
	valid_from,
	version_id
                                ROWS UNBOUNDED PRECEDING) AS island_id
FROM
	marked
),
parent_union AS (
SELECT
	club_id,
	island_id,
	MIN(valid_from) AS valid_from,
	MAX(valid_to) AS valid_to
FROM
	numbered
GROUP BY
	club_id,
	island_id
)

SELECT
	'I1' AS invariant_code,
	'club_version' AS source_table,
	a.club_id AS business_key,
	a.version_id,
	b.version_id AS conflicting_version_id,
	CONCAT('club_id=', a.club_id, ': overlapping current valid periods') AS details
FROM
	club_version a
JOIN club_version b ON
	a.club_id = b.club_id
	AND a.version_id < b.version_id
	AND a.valid_from < b.valid_to
	AND b.valid_from < a.valid_to
WHERE
	a.tx_to = '9999-12-31 23:59:59.999999'
	AND b.tx_to = '9999-12-31 23:59:59.999999'
UNION ALL
SELECT
	'I1' AS invariant_code,
	'contract_version' AS source_table,
	a.contract_id AS business_key,
	a.version_id,
	b.version_id AS conflicting_version_id,
	CONCAT('contract_id=', a.contract_id, ': overlapping current valid periods') AS details
FROM
	contract_version a
JOIN contract_version b ON
	a.contract_id = b.contract_id
	AND a.version_id < b.version_id
	AND a.valid_from < b.valid_to
	AND b.valid_from < a.valid_to
WHERE
	a.tx_to = '9999-12-31 23:59:59.999999'
	AND b.tx_to = '9999-12-31 23:59:59.999999'
UNION ALL
SELECT
	'I1' AS invariant_code,
	'head_coach_role_version' AS source_table,
	a.role_id AS business_key,
	a.version_id,
	b.version_id AS conflicting_version_id,
	CONCAT('role_id=', a.role_id, ': overlapping current valid periods') AS details
FROM
	head_coach_role_version a
JOIN head_coach_role_version b ON
	a.role_id = b.role_id
	AND a.version_id < b.version_id
	AND a.valid_from < b.valid_to
	AND b.valid_from < a.valid_to
WHERE
	a.tx_to = '9999-12-31 23:59:59.999999'
	AND b.tx_to = '9999-12-31 23:59:59.999999'
UNION ALL
SELECT
	'I2',
	'contract_version',
	v.contract_id,
	v.version_id,
	CAST(NULL AS UNSIGNED),
	CONCAT('contract_id=', v.contract_id, ': club_id=', a.club_id, ' does not cover [', v.valid_from, ',', v.valid_to, ')')
FROM
	contract_version v
JOIN contract a ON
	a.contract_id = v.contract_id
WHERE
	v.tx_to = '9999-12-31 23:59:59.999999'
	AND NOT EXISTS (
	SELECT
		1
	FROM
		parent_union p
	WHERE
		p.club_id = a.club_id
		AND p.valid_from <= v.valid_from
		AND v.valid_to <= p.valid_to)
UNION ALL
SELECT
	'I2',
	'head_coach_role_version',
	v.role_id,
	v.version_id,
	CAST(NULL AS UNSIGNED),
	CONCAT('role_id=', v.role_id, ': club_id=', a.club_id, ' does not cover [', v.valid_from, ',', v.valid_to, ')')
FROM
	head_coach_role_version v
JOIN head_coach_role a ON
	a.role_id = v.role_id
WHERE
	v.tx_to = '9999-12-31 23:59:59.999999'
	AND NOT EXISTS (
	SELECT
		1
	FROM
		parent_union p
	WHERE
		p.club_id = a.club_id
		AND p.valid_from <= v.valid_from
		AND v.valid_to <= p.valid_to)
UNION ALL
SELECT
	'I3',
	'head_coach_role_version',
	ra.club_id,
	a.version_id,
	b.version_id,
	CONCAT('club_id=', ra.club_id, ': multiple current head coach assignments')
FROM
	head_coach_role_version a
JOIN head_coach_role ra ON
	ra.role_id = a.role_id
JOIN head_coach_role rb ON
	rb.club_id = ra.club_id
JOIN head_coach_role_version b ON
	b.role_id = rb.role_id
	AND a.version_id < b.version_id
	AND a.valid_from < b.valid_to
	AND b.valid_from < a.valid_to
WHERE
	a.tx_to = '9999-12-31 23:59:59.999999'
	AND b.tx_to = '9999-12-31 23:59:59.999999';
