-- AD46 CHECK (Key Transparency B12 part 2: signed head read, head history, AS OF view, head self-audit): every row must be true
SELECT 'the four doors exist, are SECURITY DEFINER with a pinned search_path and closed to PUBLIC' AS rule,
  (SELECT count(*) FROM pg_proc WHERE oid IN ('desk.keylog_signed_head()'::regprocedure, 'desk.keylog_heads(integer)'::regprocedure, 'desk.keylog_as_of(timestamptz)'::regprocedure, 'desk.keylog_head_audit()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 4
  AND NOT has_function_privilege('public', 'desk.keylog_signed_head()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_heads(integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_as_of(timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_head_audit()', 'EXECUTE')
UNION ALL SELECT 'the app role may run them but has no right on the head or event table',
  NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.keylog_signed_head()', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.keylog_head_audit()', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_head', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_event', 'SELECT'))
UNION ALL SELECT 'the signed head answers a closed state (ok or none)', desk.keylog_signed_head() ->> 'state' IN ('ok', 'none')
UNION ALL SELECT 'the AS OF view answers a closed state and refuses a missing time', desk.keylog_as_of(clock_timestamp()) ->> 'state' = 'ok' AND desk.keylog_as_of(NULL) ->> 'state' = 'bad_time'
UNION ALL SELECT 'the head history is an array of at most 50', jsonb_typeof(desk.keylog_heads(1000)) = 'array' AND jsonb_array_length(desk.keylog_heads(1000)) <= 50
UNION ALL SELECT 'the audit ledger word is on the closed list', EXISTS (SELECT 1 FROM desk.fadm_ledger_kind WHERE kind = 'key.audit')
UNION ALL SELECT 'a stored head, when there is one, carries the derived C2SP body', NOT EXISTS (SELECT 1 FROM desk.fadm_key_head h WHERE h.body <> desk.key_head_body(h.tree_size, h.root_hash))
UNION ALL SELECT 'the head self-audit finds no head out of order and no bad key id or signature (FACT)', (desk.keylog_head_audit() ->> 'heads_out_of_order')::int = 0 AND (desk.keylog_head_audit() ->> 'heads_with_bad_key_or_signature')::int = 0
UNION ALL SELECT 'the key log audit of AD45 still finds nothing (FACT)', (desk.keylog_audit() ->> 'heads_not_matching_tree')::int = 0 AND (desk.keylog_audit() ->> 'heads_not_consistent')::int = 0 AND (desk.keylog_audit() ->> 'leaf_mismatch')::int = 0
UNION ALL SELECT 'the ledger chain verifies', desk.fadm_ledger_verify();
