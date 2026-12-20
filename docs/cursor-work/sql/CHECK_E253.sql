
-- CHECK E253: reads only. Every row ok = true (the last row is information).
select item, ok from (
  select 1 as n, 'the three new tables exist with forced row level security' as item,
         (select count(*) = 3 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
            and c.relname in ('movein_stage_ledger253', 'movein_heads253', 'movein_stage_gaps253')) as ok
  union all select 2, 'a RESTRICTIVE deny for client roles on all three, and no client right on them',
         (select count(*) = 3 from pg_policy p where p.polname like 'movein\_%253\_deny\_client' and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated')
                           and g.table_name in ('movein_stage_ledger253', 'movein_heads253', 'movein_stage_gaps253'))
  union all select 3, 'every wall trigger and the watcher of the deal steps stand ENABLE ALWAYS',
         (select count(*) = 7 from pg_trigger t where t.tgenabled = 'A'
            and t.tgname in ('movein_stage_ledger_guard253', 'movein_stage_ledger_trunc253', 'movein_heads_guard253', 'movein_heads_trunc253',
                             'movein_stage_gaps_guard253', 'movein_stage_gaps_trunc253', 'movein_stage_watch253'))
  union all select 4, 'the stage chain verifies with SHA-256 AND SHA-512 (live data)',
         ((public.movein_stage_verify253(null)) ->> 'ok')::boolean
  union all select 5, 'every deal has a line for the step it is on now; every kept head fits its chain (drift census EMPTY)',
         not exists (select 1 from public.movein_m4_drift253())
  union all select 6, 'a head is kept only with BOTH signatures in shape (Ed25519 AND ML-DSA-65); one signature alone is refused',
         not public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797800000.' || repeat('E', 86) || '.')
         and (select bool_and(public.calendar_record_sig_shape249(h.sig)) is not false from public.movein_heads253 h)
  union all select 7, 'only the two customer chains (stage, answers) can have heads; the head text is fixed',
         public.movein_chain_ok253('stage') and public.movein_chain_ok253('m3') and not public.movein_chain_ok253('x')
         and public.movein_head_text253('stage', 3, 'r', 'l') = E'anexo-movein-head-v1\nstage\n3\nr\nl'
  union all select 8, 'the head store refuses as data a root that is not the real one (made-up chain size answers size_not_real)',
         public.movein_head_store253('stage', 999999999, repeat('a', 64), repeat('b', 128), 'v1.' || repeat('a', 16) || '.1797800000.' || repeat('E', 86) || '.' || repeat('Q', 4412)) ->> 'error'
           in ('size_not_real', 'root_differs')
  union all select 9, 'the doors answer a made-up deal with not found (the same for everybody)',
         public.movein_stage_lines253(gen_random_uuid(), gen_random_uuid()) ->> 'error' = 'not_found'
         and public.movein_stage_receipt253(gen_random_uuid(), gen_random_uuid(), 1) ->> 'error' = 'not_found'
  union all select 10, 'no client role may run any E253 function; the inner writer and the watcher are closed to the service role too',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%253'
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
         and (not exists (select 1 from pg_roles where rolname = 'service_role')
              or not has_function_privilege('service_role', 'public.movein_stage_append253(uuid,text,text,text)', 'execute'))
  union all select 11, 'every E253 function has its search_path pinned (E65 rule)',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%253'
                       and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
  union all select 12, 'the phase38 state road, the E251 steps and the E252 doors are untouched (E253 only watches)',
         to_regprocedure('public.movein_transition(uuid,public.movein_state,text,text,text,uuid)') is not null
         and to_regprocedure('public.movein_stage251(uuid)') is not null and to_regprocedure('public.movein_answers_set252(uuid,uuid,text,integer,date,date,text)') is not null
  union all select 13, 'the self-audit holds',
         (select bool_and(a.ok) from public.movein_m4_audit253() a)
  union all select 14, 'the DDL guard is armed (needs the database owner; info if missing)',
         exists (select 1 from pg_event_trigger e where e.evtname = 'movein_m4_guard253' and e.evtenabled <> 'D')
         or not exists (select 1 from pg_roles r where r.rolname = current_user and r.rolsuper)
  union all select 15, 'the install line of E253 is on the E225 ledger with SHA-256 AND SHA-512',
         exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E253'
                   and l.payload ->> 'sha256' ~ '^[0-9a-f]{64}$' and l.payload ->> 'sha512' ~ '^[0-9a-f]{128}$')
  union all select 16, 'info: ' || coalesce((select string_agg(c.item || ' ' || c.n::text, ', ') from public.movein_m4_counts253() c), 'no counts'), true
) q order by n;
