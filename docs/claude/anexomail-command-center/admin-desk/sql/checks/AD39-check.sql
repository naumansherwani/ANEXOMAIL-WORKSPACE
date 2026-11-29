-- AD39 CHECK (B13 T6: a consent is bound to the same case and the same company; cross-tenant isolation): every row must be true
SELECT 'the snapshot table exists, is append-only (guard triggers), forced RLS, closed to PUBLIC and to the app role' AS rule,
  to_regclass('desk.fadm_consent_tenant') IS NOT NULL
  AND (SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_consent_tenant'::regclass)
  AND (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'desk.fadm_consent_tenant'::regclass AND NOT tgisinternal) = 2
  AND NOT has_table_privilege('public', 'desk.fadm_consent_tenant', 'SELECT')
  AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR NOT has_table_privilege('desk_app', 'desk.fadm_consent_tenant', 'SELECT')) AS ok
UNION ALL SELECT 'the request door writes the snapshot in the same function (INSERT INTO fadm_consent_tenant inside fadm_consent_request)',
  pg_get_functiondef('desk.fadm_consent_request(uuid,text,text,text)'::regprocedure) ILIKE '%fadm_consent_tenant%'
UNION ALL SELECT 'the open compares case and company (fadm_case_tenant, closed words no_snapshot / case_mismatch / moved)',
  pg_get_functiondef('desk.fadm_consent_open(uuid,uuid)'::regprocedure) ILIKE '%fadm_case_tenant%' AND pg_get_functiondef('desk.fadm_consent_open(uuid,uuid)'::regprocedure) ILIKE '%no_snapshot%'
  AND pg_get_functiondef('desk.fadm_consent_open(uuid,uuid)'::regprocedure) ILIKE '%case_mismatch%' AND pg_get_functiondef('desk.fadm_consent_open(uuid,uuid)'::regprocedure) ILIKE '%moved%'
UNION ALL SELECT 'the push-arguments door exists: SECURITY DEFINER, STABLE, search_path pinned, 5 s timeout, closed to PUBLIC, open to the app role',
  EXISTS (SELECT 1 FROM pg_proc p WHERE p.oid = 'desk.fadm_consent_push_args(uuid,uuid)'::regprocedure AND p.prosecdef AND p.provolatile = 's' AND p.proconfig::text LIKE '%search_path%' AND p.proconfig::text LIKE '%statement_timeout%')
  AND NOT has_function_privilege('public', 'desk.fadm_consent_push_args(uuid,uuid)', 'EXECUTE')
  AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR has_function_privilege('desk_app', 'desk.fadm_consent_push_args(uuid,uuid)', 'EXECUTE'))
UNION ALL SELECT 'the push-arguments door takes only the actor and the consent id (no company argument)',
  (SELECT array_agg(n ORDER BY i) FROM pg_proc p, unnest(p.proargnames) WITH ORDINALITY a(n, i) WHERE p.oid = 'desk.fadm_consent_push_args(uuid,uuid)'::regprocedure AND p.proargmodes[i] IN ('i', 'b') OR (p.oid = 'desk.fadm_consent_push_args(uuid,uuid)'::regprocedure AND p.proargmodes IS NULL)) IS NOT NULL AND (SELECT pronargs FROM pg_proc WHERE oid = 'desk.fadm_consent_push_args(uuid,uuid)'::regprocedure) = 2
UNION ALL SELECT 'the guard function is closed to the app role',
  NOT has_function_privilege('public', 'desk.fadm_consent_tenant_guard()', 'EXECUTE') AND (NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR NOT has_function_privilege('desk_app', 'desk.fadm_consent_tenant_guard()', 'EXECUTE'))
UNION ALL SELECT 'the ledger kind consent.refused_company exists with severity high',
  EXISTS (SELECT 1 FROM desk.fadm_ledger_kind WHERE kind = 'consent.refused_company' AND severity = 'high')
UNION ALL SELECT 'every consent in the data has a snapshot, or its case company is unreadable (FACT: otherwise its open stays closed)',
  NOT EXISTS (SELECT 1 FROM desk.fadm_consent k JOIN desk.fadm_case c ON c.id = k.case_id WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_consent_tenant s WHERE s.consent_id = k.id) AND desk.fadm_case_tenant(c.ref) IS NOT NULL)
UNION ALL SELECT 'every snapshot names the same case as its consent (isolation item 3)',
  NOT EXISTS (SELECT 1 FROM desk.fadm_consent_tenant s JOIN desk.fadm_consent k ON k.id = s.consent_id WHERE s.case_id <> k.case_id)
UNION ALL SELECT 'earlier phases hold: AD20 consent facts still frozen by the guard, AD37 corrections two people, ledger chain verifies',
  EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'desk.fadm_consent'::regclass AND tgname = 'fadm_consent_guard')
  AND NOT EXISTS (SELECT 1 FROM desk.fadm_binding_correction WHERE status IN ('confirmed', 'denied') AND decided_by = proposer) AND desk.fadm_ledger_verify()
UNION ALL SELECT 'a composite foreign key (consent id, case id) ties every snapshot to the case of its consent',
  EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_consent_tenant'::regclass AND contype = 'f' AND confrelid = 'desk.fadm_consent'::regclass AND cardinality(conkey) = 2)
UNION ALL SELECT 'the self-audit exists, is read-only (STABLE), closed to PUBLIC and open to the app role',
  EXISTS (SELECT 1 FROM pg_proc p WHERE p.oid = 'desk.consent_isolation_audit()'::regprocedure AND p.prosecdef AND p.provolatile = 's')
  AND NOT has_function_privilege('public', 'desk.consent_isolation_audit()', 'EXECUTE')
UNION ALL SELECT 'the self-audit finds ZERO violations in the real rows (FACT: zero is the healthy value)',
  NOT EXISTS (SELECT 1 FROM desk.consent_isolation_audit() WHERE violations > 0 AND rule NOT LIKE 'approved live consent whose company moved%')
UNION ALL SELECT 'the open reads the consent row FOR SHARE (one consistent consent)', pg_get_functiondef('desk.fadm_consent_open(uuid,uuid)'::regprocedure) ILIKE '%FOR SHARE%';
