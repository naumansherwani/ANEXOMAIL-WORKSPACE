
-- CHECK E254: reads only. Every row ok = true (the last rows are information).
select item, ok from (
  select 1 as n, 'the two new tables exist with forced row level security' as item,
         (select count(*) = 2 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
            and c.relname in ('billing_head_copies254', 'billing_head_copy_gaps254')) as ok
  union all select 2, 'a RESTRICTIVE deny for client roles on both, and no client right on them',
         (select count(*) = 2 from pg_policy p where p.polname in ('billing_head_copies254_deny_client', 'billing_head_copy_gaps254_deny_client') and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated')
                           and g.table_name in ('billing_head_copies254', 'billing_head_copy_gaps254'))
  union all select 3, 'every wall trigger and the watcher on the signed heads stand ENABLE ALWAYS',
         (select count(*) = 5 from pg_trigger t where t.tgenabled = 'A'
            and t.tgname in ('billing_head_copies_guard254', 'billing_head_copies_trunc254', 'billing_head_gaps_guard254', 'billing_head_gaps_trunc254', 'billing_head_copy_after254'))
  union all select 4, 'every signed head has ONE copy (heads and copies are equal in number, drift census EMPTY)',
         (select count(*) from public.billing_paid_heads250) = (select count(*) from public.billing_head_copies254)
         and not exists (select 1 from public.billing_head_copy_drift254())
  union all select 5, 'the E225 chain checks with SHA-256 AND SHA-512 and every copy is the line of its head',
         (public.billing_head_copy_verify254() ->> 'ok')::boolean
  union all select 6, 'every copy line on E225 carries the head''s size, root, last SHA-512 and key id exactly as the head table holds them',
         not exists (select 1 from public.billing_head_copies254 c join public.billing_paid_heads250 h on h.tree_size = c.tree_size
                       join public.org_system_ledger225 l on l.seq = c.e225_seq
                      where l.payload ->> 'root' is distinct from h.root or l.payload ->> 'last512' is distinct from h.last512
                         or l.payload ->> 'kid' is distinct from split_part(h.sig, '.', 2) or (l.payload ->> 'tree_size')::bigint <> h.tree_size)
  union all select 7, 'the copy text is fixed (a changed text would stop every copy matching its head)',
         public.billing_head_copy_text254(3, 'r', 'l', 'x.k.y') = E'anexo-billing-head-copy-v1\n3\nr\nl\nk\n' || encode(sha256(convert_to('x.k.y', 'UTF8')), 'hex') || E'\n' || encode(sha512(convert_to('x.k.y', 'UTF8')), 'hex')
  union all select 8, 'the doors answer as data: a size that is no size and a head that does not exist are refused (nothing is written)',
         public.billing_head_copy254(0) ->> 'error' = 'bad_size' and public.billing_head_copy254(999999999) ->> 'error' = 'head_unknown'
  union all select 9, 'no client role and not the service role may run any E254 function',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'billing\_head\_%254'
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')
                            or (exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'execute'))))
  union all select 10, 'every E254 function has its search_path pinned (E65 rule)',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'billing\_head\_%254'
                       and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
  union all select 11, 'the E250 head door, the head guard and the E225 writer are untouched (E254 only watches)',
         to_regprocedure('public.billing_paid_head_store250(bigint,text,text,text)') is not null and to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null
         and exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_heads250'::regclass and t.tgname = 'billing_paid_heads_guard250' and t.tgenabled = 'A')
  union all select 12, 'the self-audit holds (walls, forced RLS, watcher, no drift)',
         (select bool_and(a.ok) from public.billing_head_copy_audit254() a)
  union all select 13, 'the install line of E254 is on the E225 ledger with SHA-256 AND SHA-512',
         exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E254' and length(l.payload ->> 'sha256') = 64 and length(l.payload ->> 'sha512') = 128)
  union all select 100, 'info: signed heads kept', true
  union all select 101, 'info: copies on the E225 ledger ' || (select count(*) from public.billing_head_copies254)::text, true
  union all select 102, 'info: copy gaps ever written ' || (select count(*) from public.billing_head_copy_gaps254)::text, true
) q order by n;
