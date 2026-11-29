-- AD43 CHECK (B11-M step F1: the Desk inbound mail door): every row must be true
SELECT 'both inbound tables exist with forced RLS and a deny-all policy' AS rule,
  (SELECT bool_and(c.relrowsecurity AND c.relforcerowsecurity) FROM pg_class c WHERE c.oid IN ('desk.fadm_inbound_message'::regclass, 'desk.fadm_inbound_receipt'::regclass)) AND (SELECT count(*) FROM pg_policies WHERE schemaname = 'desk' AND tablename IN ('fadm_inbound_message', 'fadm_inbound_receipt') AND policyname = 'p_inbound_none') = 2 AS ok
UNION ALL SELECT 'PUBLIC and the app role have no direct right on the inbound tables',
  NOT has_table_privilege('public', 'desk.fadm_inbound_message', 'SELECT') AND NOT has_table_privilege('public', 'desk.fadm_inbound_receipt', 'SELECT') AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (NOT has_table_privilege('desk_app', 'desk.fadm_inbound_message', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_inbound_receipt', 'SELECT')))
UNION ALL SELECT 'append-only guards on both tables (update / delete and truncate)',
  (SELECT count(*) FROM pg_trigger WHERE tgrelid IN ('desk.fadm_inbound_message'::regclass, 'desk.fadm_inbound_receipt'::regclass) AND NOT tgisinternal AND tgname LIKE 'fadm_inbound_%_frozen%') = 4
UNION ALL SELECT 'the three doors are SECURITY DEFINER with a pinned search_path, closed to PUBLIC, open to the app role',
  (SELECT count(*) FROM pg_proc p WHERE p.oid IN ('desk.mail_ingest(text,text,text,text,integer,text,jsonb)'::regprocedure, 'desk.mail_receipt_store(text,text,text,text)'::regprocedure, 'desk.mail_inbound_audit()'::regprocedure) AND p.prosecdef AND p.proconfig::text LIKE '%search_path%') = 3
  AND NOT has_function_privilege('public', 'desk.mail_ingest(text,text,text,text,integer,text,jsonb)', 'EXECUTE') AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR has_function_privilege('desk_app', 'desk.mail_ingest(text,text,text,text,integer,text,jsonb)', 'EXECUTE'))
UNION ALL SELECT 'the ingest door calls the case door, the guard writer and the route (one transaction)',
  pg_get_functiondef('desk.mail_ingest(text,text,text,text,integer,text,jsonb)'::regprocedure) ILIKE '%fadm_case_ingest%' AND pg_get_functiondef('desk.mail_ingest(text,text,text,text,integer,text,jsonb)'::regprocedure) ILIKE '%mailguard_record%' AND pg_get_functiondef('desk.mail_ingest(text,text,text,text,integer,text,jsonb)'::regprocedure) ILIKE '%fadm_route_inbound%'
UNION ALL SELECT 'the guard writer and the trigger use the hybrid decision (mailguard_decide2)',
  pg_get_functiondef('desk.mailguard_record(text,text,jsonb)'::regprocedure) ILIKE '%mailguard_decide2%' AND pg_get_functiondef('desk.fadm_mailguard_guard()'::regprocedure) ILIKE '%mailguard_decide2%'
UNION ALL SELECT 'the hybrid column exists and only a trusted header can disagree (CHECK)',
  EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'desk' AND table_name = 'fadm_mailguard_verdict' AND column_name = 'auth_disagree') AND EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_mailguard_verdict'::regclass AND conname = 'mailguard_disagree_needs_trust')
UNION ALL SELECT 'an ingested message always has a case, a quarantined one never (CHECKs) and the pair (address, message key) is unique',
  EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_inbound_message'::regclass AND conname = 'inbound_case_iff_ingested') AND EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_inbound_message'::regclass AND contype = 'u')
UNION ALL SELECT 'flood limits, receipt text and day statistics exist and are closed to PUBLIC',
  desk.mail_rate_limit('address_per_minute') = 120 AND desk.mail_receipt_text('a', 'b', 'ingested', 'c', 'clean') = 'ANXMAIL1|a|b|ingested|c|clean' AND NOT has_function_privilege('public', 'desk.mail_inbound_stats(integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_receipt_payload(text,text)', 'EXECUTE')
UNION ALL SELECT 'every stored receipt is bound to its text by the hash (FACT)', (desk.mail_inbound_audit() ->> 'receipt_payload_mismatch')::int = 0
UNION ALL SELECT 'the four ledger kinds are on the closed list', (SELECT count(*) FROM desk.fadm_ledger_kind WHERE kind IN ('mail.ingested', 'mail.quarantined', 'mail.refused', 'mail.receipt')) = 4
UNION ALL SELECT 'the inbound audit finds no violation in the real rows (FACT)',
  (desk.mail_inbound_audit() ->> 'ingested_without_verdict')::int = 0 AND (desk.mail_inbound_audit() ->> 'no_ledger_line')::int = 0 AND (desk.mail_inbound_audit() ->> 'receipt_without_ledger_line')::int = 0
UNION ALL SELECT 'the guard audit still finds no violation', (desk.mailguard_audit() ->> 'verdict_mismatch')::int = 0 AND (desk.mailguard_audit() ->> 'no_ledger_line')::int = 0
UNION ALL SELECT 'the ledger chain verifies', desk.fadm_ledger_verify();
