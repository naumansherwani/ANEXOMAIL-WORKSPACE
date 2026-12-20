
-- CHECK E251: reads only. Every row ok = true (the last rows are information).
select item, ok from (
  select 1 as n, 'the four new tables exist with forced row level security' as item,
         (select count(*) = 4 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
            and c.relname in ('movein_intake_ledger251', 'movein_intake251', 'movein_intake_heads251', 'movein_stage_map251')) as ok
  union all select 2, 'a RESTRICTIVE deny for client roles on all four, and no client right on them',
         (select count(*) = 4 from pg_policy p where p.polname like 'movein\_%251\_deny\_client' and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated')
                           and g.table_name in ('movein_intake_ledger251', 'movein_intake251', 'movein_intake_heads251', 'movein_stage_map251'))
  union all select 3, 'every wall trigger stands and is ENABLE ALWAYS (paid deal, paid leg, steps, chain, intake, heads, the paid Move-In trigger)',
         (select count(*) = 11 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('movein_deals_paid_wall251', 'movein_payments_paid_wall251',
            'movein_stage_map_guard251', 'movein_stage_map_trunc251', 'movein_intake_ledger_guard251', 'movein_intake_ledger_trunc251', 'movein_intake_guard251',
            'movein_intake_trunc251', 'movein_intake_heads_guard251', 'movein_intake_heads_trunc251', 'movein_intake_trg251'))
  union all select 4, 'the paid Move-In trigger sits on billing_intents (a paid customer never waits for a person to open a case)',
         exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_intents'::regclass and t.tgname = 'movein_intake_trg251' and t.tgenabled = 'A')
  union all select 5, 'ONE deal per paid intent is a database wall (unique index)', exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'movein_deals_source_intent251')
  union all select 6, 'the verdict: only the exact band price in pence, GBP, paid, with a contact is ok',
         public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'GBP', true) = 'ok'
         and public.movein_verdict251('movein', 'paid', '1-5', 56799, 56800, 'GBP', true) = 'amount_mismatch'
         and public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'USD', true) = 'currency_mismatch'
         and public.movein_verdict251('movein', 'open', '1-5', 56800, 56800, 'GBP', true) = 'not_paid'
         and public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'GBP', false) = 'no_contact'
  union all select 7, 'the four bands answer the four Polar prices (568, 1670, 2210, 3350)',
         public.movein_price_for('1-5') = 568 and public.movein_price_for('6-15') = 1670 and public.movein_price_for('16-29') = 2210 and public.movein_price_for('30plus') = 3350
  union all select 8, 'every phase37 state has its customer step, eleven steps, no address in the words',
         not exists (select unnest(enum_range(null::public.movein_state)) except select m.state from public.movein_stage_map251 m)
         and (select max(m.step) from public.movein_stage_map251 m) = 11 and not exists (select 1 from public.movein_stage_map251 m where position('@' in m.next_text) > 0)
  union all select 9, 'the Move-In chain verifies with SHA-256 AND SHA-512 (live data)', ((public.movein_intake_verify251(null)) ->> 'ok')::boolean
  union all select 10, 'drift census is EMPTY (every paid Move-In has its deal or its review; every paid deal its two paid legs, its link, its slot and its chain line)',
         not exists (select 1 from public.movein_intake_drift251())
  union all select 11, 'no client role may run any E251 function except the customer read; the inner writer is closed to the service role too',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%251' and p.proname <> 'movein_my_stage251'
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
         and (not exists (select 1 from pg_roles where rolname = 'service_role')
              or not has_function_privilege('service_role', 'public.movein_intake_append251(uuid,uuid,text,jsonb)'::regprocedure, 'execute'))
  union all select 12, 'every E251 function has its search_path pinned (E65 rule)',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%251%'
                       and not exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
  union all select 13, 'the new columns carry their closed lists (opened_via, paid_gbp, paid in full, covered leg)',
         (select count(*) = 3 from pg_constraint c where c.conrelid = 'public.movein_deals'::regclass
            and c.conname in ('movein_deals_opened_via251_chk', 'movein_deals_paid_gbp251_chk', 'movein_deals_paid_full251_chk'))
         and exists (select 1 from pg_constraint c where c.conrelid = 'public.movein_payments'::regclass and c.conname = 'movein_payments_covered251_chk')
  union all select 14, 'the phase38 one-intent-per-leg index and the phase37 functions are still there (E251 extends, never bends)',
         exists (select 1 from pg_indexes i where i.indexname = 'movein_payments_intent_uidx')
         and to_regprocedure('public.movein_sync_payments(uuid)') is not null and to_regprocedure('public.movein_book_slot(uuid,date)') is not null
         and position('E251' in pg_get_functiondef('public.movein_sync_payments(uuid)'::regprocedure)) = 0
         and position('E251' in pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure)) = 0
  union all select 15, 'the two additive transitions for a move paid in full stand (still gated by the paid leg)',
         exists (select 1 from public.movein_transitions t where t.from_state = 'PLAN_ACCEPTED' and t.to_state = 'DEPOSIT_PAID_50' and t.gate = 'deposit_paid')
         and exists (select 1 from public.movein_transitions t where t.from_state = 'POST_CUTOVER_VERIFIED' and t.to_state = 'FINAL_50_PAID' and t.gate = 'final_paid')
  union all select 16, 'the self-audit holds', (select bool_and(a.ok) from public.movein_intake_audit251() a)
  union all select 17, 'every stored signed head fits its chain (RFC 9162 root and SHA-512 recomputed)', not exists (select 1 from public.movein_intake_heads_drift251())
  union all select 18, 'the role that owns the doors has its own policy on all four tables (forced row level security, the E224 way)',
         (select count(*) = 4 from pg_policy p where p.polname like 'movein\_%251\_owner\_doors')
  union all select 19, 'the DDL guard is armed (needs the database owner; info if missing)',
         exists (select 1 from pg_event_trigger e where e.evtname = 'movein_intake_guard251' and e.evtenabled <> 'D')
         and exists (select 1 from pg_event_trigger e where e.evtname = 'movein_intake_guard251_drop' and e.evtenabled <> 'D')
  union all select 20, 'the install line of E251 is on the E225 ledger with SHA-256 AND SHA-512',
         exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E251'
                   and l.payload ->> 'sha256' ~ '^[0-9a-f]{64}$' and l.payload ->> 'sha512' ~ '^[0-9a-f]{128}$')
) x order by n;

