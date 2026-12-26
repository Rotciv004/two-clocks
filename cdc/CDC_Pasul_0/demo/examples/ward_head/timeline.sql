-- The ward-head timeline from lecture 1, as transactions to REPLAY while Debezium runs.
-- Run with: make replay FILE=examples/ward_head/timeline.sql   (MySQL source)
-- Each block = one logical change = one tx_registry row = one tx_from.

-- E3 + E7, 10 Mar 14:00: Pop took over on 1 Mar (recorded 9 days late)
START TRANSACTION;
INSERT INTO tx_registry (tx_time, author, reason) VALUES ('2026-03-10 14:00:00', 'clerk', 'late entry: Pop head of W1 from 1 Mar');
SET @tx := LAST_INSERT_ID(); SET @now := '2026-03-10 14:00:00';
UPDATE ward_head_version SET tx_to = @now WHERE ward_id = 1 AND tx_to = '9999-12-31 23:59:59';
INSERT INTO ward_head_version (ward_id, doctor, valid_from, valid_to, tx_from, tx_id)
VALUES (1, 'Rusu', '2026-01-02', '2026-03-01', @now, @tx),
       (1, 'Pop',  '2026-03-01', '9999-12-31', @now, @tx);
COMMIT;

-- E4 + E7, 15 Mar 11:00: correction — the handover was on 3 Mar
START TRANSACTION;
INSERT INTO tx_registry (tx_time, author, reason) VALUES ('2026-03-15 11:00:00', 'hr', 'correction: handover on 3 Mar');
SET @tx := LAST_INSERT_ID(); SET @now := '2026-03-15 11:00:00';
UPDATE ward_head_version SET tx_to = @now WHERE ward_id = 1 AND tx_to = '9999-12-31 23:59:59';
INSERT INTO ward_head_version (ward_id, doctor, valid_from, valid_to, tx_from, tx_id)
VALUES (1, 'Rusu', '2026-01-02', '2026-03-03', @now, @tx),
       (1, 'Pop',  '2026-03-03', '9999-12-31', @now, @tx);
COMMIT;
