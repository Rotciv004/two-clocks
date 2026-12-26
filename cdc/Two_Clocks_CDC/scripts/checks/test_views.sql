-- Doar pe copia de test, în tranzacția deschisă de test_views.py.
SELECT 'Q0 la T01', NOT EXISTS (SELECT FROM v_integrity_violations);
SELECT 'Diacritice și buget', EXISTS (
    SELECT FROM club_version WHERE club_id = 1 AND club_name = 'FC Someș' AND budget_eur = 1000000.00
);
SAVEPOINT baseline;

UPDATE club_version SET valid_to = '2026-01-01' WHERE version_id = 1;
INSERT INTO club_version (version_id, club_id, club_name, budget_eur, valid_from, tx_from, tx_id)
VALUES (1001, 1, 'FC Someș', 1000000.01, '2026-01-01', '2025-07-01 09:00:00.123456', 1);
SELECT 'Q0 acceptă două perioade adiacente', NOT EXISTS (SELECT FROM v_integrity_violations);
UPDATE club_version SET valid_from = '2026-01-02' WHERE version_id = 1001;
SELECT 'I2 detectează golul de o zi pentru contracte și antrenor',
       COUNT(DISTINCT source_table) = 2 AND bool_and(invariant_code = 'I2')
FROM v_integrity_violations;
ROLLBACK TO baseline;

INSERT INTO head_coach_role_version (version_id, role_id, coach_id, valid_from, tx_from, tx_id)
VALUES (1001, 1, 2, '2026-01-01', '2025-07-01 09:00:00', 1);
SELECT 'I1 și I3 detectează suprapunerea antrenorilor',
       array_agg(invariant_code ORDER BY invariant_code) = ARRAY['I1', 'I3']
FROM v_integrity_violations;
UPDATE head_coach_role_version SET tx_to = '2025-08-01' WHERE version_id = 1001;
SELECT 'Q0 ignoră versiunea istorică închisă', NOT EXISTS (SELECT FROM v_integrity_violations);
ROLLBACK TO baseline;

UPDATE query_params SET valid_at = '2025-07-01', known_at = '2025-07-01 09:00:00';
SELECT 'Q6 include începutul VT și TT', COUNT(*) = 13 FROM v_q6_bitemporal_point;
UPDATE contract_version SET tx_to = '2025-07-01 09:00:00.000001' WHERE version_id = 1;
UPDATE query_params SET known_at = '2025-07-01 09:00:00.000001';
SELECT 'Q6 exclude sfârșitul TT la o microsecundă', COUNT(*) = 12 AND bool_and(subject_code <> 'P001')
FROM v_q6_bitemporal_point;
UPDATE query_params SET valid_at = '9999-12-31';
SELECT 'Q6 exclude sfârșitul VT', NOT EXISTS (SELECT FROM v_q6_bitemporal_point);
ROLLBACK TO baseline;

INSERT INTO tc_write_context (connection_id, tx_time)
VALUES (18446744073709551615, '2026-03-16 12:00:00.123456');
SELECT 'ID maxim nesemnat, microsecunde, NULL și valori implicite', EXISTS (
    SELECT FROM tc_write_context WHERE connection_id = 18446744073709551615 AND tx_id IS NULL
      AND tx_time = '2026-03-16 12:00:00.123456' AND armed = 0 AND operations = 0
);
INSERT INTO tx_event_tag VALUES (1,'E1'),(1,'E2')
ON CONFLICT (tx_id,event_code) DO UPDATE SET event_code = EXCLUDED.event_code;
DELETE FROM tx_event_tag WHERE tx_id = 1 AND event_code = 'E2';
SELECT 'UPSERT și DELETE SQL cu PK compusă', COUNT(*) = 1 AND bool_and(event_code = 'E1')
FROM tx_event_tag;

DO $$
DECLARE
    stmt TEXT;
BEGIN
    FOREACH stmt IN ARRAY ARRAY[
        'UPDATE tc_write_context SET connection_id = -1',
        'UPDATE tc_write_context SET connection_id = 18446744073709551616',
        'UPDATE tc_write_context SET armed = 2',
        'UPDATE contract_version SET valid_to = valid_from',
        'UPDATE contract_version SET tx_to = tx_from',
        'UPDATE contract_version SET salary_eur = -0.01',
        'UPDATE contract_version SET agreement_kind = ''INVALID''',
        'UPDATE club_version SET budget_eur = -0.01',
        'INSERT INTO tx_event_tag VALUES (1, ''E0'')'
    ] LOOP
        BEGIN
            EXECUTE stmt;
            RAISE EXCEPTION 'Lipsește CHECK pentru %', stmt;
        EXCEPTION WHEN check_violation THEN
            NULL;
        END;
    END LOOP;
END $$;
SELECT '9 cazuri invalide respinse prin CHECK', true;

ALTER TABLE player ADD COLUMN test_pasul_3 TEXT;
SELECT 'tc_sink poate adăuga o coloană', COUNT(test_pasul_3) = 0 FROM player;
SET LOCAL TIME ZONE 'Europe/Bucharest';
INSERT INTO latency_probe (id, sent) VALUES (1, clock_timestamp() AT TIME ZONE 'UTC');
SELECT 'Sonda folosește ora UTC chiar și într-o sesiune locală',
       arrived BETWEEN sent AND (clock_timestamp() AT TIME ZONE 'UTC')
FROM latency_probe WHERE id = 1;
ROLLBACK;
