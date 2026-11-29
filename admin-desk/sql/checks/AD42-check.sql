-- AD42 CHECK (B11 / BL-49 step F1: the spoof and link guard verdict ledger): every row must be true
SELECT 'the verdict table exists with forced RLS and a deny-all policy' AS rule,
  (SELECT c.relrowsecurity AND c.relforcerowsecurity FROM pg_class c WHERE c.oid = 'desk.fadm_mailguard_verdict'::regclass) AND EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_mailguard_verdict' AND policyname = 'p_mailguard_none') AS ok
UNION ALL SELECT 'PUBLIC and the app role have no direct right on the table',
  NOT has_table_privilege('public', 'desk.fadm_mailguard_verdict', 'SELECT') AND NOT has_table_privilege('public', 'desk.fadm_mailguard_verdict', 'INSERT') AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR NOT has_table_privilege('desk_app', 'desk.fadm_mailguard_verdict', 'SELECT'))
UNION ALL SELECT 'append-only guards: insert recompute trigger, update / delete refused, truncate refused',
  (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'desk.fadm_mailguard_verdict'::regclass AND NOT tgisinternal AND tgname IN ('fadm_mailguard_guard', 'fadm_mailguard_guard_t')) = 2
UNION ALL SELECT 'the untrusted-header rule (RFC 8601) and the count and shape CHECKs exist',
  (SELECT count(*) FROM pg_constraint WHERE conrelid = 'desk.fadm_mailguard_verdict'::regclass AND conname IN ('mailguard_untrusted_is_unknown', 'mailguard_link_counts_fit', 'mailguard_tracker_is_remote', 'mailguard_ascii_is_not_mixed')) = 4
UNION ALL SELECT 'the three doors are SECURITY DEFINER with a pinned search_path, closed to PUBLIC',
  (SELECT count(*) FROM pg_proc p WHERE p.oid IN ('desk.mailguard_record(text,text,jsonb)'::regprocedure, 'desk.mailguard_for_case(uuid,text)'::regprocedure, 'desk.mailguard_audit()'::regprocedure) AND p.prosecdef AND p.proconfig::text LIKE '%search_path%') = 3
  AND NOT has_function_privilege('public', 'desk.mailguard_record(text,text,jsonb)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mailguard_for_case(uuid,text)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mailguard_audit()', 'EXECUTE')
UNION ALL SELECT 'the app role can run the three doors',
  NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.mailguard_record(text,text,jsonb)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.mailguard_for_case(uuid,text)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.mailguard_audit()', 'EXECUTE'))
UNION ALL SELECT 'the decision function is IMMUTABLE and the only place a verdict is decided (the writer calls it)',
  (SELECT provolatile = 'i' FROM pg_proc WHERE oid = 'desk.mailguard_decide(boolean,text,text,text,text,text,boolean,boolean,integer,integer,integer,integer,integer,integer,integer,integer)'::regprocedure) AND pg_get_functiondef('desk.mailguard_record(text,text,jsonb)'::regprocedure) ILIKE '%mailguard_decide%'
UNION ALL SELECT 'the reader never writes and returns no URL, host, address or message text column',
  pg_get_functiondef('desk.mailguard_for_case(uuid,text)'::regprocedure) !~* '(insert into|update desk|delete fro)' AND NOT EXISTS (SELECT 1 FROM pg_proc p, unnest(p.proargnames) WITH ORDINALITY n(name, i) WHERE p.oid = 'desk.mailguard_for_case(uuid,text)'::regprocedure AND p.proargmodes[n.i] = 't' AND n.name IN ('url', 'host', 'address', 'email', 'subject', 'body', 'message_id'))
UNION ALL SELECT 'both ledger kinds are on the closed list',
  (SELECT count(*) FROM desk.fadm_ledger_kind WHERE kind IN ('mailguard.verdict', 'mailguard.refused')) = 2
UNION ALL SELECT 'self-audit finds no violation in the real rows (FACT)',
  (desk.mailguard_audit() ->> 'verdict_mismatch')::int = 0 AND (desk.mailguard_audit() ->> 'no_ledger_line')::int = 0 AND (desk.mailguard_audit() ->> 'untrusted_with_claims')::int = 0 AND (desk.mailguard_audit() ->> 'spoof_without_reason')::int = 0
UNION ALL SELECT 'the ledger chain verifies', desk.fadm_ledger_verify();
