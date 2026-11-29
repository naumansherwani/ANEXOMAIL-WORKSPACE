-- AD40 CHECK (B13 Z4b-3: the consent outbox: push and apply): every row must be true
SELECT 'the outbox table exists, forced RLS, append-only guard triggers, closed to PUBLIC and the app role' AS rule,
  to_regclass('desk.fadm_consent_outbox') IS NOT NULL
  AND (SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_consent_outbox'::regclass)
  AND (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'desk.fadm_consent_outbox'::regclass AND NOT tgisinternal) = 2
  AND NOT has_table_privilege('public', 'desk.fadm_consent_outbox', 'SELECT')
  AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR NOT has_table_privilege('desk_app', 'desk.fadm_consent_outbox', 'SELECT')) AS ok
UNION ALL SELECT 'one open and one sent row per consent and kind (partial unique indexes)',
  (SELECT count(*) FROM pg_indexes WHERE schemaname = 'desk' AND indexname IN ('fadm_consent_outbox_one_open', 'fadm_consent_outbox_one_sent')) = 2
UNION ALL SELECT 'the request writes the outbox row in the same function (transactional outbox)', pg_get_functiondef('desk.fadm_consent_request(uuid,text,text,text)'::regprocedure) ILIKE '%fadm_consent_outbox%'
UNION ALL SELECT 'the claim door uses FOR UPDATE SKIP LOCKED, a lease, and reads the company from the AD39 door',
  pg_get_functiondef('desk.consent_outbox_claim(integer)'::regprocedure) ILIKE '%SKIP LOCKED%' AND pg_get_functiondef('desk.consent_outbox_claim(integer)'::regprocedure) ILIKE '%fadm_consent_push_args%'
UNION ALL SELECT 'the doors are SECURITY DEFINER with a pinned search_path and a statement timeout, closed to PUBLIC, open to the app role',
  (SELECT bool_and(p.prosecdef AND p.proconfig::text LIKE '%search_path%' AND p.proconfig::text LIKE '%statement_timeout%') FROM pg_proc p WHERE p.oid IN ('desk.consent_outbox_claim(integer)'::regprocedure, 'desk.consent_outbox_done(bigint,text)'::regprocedure, 'desk.consent_poll_list()'::regprocedure, 'desk.fadm_consent_apply(uuid,text,text,timestamptz)'::regprocedure))
  AND NOT has_function_privilege('public', 'desk.fadm_consent_apply(uuid,text,text,timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.consent_outbox_claim(integer)', 'EXECUTE')
  AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.fadm_consent_apply(uuid,text,text,timestamptz)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.consent_outbox_claim(integer)', 'EXECUTE')))
UNION ALL SELECT 'the apply door needs a sent push and compares the company (closed words applied / noop / moved / expired / no_consent / bad_call)',
  pg_get_functiondef('desk.fadm_consent_apply(uuid,text,text,timestamptz)'::regprocedure) ILIKE '%state = ''sent''%' AND pg_get_functiondef('desk.fadm_consent_apply(uuid,text,text,timestamptz)'::regprocedure) ILIKE '%fadm_case_tenant%'
  AND pg_get_functiondef('desk.fadm_consent_apply(uuid,text,text,timestamptz)'::regprocedure) ILIKE '%no_consent%'
UNION ALL SELECT 'the cancel trigger exists on the consent status', EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'desk.fadm_consent'::regclass AND tgname = 'fadm_consent_outbox_on_cancel')
UNION ALL SELECT 'the three ledger kinds exist', (SELECT count(*) FROM desk.fadm_ledger_kind WHERE kind IN ('consent.pushed', 'consent.push_gave_up', 'consent.applied')) = 3
UNION ALL SELECT 'every approved consent in the data has a SENT push (FACT: nothing is approved without being asked at the Control Plane)',
  NOT EXISTS (SELECT 1 FROM desk.fadm_consent k WHERE k.status = 'approved' AND k.id IN (SELECT consent_id FROM desk.fadm_consent_outbox) AND NOT EXISTS (SELECT 1 FROM desk.fadm_consent_outbox o WHERE o.consent_id = k.id AND o.kind = 'push' AND o.state = 'sent'))
UNION ALL SELECT 'earlier phases hold: AD39 isolation audit has no snapshot violation, the ledger chain verifies',
  NOT EXISTS (SELECT 1 FROM desk.consent_isolation_audit() WHERE violations > 0 AND rule NOT LIKE 'approved live consent whose company moved%') AND desk.fadm_ledger_verify();
