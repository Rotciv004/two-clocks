-- Rulat prin TCP cu rolul din sink.json, înaintea snapshotului.
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SELECT 'server', current_setting('server_version'), current_database(), current_schema(),
       current_user, current_setting('TimeZone'), current_setting('server_encoding'),
       rolsuper, has_schema_privilege('public','CREATE')
FROM pg_roles WHERE rolname = current_user;

SELECT 'table', t.tablename, t.tableowner,
       COALESCE(string_agg(k.column_name, ',' ORDER BY k.ordinal_position), '-')
FROM pg_tables t
LEFT JOIN information_schema.table_constraints p
    ON p.table_schema = t.schemaname AND p.table_name = t.tablename
   AND p.constraint_type = 'PRIMARY KEY'
LEFT JOIN information_schema.key_column_usage k
    ON k.constraint_schema = p.constraint_schema AND k.constraint_name = p.constraint_name
   AND k.table_name = p.table_name
WHERE t.schemaname = 'public'
GROUP BY t.tablename, t.tableowner;

SELECT 'column', t.relname, a.attname, format_type(a.atttypid, a.atttypmod),
       CASE WHEN a.attnotnull THEN 'NO' ELSE 'YES' END, COALESCE(pg_get_expr(d.adbin,d.adrelid), '-')
FROM pg_class t
JOIN pg_attribute a ON a.attrelid = t.oid
LEFT JOIN pg_attrdef d ON d.adrelid = t.oid AND d.adnum = a.attnum
WHERE t.relnamespace = 'public'::regnamespace AND t.relkind = 'r'
  AND a.attnum > 0 AND NOT a.attisdropped
ORDER BY t.relname, a.attnum;

SELECT 'objects',
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f'),
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='u'),
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='c' AND convalidated),
    (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public' AND indexname LIKE 'ix_%'),
    (SELECT COUNT(*) FROM pg_class WHERE relnamespace='public'::regnamespace AND relkind='S'),
    (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='public'),
    (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='public'
        AND (is_identity='YES' OR is_generated='ALWAYS'));
SELECT 'view', viewname FROM pg_views WHERE schemaname='public';
SELECT 'queries', (SELECT COUNT(*) FROM v_integrity_violations),
                  (SELECT COUNT(*) FROM v_p3_contract_facts),
                  (SELECT COUNT(*) FROM v_q6_bitemporal_point);
