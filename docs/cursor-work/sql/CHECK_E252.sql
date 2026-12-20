
-- CHECK E252: reads only. Every row ok = true (the last row is information).
select item, ok from (
  select 1 as n, 'the three new tables exist with forced row level security' as item,
         (select count(*) = 3 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
            and c.relname in ('movein_m3_ledger252', 'movein_answers252', 'movein_plan_replies252')) as ok
  union all select 2, 'a RESTRICTIVE deny for client roles on all three, and no client right on them',
         (select count(*) = 3 from pg_policy p where p.polname like 'movein\_%252\_deny\_client' and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated')
                           and g.table_name in ('movein_m3_ledger252', 'movein_answers252', 'movein_plan_replies252'))
  union all select 3, 'every wall trigger stands and is ENABLE ALWAYS (chain, answers, plan replies; rows and truncate)',
         (select count(*) = 6 from pg_trigger t where t.tgenabled = 'A'
            and t.tgname in ('movein_m3_ledger_guard252', 'movein_m3_ledger_trunc252', 'movein_m3_rows_guard252', 'movein_m3_rows_trunc252'))
  union all select 4, 'the mailbox rule: a count is taken only inside the paid band',
         public.movein_mailboxes_verdict252('1-5', 5) = 'ok' and public.movein_mailboxes_verdict252('1-5', 6) = 'mailboxes_over_band'
         and public.movein_mailboxes_verdict252('6-15', 16) = 'mailboxes_over_band' and public.movein_mailboxes_verdict252('16-29', 30) = 'mailboxes_over_band'
         and public.movein_mailboxes_verdict252('30plus', 0) = 'mailboxes_too_few' and public.movein_mailboxes_verdict252('huge', 3) = 'unknown_band'
  union all select 5, 'the date window rule: at least 7 days ahead, at most 60 days long, inside one year',
         public.movein_window_verdict252(current_date + 7, current_date + 67, current_date) = 'ok'
         and public.movein_window_verdict252(current_date + 6, current_date + 20, current_date) = 'window_too_soon'
         and public.movein_window_verdict252(current_date + 7, current_date + 68, current_date) = 'window_too_long'
         and public.movein_window_verdict252(current_date + 330, current_date + 366, current_date) = 'window_too_far'
         and public.movein_window_verdict252(current_date + 20, current_date + 10, current_date) = 'window_order'
  union all select 6, 'the doors answer a refusal as data in plain words (a made-up deal: not found, the same for everybody)',
         public.movein_answers_set252(gen_random_uuid(), gen_random_uuid(), 'gmail', 3, current_date + 10, current_date + 20) ->> 'error' = 'not_found'
         and public.movein_plan_reply252(gen_random_uuid(), gen_random_uuid(), 'accept') ->> 'error' = 'not_found'
         and public.movein_m3_view252(gen_random_uuid(), gen_random_uuid()) is null
         and public.movein_m3_receipt252(gen_random_uuid(), gen_random_uuid(), 1) ->> 'error' = 'not_found'
  union all select 7, 'ONE accept per deal is a database wall (unique index)', exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'movein_plan_replies252_one_accept')
  union all select 8, 'the answers chain verifies with SHA-256 AND SHA-512 (live data)', ((public.movein_m3_verify252(null)) ->> 'ok')::boolean
  union all select 9, 'drift census is EMPTY (every answer and reply has its chain line with both hashes; no row changed behind the wall)',
         not exists (select 1 from public.movein_m3_drift252())
  union all select 10, 'no client role may run any E252 function; the inner writers are closed to the service role too',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%252'
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
         and (not exists (select 1 from pg_roles where rolname = 'service_role')
              or (not has_function_privilege('service_role', 'public.movein_m3_append252(uuid,text,jsonb)'::regprocedure, 'execute')
                  and has_function_privilege('service_role', 'public.movein_answers_set252(uuid,uuid,text,integer,date,date,text)'::regprocedure, 'execute')
                  and has_function_privilege('service_role', 'public.movein_plan_reply252(uuid,uuid,text,text)'::regprocedure, 'execute')))
  union all select 11, 'every E252 function has its search_path pinned (E65 rule)',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%252%'
                       and not exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
  union all select 12, 'the phase38 state road and the E251 steps are untouched (E252 extends, never bends)',
         to_regprocedure('public.movein_transition(uuid,public.movein_state,text,text,text,uuid)') is not null
         and position('E252' in pg_get_functiondef('public.movein_transition(uuid,public.movein_state,text,text,text,uuid)'::regprocedure)) = 0
         and position('E252' in pg_get_functiondef('public.movein_stage251(uuid)'::regprocedure)) = 0
         and (select max(m.step) from public.movein_stage_map251 m) = 11
  union all select 13, 'the self-audit holds', (select bool_and(a.ok) from public.movein_m3_audit252() a)
  union all select 14, 'the DDL guard is armed (needs the database owner; info if missing)',
         exists (select 1 from pg_event_trigger e where e.evtname = 'movein_m3_guard252' and e.evtenabled <> 'D')
         and exists (select 1 from pg_event_trigger e where e.evtname = 'movein_m3_guard252_drop' and e.evtenabled <> 'D')
  union all select 15, 'the install line of E252 is on the E225 ledger with SHA-256 AND SHA-512',
         exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E252'
                   and l.payload ->> 'sha256' ~ '^[0-9a-f]{64}$' and l.payload ->> 'sha512' ~ '^[0-9a-f]{128}$')
  union all select 16, 'info: ' || coalesce((select string_agg(c.item || ' ' || c.n::text, ', ') from public.movein_m3_counts252() c), 'no counts'), true
) q order by n;
