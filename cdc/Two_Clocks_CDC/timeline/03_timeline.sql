USE two_clocks;
-- Standalone API replay. Select a NEW database in the client. NEVER --force.
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET time_zone='+00:00';
SET @sim_now=NULL,@write_tx_id=NULL;

-- BEGIN EVENT T02: E3 / transfer
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-09-10 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T02: Transfer P001 la FC Târnava, înregistrat după închiderea ferestrei fictive.','E3');
CALL sp_end_fact('CONTRACT','CL01','P001','2025-08-31');
CALL sp_assert_fact('CONTRACT','CL06','P001','2025-08-31','9999-12-31','PERMANENT','1510',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T02' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T02
-- BEGIN EVENT T03: E3 / transfer
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>2 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-09-15 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T03: Transfer P002 la FC Ardeal, înregistrat târziu.','E3');
CALL sp_end_fact('CONTRACT','CL01','P002','2025-08-30');
CALL sp_assert_fact('CONTRACT','CL02','P002','2025-08-30','9999-12-31','PERMANENT','1520',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T03' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T03
-- BEGIN EVENT T04: E3 / transfer
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>3 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-09-22 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T04: Transfer P003 la FC Mureș, înregistrat târziu.','E3');
CALL sp_end_fact('CONTRACT','CL01','P003','2025-08-29');
CALL sp_assert_fact('CONTRACT','CL03','P003','2025-08-29','9999-12-31','PERMANENT','1530',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T04' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T04
-- BEGIN EVENT T05: E2 / budget
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>4 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-10-05 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T05: FC Someș anunță majorarea bugetului pentru noiembrie.','E2');
CALL sp_correct_fact('CLUB','CL01',NULL,'2025-11-01','9999-12-31',NULL,'1100000','FC Someș');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T05' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T05
-- BEGIN EVENT T06: E3 / transfer
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>5 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-10-12 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T06: Transfer P004 la FC Apuseni, înregistrat târziu.','E3');
CALL sp_end_fact('CONTRACT','CL01','P004','2025-08-28');
CALL sp_assert_fact('CONTRACT','CL04','P004','2025-08-28','9999-12-31','PERMANENT','1540',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T06' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T06
-- BEGIN EVENT T07: E3 / transfer
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>6 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-10-20 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T07: Transfer P005 la FC Criș, înregistrat târziu.','E3');
CALL sp_end_fact('CONTRACT','CL01','P005','2025-08-27');
CALL sp_assert_fact('CONTRACT','CL05','P005','2025-08-27','9999-12-31','PERMANENT','1550',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T07' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T07
-- BEGIN EVENT T08: E2 / budget
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>7 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-11-10 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T08: FC Ardeal anunță bugetul din decembrie.','E2');
CALL sp_correct_fact('CLUB','CL02',NULL,'2025-12-01','9999-12-31',NULL,'1200000','FC Ardeal');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T08' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T08
-- BEGIN EVENT T09: E2 / budget
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>8 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-12-01 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T09: FC Mureș anunță bugetul din ianuarie.','E2');
CALL sp_correct_fact('CLUB','CL03',NULL,'2026-01-01','9999-12-31',NULL,'1300000','FC Mureș');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T09' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T09
-- BEGIN EVENT T10: E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>9 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-12-03 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T10: P013 părăsește real CL02 la 1 decembrie.','E5');
CALL sp_end_fact('CONTRACT','CL02','P013','2025-12-01');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T10' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T10
-- BEGIN EVENT T11: E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-12-18 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T11: P014 părăsește real CL02 la 15 decembrie.','E5');
CALL sp_end_fact('CONTRACT','CL02','P014','2025-12-15');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T11' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T11
-- BEGIN EVENT T12: E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>11 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-12-23 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T12: P015 părăsește real CL02 la 20 decembrie.','E5');
CALL sp_end_fact('CONTRACT','CL02','P015','2025-12-20');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T12' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T12
-- BEGIN EVENT T13: E3,E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>12 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-01-08 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T13: Plecare P016 de la CL02, înregistrată cu șapte zile întârziere.','E3,E5');
CALL sp_end_fact('CONTRACT','CL02','P016','2026-01-01');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T13' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T13
-- BEGIN EVENT T14: E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>13 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-01-18 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T14: P017 părăsește real CL02 la 15 ianuarie.','E5');
CALL sp_end_fact('CONTRACT','CL02','P017','2026-01-15');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T14' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T14
-- BEGIN EVENT T15: E2,E6 / restart
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>14 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-01-20 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T15: Revenirea P013 este anunțată pentru februarie, pe aceeași ancoră.','E2,E6');
CALL sp_assert_fact('CONTRACT','CL02','P013','2026-02-01','9999-12-31','PERMANENT','1130',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T15' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T15
-- BEGIN EVENT T16: E3,E7 / role
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>15 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-01-20 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T16: H08 îl înlocuiește pe H03 la CL02 din 10 ianuarie.','E3,E7');
CALL sp_correct_fact('ROLE','CL02','H08','2026-01-10','9999-12-31',NULL,NULL,NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T16' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T16
-- BEGIN EVENT T17: E2,E6 / restart
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>16 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-02-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T17: Revenirea P014 la CL02 este anunțată pentru martie.','E2,E6');
CALL sp_assert_fact('CONTRACT','CL02','P014','2026-03-01','9999-12-31','PERMANENT','1140',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T17' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T17
-- BEGIN EVENT T18: E3,E7 / role
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>17 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-03-10 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T18: CL01 înregistrează demiterea/înlocuirea H01 cu H02, inițial datată 1 martie.','E3,E7');
CALL sp_correct_fact('ROLE','CL01','H02','2026-03-01','9999-12-31',NULL,NULL,NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T18' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T18
-- BEGIN EVENT T19: E3,E4 / role_correction
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>18 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-03-15 11:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T19: Corecție T18: data reală a înlocuirii este 3 martie, nu 1 martie.','E3,E4');
CALL sp_correct_boundary('CL01','H01','H02','2026-03-01','2026-03-03');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T19' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T19
-- BEGIN EVENT T20: E3,E6 / restart
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>19 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-03-20 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T20: P015 revine la CL02 după pauză; revenirea este înregistrată târziu.','E3,E6');
CALL sp_assert_fact('CONTRACT','CL02','P015','2026-03-10','9999-12-31','PERMANENT','1150',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T20' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T20
-- BEGIN EVENT T21: E3 / loan
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>20 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-04-10 14:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T21: Afirmație eronată: P060 ar fi împrumutat la CL06 în aprilie.','E3');
CALL sp_assert_fact('CONTRACT','CL06','P060','2026-04-01','2026-05-01','LOAN','600',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T21' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T21
-- BEGIN EVENT T22: E2 / salary
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>21 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-04-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T22: Salariul P025 va crește din mai; se păstrează prefixul cu 1250 EUR.','E2');
CALL sp_correct_fact('CONTRACT','CL03','P025','2026-05-01','9999-12-31','PERMANENT','1450',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T22' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T22
-- BEGIN EVENT T23: E3,E4 / salary_correction
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>22 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-04-20 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T23: Corectează salariul inițial P026 la 1280 EUR.','E3,E4');
CALL sp_correct_fact('CONTRACT','CL03','P026','2025-07-01','9999-12-31','PERMANENT','1280',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T23' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T23
-- BEGIN EVENT T24: E3,E4 / salary_correction
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>23 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-04-22 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T24: Corectează salariul inițial P027 la 1290 EUR.','E3,E4');
CALL sp_correct_fact('CONTRACT','CL03','P027','2025-07-01','9999-12-31','PERMANENT','1290',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T24' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T24
-- BEGIN EVENT T25: E8 / retract
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>24 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-04-25 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T25: Retrage T21 ca niciodată adevărat; închide numai TT, fără înlocuire.','E8');
CALL sp_retract_fact('CONTRACT','CL06','P060','2026-04-01','2026-05-01');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T25' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T25
-- BEGIN EVENT T26: E3,E4 / salary_correction
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>25 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-05-10 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T26: Corectează T22 numai în sufixul din mai; prefixul anterior rămâne.','E3,E4');
CALL sp_correct_fact('CONTRACT','CL03','P025','2026-05-01','9999-12-31','PERMANENT','1455',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T26' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T26
-- BEGIN EVENT T27: E2 / salary
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>26 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-05-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T27: Anunță salariul P026 din iunie, plecând de la valoarea corectată.','E2');
CALL sp_correct_fact('CONTRACT','CL03','P026','2026-06-01','9999-12-31','PERMANENT','1480',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T27' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T27
-- BEGIN EVENT T28: E3 / loan
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>27 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-06-10 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T28: Împrumut P006 la CL02 până în septembrie, fără închiderea contractului de origine.','E3');
CALL sp_assert_fact('CONTRACT','CL02','P006','2026-06-01','2026-09-01','LOAN','600',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T28' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T28
-- BEGIN EVENT T29: E3 / loan
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>28 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-06-10 11:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T29: Împrumut P007 la CL03, înregistrat cu nouă zile întârziere.','E3');
CALL sp_assert_fact('CONTRACT','CL03','P007','2026-06-01','2026-09-01','LOAN','700',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T29' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T29
-- BEGIN EVENT T30: E3 / loan
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>29 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-06-10 12:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T30: Împrumut P008 la CL04, înregistrat cu nouă zile întârziere.','E3');
CALL sp_assert_fact('CONTRACT','CL04','P008','2026-06-01','2026-09-01','LOAN','800',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T30' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T30
-- BEGIN EVENT T31: E2 / salary
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>30 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-06-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T31: Anunță salariul P027 din iulie, păstrând valoarea inițială corectată.','E2');
CALL sp_correct_fact('CONTRACT','CL03','P027','2026-07-01','9999-12-31','PERMANENT','1490',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T31' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T31
-- BEGIN EVENT T32: E5 / end
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>31 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-07-05 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T32: Scurtează real împrumutul P006: se încheie la 1 iulie, nu 1 septembrie.','E5');
CALL sp_end_fact('CONTRACT','CL02','P006','2026-07-01');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T32' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T32
-- BEGIN EVENT T33: E3,E4 / salary_correction
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>32 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-07-10 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T33: Corectează T31 numai în sufixul din iulie la 1495 EUR.','E3,E4');
CALL sp_correct_fact('CONTRACT','CL03','P027','2026-07-01','9999-12-31','PERMANENT','1495',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T33' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T33
-- BEGIN EVENT T34: E2,E9 / multi
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>33 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-07-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T34: O singură decizie majorează bugetul CL04 și salariul P037 din august.','E2,E9');
CALL sp_correct_fact('CLUB','CL04',NULL,'2026-08-01','9999-12-31',NULL,'1430000','FC Apuseni');
CALL sp_correct_fact('CONTRACT','CL04','P037','2026-08-01','9999-12-31','PERMANENT','1570',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T34' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T34
-- BEGIN EVENT T35: E2,E9 / multi
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>34 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-08-15 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T35: O singură decizie majorează bugetul CL05 și salariul P049 din septembrie.','E2,E9');
CALL sp_correct_fact('CLUB','CL05',NULL,'2026-09-01','9999-12-31',NULL,'1540000','FC Criș');
CALL sp_correct_fact('CONTRACT','CL05','P049','2026-09-01','9999-12-31','PERMANENT','1740',NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T35' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T35
-- BEGIN EVENT T36: E2,E7 / role
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>35 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-09-01 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T36: H01 este anunțat la CL03 din octombrie, după plecarea din CL01.','E2,E7');
CALL sp_correct_fact('ROLE','CL03','H01','2026-10-01','9999-12-31',NULL,NULL,NULL);
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T36' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T36
-- BEGIN EVENT T37: E2 / budget
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>36 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-09-10 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T37: CL06 anunță bugetul din noiembrie înainte să devină valabil.','E2');
CALL sp_correct_fact('CLUB','CL06',NULL,'2026-11-01','9999-12-31',NULL,'1650000','FC Târnava');
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T37' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T37
-- BEGIN EVENT T38: E2,E6 / restart
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF (SELECT COUNT(*) FROM tx_registry)<>37 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2026-09-20 10:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T38: Reîncepe împrumutul P006 pe aceeași ancoră, după pauza iulie–octombrie.','E2,E6');
CALL sp_assert_fact('CONTRACT','CL02','P006','2026-10-01','2026-12-01','LOAN','650',NULL);
UPDATE query_params SET valid_at='2026-03-02',known_at='2026-03-16 12:00:00.000000',period_start='2025-07-01',period_end='2026-07-01',subject_id=(SELECT club_id FROM club WHERE club_code='CL01') WHERE params_id=1;
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T38' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T38
