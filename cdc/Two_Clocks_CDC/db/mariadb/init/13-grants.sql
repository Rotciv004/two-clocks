USE two_clocks;

-- T02-T38 use only the public A1 API. Internal tc_* helpers stay private.
GRANT EXECUTE ON PROCEDURE two_clocks.sp_begin_event      TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_abort_event      TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_commit_event     TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_assert_fact      TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_correct_fact     TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_end_fact         TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_retract_fact     TO 'app'@'%';
GRANT EXECUTE ON PROCEDURE two_clocks.sp_correct_boundary TO 'app'@'%';

-- The prefix check reads tx_registry. T38 restores the parameters for CL01.
GRANT SELECT ON two_clocks.tx_registry TO 'app'@'%';
GRANT SELECT ON two_clocks.club TO 'app'@'%';
GRANT SELECT, UPDATE ON two_clocks.query_params TO 'app'@'%';
