-- Q6: aceeași zi de valabilitate, trei momente de consultare, nicio scriere.
-- make q6 verifică separat toate cele 12 coloane, contractele și limitele TT.
WITH perspective AS (
    SELECT TIMESTAMP '2026-03-05 12:00:00' AS known_at
    UNION ALL SELECT TIMESTAMP '2026-03-12 12:00:00'
    UNION ALL SELECT TIMESTAMP '2026-03-16 12:00:00'
)
SELECT p.known_at, h.coach_code, h.full_name, v.version_id, v.tx_id
FROM perspective p
JOIN head_coach_role_version v
    ON v.tx_from <= p.known_at AND p.known_at < v.tx_to
JOIN head_coach_role a ON a.role_id=v.role_id
JOIN club c ON c.club_id=a.club_id
JOIN coach h ON h.coach_id=v.coach_id
WHERE c.club_code='CL01'
  AND v.valid_from <= DATE '2026-03-02' AND DATE '2026-03-02' < v.valid_to
ORDER BY p.known_at;
