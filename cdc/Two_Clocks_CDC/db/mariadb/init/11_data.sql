USE two_clocks;
-- Standalone API replay. Select a NEW database in the client. NEVER --force.
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET time_zone='+00:00';
SET @sim_now=NULL,@write_tx_id=NULL;

-- BEGIN EVENT T01: E1 / initial
DELIMITER $$
BEGIN NOT ATOMIC
DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
IF ((SELECT COUNT(*) FROM player)+(SELECT COUNT(*) FROM coach)+(SELECT COUNT(*) FROM club)+(SELECT COUNT(*) FROM season)+(SELECT COUNT(*) FROM contract)+(SELECT COUNT(*) FROM head_coach_role)+(SELECT COUNT(*) FROM tx_registry))<>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='P2_PRECONDITION: exact event prefix required; duplicate load refused'; END IF;
SET @sim_now='2025-07-01 09:00:00.000000';
CALL sp_begin_event('Boar Victor — dataset fictiv','T01: Încărcare inițială: persoane fictive, cluburi, două sezoane, contracte și titulari; CL04 are două angajamente adiacente cu H05.','E1');
INSERT
	INTO
	player(player_code, full_name, birth_date)
VALUES
('P001',
'Jucător Fictiv 001',
'1995-01-01'),
('P002',
'Jucător Fictiv 002',
'1995-02-07'),
('P003',
'Jucător Fictiv 003',
'1995-03-16'),
('P004',
'Jucător Fictiv 004',
'1995-04-22'),
('P005',
'Jucător Fictiv 005',
'1995-05-29'),
('P006',
'Jucător Fictiv 006',
'1995-07-05'),
('P007',
'Jucător Fictiv 007',
'1995-08-11'),
('P008',
'Jucător Fictiv 008',
'1995-09-17'),
('P009',
'Jucător Fictiv 009',
'1995-10-24'),
('P010',
'Jucător Fictiv 010',
'1995-11-30'),
('P011',
'Jucător Fictiv 011',
'1996-01-06'),
('P012',
'Jucător Fictiv 012',
'1996-02-12'),
('P013',
'Jucător Fictiv 013',
'1996-03-20'),
('P014',
'Jucător Fictiv 014',
'1996-04-26'),
('P015',
'Jucător Fictiv 015',
'1996-06-02'),
('P016',
'Jucător Fictiv 016',
'1996-07-09'),
('P017',
'Jucător Fictiv 017',
'1996-08-15'),
('P018',
'Jucător Fictiv 018',
'1996-09-21'),
('P019',
'Jucător Fictiv 019',
'1996-10-28'),
('P020',
'Jucător Fictiv 020',
'1996-12-04'),
('P021',
'Jucător Fictiv 021',
'1997-01-10'),
('P022',
'Jucător Fictiv 022',
'1997-02-16'),
('P023',
'Jucător Fictiv 023',
'1997-03-25'),
('P024',
'Jucător Fictiv 024',
'1997-05-01'),
('P025',
'Jucător Fictiv 025',
'1997-06-07'),
('P026',
'Jucător Fictiv 026',
'1997-07-14'),
('P027',
'Jucător Fictiv 027',
'1997-08-20'),
('P028',
'Jucător Fictiv 028',
'1997-09-26'),
('P029',
'Jucător Fictiv 029',
'1997-11-02'),
('P030',
'Jucător Fictiv 030',
'1997-12-09'),
('P031',
'Jucător Fictiv 031',
'1998-01-15'),
('P032',
'Jucător Fictiv 032',
'1998-02-21'),
('P033',
'Jucător Fictiv 033',
'1998-03-30'),
('P034',
'Jucător Fictiv 034',
'1998-05-06'),
('P035',
'Jucător Fictiv 035',
'1998-06-12'),
('P036',
'Jucător Fictiv 036',
'1998-07-19'),
('P037',
'Jucător Fictiv 037',
'1998-08-25'),
('P038',
'Jucător Fictiv 038',
'1998-10-01'),
('P039',
'Jucător Fictiv 039',
'1998-11-07'),
('P040',
'Jucător Fictiv 040',
'1998-12-14'),
('P041',
'Jucător Fictiv 041',
'1999-01-20'),
('P042',
'Jucător Fictiv 042',
'1999-02-26'),
('P043',
'Jucător Fictiv 043',
'1999-04-04'),
('P044',
'Jucător Fictiv 044',
'1999-05-11'),
('P045',
'Jucător Fictiv 045',
'1999-06-17'),
('P046',
'Jucător Fictiv 046',
'1999-07-24'),
('P047',
'Jucător Fictiv 047',
'1999-08-30'),
('P048',
'Jucător Fictiv 048',
'1999-10-06'),
('P049',
'Jucător Fictiv 049',
'1999-11-12'),
('P050',
'Jucător Fictiv 050',
'1999-12-19'),
('P051',
'Jucător Fictiv 051',
'2000-01-25'),
('P052',
'Jucător Fictiv 052',
'2000-03-02'),
('P053',
'Jucător Fictiv 053',
'2000-04-08'),
('P054',
'Jucător Fictiv 054',
'2000-05-15'),
('P055',
'Jucător Fictiv 055',
'2000-06-21'),
('P056',
'Jucător Fictiv 056',
'2000-07-28'),
('P057',
'Jucător Fictiv 057',
'2000-09-03'),
('P058',
'Jucător Fictiv 058',
'2000-10-10'),
('P059',
'Jucător Fictiv 059',
'2000-11-16'),
('P060',
'Jucător Fictiv 060',
'2000-12-23');
INSERT
	INTO
	coach(coach_code, full_name, birth_date)
VALUES
('H01',
'Andrei Ionescu',
'1970-01-01'),
('H02',
'Mihai Popescu',
'1971-01-01'),
('H03',
'Radu Marin',
'1972-01-01'),
('H04',
'Vlad Stan',
'1973-01-01'),
('H05',
'Sorin Dima',
'1974-01-01'),
('H06',
'Dan Rusu',
'1975-01-01'),
('H07',
'Paul Muntean',
'1976-01-01'),
('H08',
'Alex Matei',
'1977-01-01');
INSERT
	INTO
	club(club_code)
VALUES ('CL01'),
('CL02'),
('CL03'),
('CL04'),
('CL05'),
('CL06');
INSERT
	INTO
	season(season_name, period_start, period_end)
VALUES ('2025/2026',
'2025-07-01',
'2026-07-01'),
('2026/2027',
'2026-07-01',
'2027-07-01');
CALL sp_assert_fact('CLUB','CL01',NULL,'2025-07-01','9999-12-31',NULL,'1000000','FC Someș');
CALL sp_assert_fact('CLUB','CL02',NULL,'2025-07-01','9999-12-31',NULL,'1100000','FC Ardeal');
CALL sp_assert_fact('CLUB','CL03',NULL,'2025-07-01','9999-12-31',NULL,'1200000','FC Mureș');
CALL sp_assert_fact('CLUB','CL04',NULL,'2025-07-01','9999-12-31',NULL,'1300000','FC Apuseni');
CALL sp_assert_fact('CLUB','CL05',NULL,'2025-07-01','9999-12-31',NULL,'1400000','FC Criș');
CALL sp_assert_fact('CLUB','CL06',NULL,'2025-07-01','9999-12-31',NULL,'1500000','FC Târnava');
CALL sp_assert_fact('CONTRACT','CL01','P001','2025-07-01','9999-12-31','PERMANENT','1010',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P002','2025-07-01','9999-12-31','PERMANENT','1020',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P003','2025-07-01','9999-12-31','PERMANENT','1030',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P004','2025-07-01','9999-12-31','PERMANENT','1040',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P005','2025-07-01','9999-12-31','PERMANENT','1050',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P006','2025-07-01','9999-12-31','PERMANENT','1060',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P007','2025-07-01','9999-12-31','PERMANENT','1070',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P008','2025-07-01','9999-12-31','PERMANENT','1080',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P009','2025-07-01','9999-12-31','PERMANENT','1090',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P010','2025-07-01','9999-12-31','PERMANENT','1100',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P011','2025-07-01','9999-12-31','PERMANENT','1110',NULL);
CALL sp_assert_fact('CONTRACT','CL01','P012','2025-07-01','9999-12-31','PERMANENT','1120',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P013','2025-07-01','9999-12-31','PERMANENT','1130',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P014','2025-07-01','9999-12-31','PERMANENT','1140',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P015','2025-07-01','9999-12-31','PERMANENT','1150',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P016','2025-07-01','9999-12-31','PERMANENT','1160',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P017','2025-07-01','9999-12-31','PERMANENT','1170',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P018','2025-07-01','9999-12-31','PERMANENT','1180',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P019','2025-07-01','9999-12-31','PERMANENT','1190',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P020','2025-07-01','9999-12-31','PERMANENT','1200',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P021','2025-07-01','9999-12-31','PERMANENT','1210',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P022','2025-07-01','9999-12-31','PERMANENT','1220',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P023','2025-07-01','9999-12-31','PERMANENT','1230',NULL);
CALL sp_assert_fact('CONTRACT','CL02','P024','2025-07-01','9999-12-31','PERMANENT','1240',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P025','2025-07-01','9999-12-31','PERMANENT','1250',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P026','2025-07-01','9999-12-31','PERMANENT','1260',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P027','2025-07-01','9999-12-31','PERMANENT','1270',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P028','2025-07-01','9999-12-31','PERMANENT','1280',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P029','2025-07-01','9999-12-31','PERMANENT','1290',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P030','2025-07-01','9999-12-31','PERMANENT','1300',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P031','2025-07-01','9999-12-31','PERMANENT','1310',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P032','2025-07-01','9999-12-31','PERMANENT','1320',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P033','2025-07-01','9999-12-31','PERMANENT','1330',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P034','2025-07-01','9999-12-31','PERMANENT','1340',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P035','2025-07-01','9999-12-31','PERMANENT','1350',NULL);
CALL sp_assert_fact('CONTRACT','CL03','P036','2025-07-01','9999-12-31','PERMANENT','1360',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P037','2025-07-01','9999-12-31','PERMANENT','1370',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P038','2025-07-01','9999-12-31','PERMANENT','1380',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P039','2025-07-01','9999-12-31','PERMANENT','1390',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P040','2025-07-01','9999-12-31','PERMANENT','1400',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P041','2025-07-01','9999-12-31','PERMANENT','1410',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P042','2025-07-01','9999-12-31','PERMANENT','1420',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P043','2025-07-01','9999-12-31','PERMANENT','1430',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P044','2025-07-01','9999-12-31','PERMANENT','1440',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P045','2025-07-01','9999-12-31','PERMANENT','1450',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P046','2025-07-01','9999-12-31','PERMANENT','1460',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P047','2025-07-01','9999-12-31','PERMANENT','1470',NULL);
CALL sp_assert_fact('CONTRACT','CL04','P048','2025-07-01','9999-12-31','PERMANENT','1480',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P049','2025-07-01','9999-12-31','PERMANENT','1490',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P050','2025-07-01','9999-12-31','PERMANENT','1500',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P051','2025-07-01','9999-12-31','PERMANENT','1510',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P052','2025-07-01','9999-12-31','PERMANENT','1520',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P053','2025-07-01','9999-12-31','PERMANENT','1530',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P054','2025-07-01','9999-12-31','PERMANENT','1540',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P055','2025-07-01','9999-12-31','PERMANENT','1550',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P056','2025-07-01','9999-12-31','PERMANENT','1560',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P057','2025-07-01','9999-12-31','PERMANENT','1570',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P058','2025-07-01','9999-12-31','PERMANENT','1580',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P059','2025-07-01','9999-12-31','PERMANENT','1590',NULL);
CALL sp_assert_fact('CONTRACT','CL05','P060','2025-07-01','9999-12-31','PERMANENT','1600',NULL);
CALL sp_assert_fact('ROLE','CL01','H01','2025-07-01','9999-12-31',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL02','H03','2025-07-01','9999-12-31',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL03','H04','2025-07-01','9999-12-31',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL04','H05','2025-07-01','2026-07-01',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL04','H05','2026-07-01','9999-12-31',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL05','H06','2025-07-01','9999-12-31',NULL,NULL,NULL);
CALL sp_assert_fact('ROLE','CL06','H07','2025-07-01','9999-12-31',NULL,NULL,NULL);
UPDATE query_params SET subject_id=(SELECT club_id FROM club WHERE club_code='CL01') WHERE params_id=1;
CALL sp_commit_event();
SET @sim_now=NULL;
SELECT 'T01' AS committed_event;
END$$
DELIMITER ;
-- END EVENT T01
