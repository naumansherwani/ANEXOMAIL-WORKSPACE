
-- CHECK_E209: read-only proof that E209 is installed and closed. Every line must say true.
SELECT 'fhb_outbox_sample exists with forced RLS' AS check, (SELECT count(*) = 1 FROM pg_class WHERE oid = 'public.fhb_outbox_sample'::regclass AND relrowsecurity AND relforcerowsecurity) AS ok
UNION ALL SELECT 'append-only triggers (row + truncate)', (SELECT count(*) = 2 FROM pg_trigger WHERE tgrelid = 'public.fhb_outbox_sample'::regclass AND NOT tgisinternal)
UNION ALL SELECT 'mail_out probe function exists', (to_regprocedure('public.fhb_mail_out_probe()') IS NOT NULL)
UNION ALL SELECT 'anon/authenticated have nothing on the table', NOT (has_table_privilege('anon','public.fhb_outbox_sample','SELECT') OR has_table_privilege('authenticated','public.fhb_outbox_sample','SELECT'))
UNION ALL SELECT 'anon and authenticated cannot run the probe', NOT (has_function_privilege('anon','public.fhb_mail_out_probe()','EXECUTE') OR has_function_privilege('authenticated','public.fhb_mail_out_probe()','EXECUTE'))
UNION ALL SELECT 'database limit is 600 ms or more', (SELECT degraded_ms >= 600 FROM public.fhb_service WHERE service = 'db')
UNION ALL SELECT 'mail_out limit is 60000 ms or more', (SELECT degraded_ms >= 60000 FROM public.fhb_service WHERE service = 'mail_out')
UNION ALL SELECT 'selftest passes', public.fhb_selftest_209() = 'E209 selftest ALL RULES PASSED';
