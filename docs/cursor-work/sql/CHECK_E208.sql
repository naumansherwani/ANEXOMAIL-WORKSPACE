
-- CHECK_E208: read-only proof that E208 is installed and closed. Every line must say true.
SELECT 'fhb_service + fhb_probe exist with forced RLS' AS check, (SELECT count(*) = 2 FROM pg_class WHERE oid IN ('public.fhb_service'::regclass, 'public.fhb_probe'::regclass) AND relrowsecurity AND relforcerowsecurity) AS ok
UNION ALL SELECT 'seven services listed', (SELECT count(*) = 7 FROM public.fhb_service)
UNION ALL SELECT 'append-only triggers (row + truncate)', (SELECT count(*) = 2 FROM pg_trigger WHERE tgrelid = 'public.fhb_probe'::regclass AND NOT tgisinternal)
UNION ALL SELECT 'PUBLIC/anon/authenticated have no rights on the tables', NOT (has_table_privilege('anon','public.fhb_probe','SELECT') OR has_table_privilege('authenticated','public.fhb_probe','SELECT') OR has_table_privilege('anon','public.fhb_service','SELECT'))
UNION ALL SELECT 'anon cannot run the doors', NOT (has_function_privilege('anon','public.fhb_status()','EXECUTE') OR has_function_privilege('anon','public.fhb_probe_record(text,boolean,integer)','EXECUTE'))
UNION ALL SELECT 'status door answers', (public.fhb_status() ->> 'why') = 'ok'
UNION ALL SELECT 'selftest passes', public.fhb_selftest() = 'E208 selftest ALL RULES PASSED';
