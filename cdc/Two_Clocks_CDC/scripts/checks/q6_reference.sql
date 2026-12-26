-- Compare the original v_q6_bitemporal_point in a single rolled-back MariaDB session.
SET time_zone='+00:00';
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
PREPARE q6 FROM 'SELECT JSON_ARRAY(fact_kind,club_code,subject_code,subject_name,
    agreement_kind,salary_eur,version_id,valid_from,valid_to,tx_from,tx_to,tx_id)
    FROM v_q6_bitemporal_point ORDER BY fact_kind, subject_code, version_id';
START TRANSACTION;
UPDATE query_params SET valid_at='2026-03-02', known_at='2026-03-05 12:00:00',
    subject_id=(SELECT club_id FROM club WHERE club_code='CL01') WHERE params_id=1;
EXECUTE q6;
UPDATE query_params SET known_at='2026-03-12 12:00:00' WHERE params_id=1;
EXECUTE q6;
UPDATE query_params SET known_at='2026-03-16 12:00:00' WHERE params_id=1;
EXECUTE q6;
ROLLBACK;
DEALLOCATE PREPARE q6;
