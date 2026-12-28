
-- AD88 CHECK (awam P7 K11.3.C, Desk database): every row must be true
SELECT 'the 15 change doors stand, 8 need a hardware touch' AS what, (SELECT count(*) = 15 AND count(*) FILTER (WHERE needs_touch) = 8 FROM desk.fadm_hub_door) AS ok
UNION ALL SELECT 'forced RLS on both tables', (SELECT count(*) = 2 FROM pg_class c WHERE c.oid IN ('desk.fadm_hub_door'::regclass, 'desk.fadm_hub_change'::regclass) AND c.relrowsecurity AND c.relforcerowsecurity)
UNION ALL SELECT 'the record is chained and frozen (3 triggers, always on)', (SELECT count(*) = 3 FROM pg_trigger t WHERE t.tgrelid = 'desk.fadm_hub_change'::regclass AND NOT t.tgisinternal AND t.tgenabled = 'A')
UNION ALL SELECT 'desk_app has no right on the record', NOT has_table_privilege('desk_app', 'desk.fadm_hub_change', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_hub_change', 'INSERT')
UNION ALL SELECT 'desk_app can run the door and the verify', has_function_privilege('desk_app', 'desk.fadm_hub_change_begin(uuid,text,text,uuid,bigint)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_hub_change_verify()', 'EXECUTE')
UNION ALL SELECT 'PUBLIC can run neither', NOT has_function_privilege('public', 'desk.fadm_hub_change_begin(uuid,text,text,uuid,bigint)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_hub_change_verify()', 'EXECUTE')
UNION ALL SELECT 'the door is SECURITY DEFINER with a fixed search_path', (SELECT p.prosecdef AND p.proconfig::text LIKE '%search_path%' FROM pg_proc p WHERE p.oid = 'desk.fadm_hub_change_begin(uuid,text,text,uuid,bigint)'::regprocedure)
UNION ALL SELECT 'a stranger is refused', desk.fadm_hub_change_begin('00000000-0000-4000-8000-000000000000', 'movein/dns', repeat('a', 64), '00000000-0000-4000-8000-000000000001', NULL) ->> 'why' = 'not_chairman'
UNION ALL SELECT 'the chain verifies with SHA-256 AND SHA-512', desk.fadm_hub_change_verify();
