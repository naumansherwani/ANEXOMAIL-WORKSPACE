
-- CHECK E250: reads only. Every row ok = true (the last rows are information).
select item, ok from (
  select 1 as n, 'the seven tables exist with forced row level security (the signing key registry of the 21 Dec 2026 edit included)' as item,
         (select count(*) = 7 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
            and c.relname in ('billing_paid_ledger250', 'billing_paid_events250', 'billing_object_state250', 'billing_currency_units250', 'billing_mesh_gaps250', 'billing_paid_heads250', 'billing_paid_keys250')) as ok
  union all select 2, 'a RESTRICTIVE deny for client roles on all seven, and no client right on them',
         (select count(*) = 7 from pg_policy p where p.polname like 'billing\_%250\_deny\_client' and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated')
                           and g.table_name in ('billing_paid_ledger250', 'billing_paid_events250', 'billing_object_state250', 'billing_currency_units250', 'billing_mesh_gaps250', 'billing_paid_heads250', 'billing_paid_keys250'))
  union all select 3, 'every wall trigger stands and is ENABLE ALWAYS (chain, once-only, only-forward, units, mesh gaps, heads, signing keys)',
         (select count(*) = 14 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('billing_paid_ledger_guard250', 'billing_paid_ledger_trunc250', 'billing_paid_events_guard250',
            'billing_paid_events_trunc250', 'billing_object_state_guard250', 'billing_object_state_trunc250', 'billing_currency_units_guard250', 'billing_currency_units_trunc250',
            'billing_mesh_gaps_guard250', 'billing_mesh_gaps_trunc250', 'billing_paid_heads_guard250', 'billing_paid_heads_trunc250', 'billing_paid_keys_guard250', 'billing_paid_keys_trunc250'))
  union all select 4, 'the verdict (G2): product, price, currency, amount in minor units; only an exact match is ok',
         public.billing_paid_verdict250('p', 'p', null, null, 4000, 4000, 'GBP', 'gbp') = 'ok'
         and public.billing_paid_verdict250('p', 'p', null, null, 4000, 4001, 'GBP', 'GBP') = 'amount_mismatch'
         and public.billing_paid_verdict250('p', 'q', null, null, 4000, 4000, 'GBP', 'GBP') = 'product_mismatch'
         and public.billing_paid_verdict250('p', 'p', 'a', 'b', 4000, 4000, 'GBP', 'GBP') = 'price_mismatch'
         and public.billing_paid_verdict250('p', 'p', null, null, 4000, 4000, 'GBP', 'USD') = 'currency_mismatch'
  union all select 5, 'ISO 4217 minor units: GBP 2, JPY 0, KWD 3, an unknown currency refused',
         public.billing_to_minor250(40.00, 'GBP') = 4000 and public.billing_to_minor250(500, 'JPY') = 500 and public.billing_to_minor250(1.234, 'KWD') = 1234
         and public.billing_to_minor250(1, 'XXZ') is null and public.billing_to_minor250(1.005, 'GBP') is null
  union all select 6, 'the billing chain verifies with SHA-256 AND SHA-512 (live data)', (public.billing_paid_verify250(null) ->> 'ok')::boolean
  union all select 7, 'drift census is EMPTY (every switch-on and stuck intent has its chain line, every head fits, the mesh was told)', not exists (select 1 from public.billing_paid_drift250())
  union all select 8, 'the existing confirm door billing_intent_confirm is still there and untouched by E250 (phase43 body: raises on a mismatch)',
         to_regprocedure('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)') is not null
         and position('payment_amount_mismatch' in pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure)) > 0
         and position('E250' in pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure)) = 0
  union all select 9, 'no client role may run any E250 function; the inner writers are closed to the service role too',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'billing\_%250' or p.proname = 'billing_minor250')
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
         and (not exists (select 1 from pg_roles where rolname = 'service_role')
              or not has_function_privilege('service_role', 'public.billing_paid_append250(uuid,text,text,jsonb)'::regprocedure, 'execute'))
  union all select 10, 'every E250 function has its search_path pinned (E65 rule)',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'billing\_%250%' or p.proname = 'billing_minor250')
                       and not exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
  union all select 11, 'the new columns on billing_intents carry their closed lists',
         (select count(*) = 5 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass
            and c.conname in ('billing_intents_polar_env250_chk', 'billing_intents_paid_marker250_chk', 'billing_intents_review_reason250_chk', 'billing_intents_abandon_reason250_chk', 'billing_intents_price_id250_chk'))
  union all select 12, 'the self-audit holds', (select bool_and(a.ok) from public.billing_paid_audit250() a)
  union all select 13, 'the DDL guard is armed (needs the database owner; info if missing)',
         exists (select 1 from pg_event_trigger e where e.evtname = 'billing_paid_guard250' and e.evtenabled <> 'D')
         and exists (select 1 from pg_event_trigger e where e.evtname = 'billing_paid_guard250_drop' and e.evtenabled <> 'D')
  union all select 14, 'the install line of E250 is on the E225 ledger with SHA-256 AND SHA-512',
         exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E250'
                   and l.payload ->> 'sha256' ~ '^[0-9a-f]{64}$' and l.payload ->> 'sha512' ~ '^[0-9a-f]{128}$')
  union all select 16, 'the role that owns the doors has its own policy on all seven tables (forced row level security, the E224 way)',
         (select count(*) = 7 from pg_policy p where p.polname like 'billing\_%250\_owner\_doors')
  union all select 15, 'every stored signed head fits its chain (RFC 9162 root and SHA-512 recomputed)', not exists (select 1 from public.billing_paid_heads_drift250())
  union all select 17, 'L1: a head is kept only when its key id is a REGISTERED engine key (head wall and head door); the key id is the database''s own (table constraint)',
         position('key_not_registered' in pg_get_functiondef('public.billing_paid_head_store250(bigint,text,text,text)'::regprocedure)) > 0
         and position('billing_paid_keys250' in pg_get_functiondef('public.billing_paid_heads_guard250()'::regprocedure)) > 0
         and exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_paid_keys250'::regclass and c.conname = 'billing_paid_keys250_kid_is_real')
         and public.billing_paid_key_register250('AAAA', 'AAAA') ->> 'error' = 'bad_key'
  union all select 20, 'L6: at most ONE active engine key; the retire door is the owner''s only (never the service role)',
         (select count(*) <= 1 from public.billing_paid_keys250 k where k.retired_at is null)
         and (not exists (select 1 from pg_roles where rolname = 'service_role')
              or not has_function_privilege('service_role', 'public.billing_paid_key_retire250(text,text)'::regprocedure, 'execute'))
  union all select 18, 'every head kept since the first engine key was registered is signed by a registered key (info: heads of the time before the registry = '
           || (select count(*) from public.billing_paid_heads250 h where not exists (select 1 from public.billing_paid_keys250 k where k.kid = split_part(h.sig, '.', 2))
                 and h.at < coalesce((select min(k.at) from public.billing_paid_keys250 k), 'infinity'::timestamptz))::text || ', keys registered = '
           || (select count(*) from public.billing_paid_keys250)::text || ')',
         not exists (select 1 from public.billing_paid_heads250 h where h.at >= coalesce((select min(k.at) from public.billing_paid_keys250 k), 'infinity'::timestamptz)
                       and not exists (select 1 from public.billing_paid_keys250 k where k.kid = split_part(h.sig, '.', 2)))
  union all select 19, 'the customer receipt doors answer a made-up person or payment with not_found (the same for everybody); no client role may run them',
         public.billing_paid_receipt_for250(gen_random_uuid(), gen_random_uuid()) ->> 'error' = 'not_found'
         and public.billing_paid_receipts_for250(gen_random_uuid()) -> 'receipts' = '[]'::jsonb
         and not has_function_privilege('authenticated', 'public.billing_paid_receipt_for250(uuid,uuid,bigint)'::regprocedure, 'execute')
         and not has_function_privilege('anon', 'public.billing_paid_receipts_for250(uuid)'::regprocedure, 'execute')
  union all select 21, 'L9: every stuck intent carries paid_at (Polar said paid), so the Hub count Payment received, service not active sees it',
         not exists (select 1 from public.billing_intents i where i.state = 'stuck' and i.paid_at is null)
) x order by n;

-- information (numbers only)
select item, n from public.billing_paid_counts250();
select public.billing_paid_verifying250(15) as verifying;
