-- Execute as the connector account. Drop the authentication clause from any
-- SHOW GRANTS output before saving it in the report (see verify_source.py).
SELECT CURRENT_USER(), VERSION(), DATABASE(), @@global.gtid_binlog_pos;
SHOW MASTER STATUS;
SHOW GLOBAL VARIABLES WHERE Variable_name IN (
    'server_id', 'log_bin', 'binlog_format', 'binlog_row_image',
    'binlog_legacy_event_pos', 'log_bin_compress', 'gtid_strict_mode',
    'binlog_expire_logs_seconds', 'time_zone', 'binlog_do_db', 'binlog_ignore_db'
);
SHOW SESSION STATUS LIKE 'Ssl_cipher';
SHOW GRANTS;
