-- Citire bitemporală în UTC. Intervalele VT și TT sunt închise la stânga,
-- deschise la dreapta. Q0 privește doar versiunile cu TT deschis.
SET ROLE tc_sink;
SET search_path = public;

CREATE VIEW v_integrity_violations WITH (security_invoker = true) AS
WITH current_clubs AS (
    SELECT * FROM club_version WHERE tx_to = '9999-12-31 23:59:59.999999'
), current_contracts AS (
    SELECT * FROM contract_version WHERE tx_to = '9999-12-31 23:59:59.999999'
), current_roles AS (
    SELECT * FROM head_coach_role_version WHERE tx_to = '9999-12-31 23:59:59.999999'
), parent_scan AS (
    -- Maximul tuturor capetelor anterioare acoperă și intervalele imbricate.
    SELECT club_id, version_id, valid_from, valid_to,
           MAX(valid_to) OVER (
               PARTITION BY club_id ORDER BY valid_from, version_id
               ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
           ) AS prior_end
    FROM current_clubs
), numbered AS (
    -- Două perioade adiacente ale aceluiași club dau acoperire continuă.
    SELECT *, SUM(CASE WHEN prior_end IS NULL OR prior_end < valid_from THEN 1 ELSE 0 END)
              OVER (PARTITION BY club_id ORDER BY valid_from, version_id
                    ROWS UNBOUNDED PRECEDING) AS island_id
    FROM parent_scan
), parent_union AS (
    SELECT club_id, MIN(valid_from) AS valid_from, MAX(valid_to) AS valid_to
    FROM numbered
    GROUP BY club_id, island_id
)
-- I1. Suprapuneri ale versiunilor curente pentru aceeași cheie de business.
SELECT 'I1' AS invariant_code, 'club_version' AS source_table, a.club_id AS business_key,
       a.version_id, b.version_id AS conflicting_version_id,
       CONCAT('club_id=', a.club_id, ': overlapping current valid periods') AS details
FROM current_clubs a
JOIN current_clubs b ON a.club_id = b.club_id AND a.version_id < b.version_id
    AND a.valid_from < b.valid_to AND b.valid_from < a.valid_to
UNION ALL
SELECT 'I1', 'contract_version', a.contract_id, a.version_id, b.version_id,
       CONCAT('contract_id=', a.contract_id, ': overlapping current valid periods')
FROM current_contracts a
JOIN current_contracts b ON a.contract_id = b.contract_id AND a.version_id < b.version_id
    AND a.valid_from < b.valid_to AND b.valid_from < a.valid_to
UNION ALL
SELECT 'I1', 'head_coach_role_version', a.role_id, a.version_id, b.version_id,
       CONCAT('role_id=', a.role_id, ': overlapping current valid periods')
FROM current_roles a
JOIN current_roles b ON a.role_id = b.role_id AND a.version_id < b.version_id
    AND a.valid_from < b.valid_to AND b.valid_from < a.valid_to
UNION ALL
-- I2. Perioada copilului trebuie să fie acoperită integral de club.
SELECT 'I2', 'contract_version', v.contract_id, v.version_id, NULL::NUMERIC(20,0),
       CONCAT('contract_id=', v.contract_id, ': club_id=', a.club_id,
              ' does not cover [', v.valid_from, ',', v.valid_to, ')')
FROM current_contracts v
JOIN contract a USING (contract_id)
WHERE NOT EXISTS (
    SELECT 1 FROM parent_union p
    WHERE p.club_id = a.club_id AND p.valid_from <= v.valid_from AND v.valid_to <= p.valid_to
)
UNION ALL
SELECT 'I2', 'head_coach_role_version', v.role_id, v.version_id, NULL::NUMERIC(20,0),
       CONCAT('role_id=', v.role_id, ': club_id=', a.club_id,
              ' does not cover [', v.valid_from, ',', v.valid_to, ')')
FROM current_roles v
JOIN head_coach_role a USING (role_id)
WHERE NOT EXISTS (
    SELECT 1 FROM parent_union p
    WHERE p.club_id = a.club_id AND p.valid_from <= v.valid_from AND v.valid_to <= p.valid_to
)
UNION ALL
-- I3. Un club are cel mult un antrenor principal la un moment dat.
SELECT 'I3', 'head_coach_role_version', ra.club_id, a.version_id, b.version_id,
       CONCAT('club_id=', ra.club_id, ': multiple current head coach assignments')
FROM current_roles a
JOIN head_coach_role ra ON ra.role_id = a.role_id
JOIN head_coach_role rb ON rb.club_id = ra.club_id
JOIN current_roles b ON b.role_id = rb.role_id AND a.version_id < b.version_id
    AND a.valid_from < b.valid_to AND b.valid_from < a.valid_to;

CREATE VIEW v_p3_contract_facts WITH (security_invoker = true) AS
SELECT v.*, a.player_id, a.club_id, p.player_code, p.full_name AS player_name, c.club_code
FROM contract_version v
JOIN contract a USING (contract_id)
JOIN player p USING (player_id)
JOIN club c USING (club_id);

-- Q6. Situația clubului la valid_at, așa cum era cunoscută la known_at.
CREATE VIEW v_q6_bitemporal_point WITH (security_invoker = true) AS
SELECT 'HEAD_COACH' AS fact_kind, c.club_code, h.coach_code AS subject_code,
       h.full_name AS subject_name, NULL::VARCHAR(9) AS agreement_kind,
       NULL::NUMERIC(12,2) AS salary_eur, v.version_id, v.valid_from, v.valid_to,
       v.tx_from, v.tx_to, v.tx_id
FROM head_coach_role_version v
JOIN head_coach_role a USING (role_id)
JOIN club c USING (club_id)
JOIN coach h USING (coach_id)
JOIN query_params p ON p.params_id = 1 AND a.club_id = p.subject_id
WHERE v.valid_from <= p.valid_at AND p.valid_at < v.valid_to
  AND v.tx_from <= p.known_at AND p.known_at < v.tx_to
UNION ALL
SELECT 'CONTRACT', f.club_code, f.player_code, f.player_name, f.agreement_kind,
       f.salary_eur, f.version_id, f.valid_from, f.valid_to, f.tx_from, f.tx_to, f.tx_id
FROM v_p3_contract_facts f
JOIN query_params p ON p.params_id = 1 AND f.club_id = p.subject_id
WHERE f.valid_from <= p.valid_at AND p.valid_at < f.valid_to
  AND f.tx_from <= p.known_at AND p.known_at < f.tx_to;

RESET ROLE;
