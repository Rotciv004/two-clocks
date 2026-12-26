-- Run on BOTH engines after the replay; the answers must be identical: Rusu, Pop, Rusu.
-- (ANSI SQL; works unchanged in MySQL 8 and PostgreSQL 17)
SELECT 'known 5 Mar'  AS known_at, doctor FROM ward_head_version
WHERE ward_id = 1 AND tx_from <= TIMESTAMP '2026-03-05 00:00:00' AND TIMESTAMP '2026-03-05 00:00:00' < tx_to
  AND valid_from <= DATE '2026-03-02' AND DATE '2026-03-02' < valid_to
UNION ALL
SELECT 'known 12 Mar', doctor FROM ward_head_version
WHERE ward_id = 1 AND tx_from <= TIMESTAMP '2026-03-12 00:00:00' AND TIMESTAMP '2026-03-12 00:00:00' < tx_to
  AND valid_from <= DATE '2026-03-02' AND DATE '2026-03-02' < valid_to
UNION ALL
SELECT 'known now', doctor FROM ward_head_version
WHERE ward_id = 1 AND tx_to = TIMESTAMP '9999-12-31 23:59:59'
  AND valid_from <= DATE '2026-03-02' AND DATE '2026-03-02' < valid_to;
