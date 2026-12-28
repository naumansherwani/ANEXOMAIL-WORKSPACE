
-- AD87-check.sql: every row must end in t (awam-sql.sh refuses a row ending in f; the PROOF line counts the rows).
select 'the 24 hub doors stand as data, 9 read', (select count(*) = 24 and count(*) filter (where kind = 'read') = 9 from cp.hub_deck_door87)
union all select 'the founder doors are not in the hub list, the Move-In invoice is (his 28 Dec 2026 09:23 word)', not exists (select 1 from cp.hub_deck_door87 where door in ('overview','revenue/overview','ai/credits/overview','ai-agents','ai-mail','ai-mail/approve')) and exists (select 1 from cp.hub_deck_door87 where door = 'movein/invoice' and kind = 'write')
union all select 'the record verifies with SHA-256 AND SHA-512', (cp.hub_deck_verify87() ->> 'ok')::boolean
union all select 'four walls stand ENABLE ALWAYS', (select count(*) = 4 from pg_trigger where tgname in ('deck_wall87','deck_empty87') and tgenabled = 'A')
union all select 'forced row security on both tables', (select count(*) = 2 from pg_class where relnamespace = 'cp'::regnamespace and relname in ('hub_deck_door87','hub_deck_ledger87') and relforcerowsecurity)
union all select 'the hub login runs the two doors', not exists (select 1 from pg_roles where rolname = 'cp_lookup') or (has_function_privilege('cp_lookup', 'cp.hub_deck_read(text)', 'execute') and has_function_privilege('cp_lookup', 'cp.hub_deck_write(text,text,jsonb,uuid,boolean)', 'execute'))
union all select 'the hub login holds no table right', not exists (select 1 from pg_roles where rolname = 'cp_lookup') or not (has_table_privilege('cp_lookup', 'cp.hub_deck_ledger87', 'select') or has_table_privilege('cp_lookup', 'cp.hub_deck_ledger87', 'insert'))
union all select 'no client role runs a hub door', not exists (select 1 from pg_roles r where r.rolname in ('anon','authenticated') and has_schema_privilege(r.rolname, 'cp', 'usage') and has_function_privilege(r.rolname, 'cp.hub_deck_write(text,text,jsonb,uuid,boolean)', 'execute'))
union all select 'the company switch and the CRM switch are real', not exists (select 1 from cp.hub_deck_drift87() where what like '%switch_not_real%')
union all select 'the DDL guard is armed', (select count(*) = 2 from pg_event_trigger where evtname in ('hub_deck_ddl87','hub_deck_drop87') and evtenabled = 'A')
union all select 'the drift census is empty', not exists (select 1 from cp.hub_deck_drift87())
union all select 'no money key leaves any read door', not exists (select 1 from cp.hub_deck_door87 d where d.kind = 'read' and cp.hub_deck_read(d.door)::text ~* '"[a-z_]*(amount|price|_gbp|invoice|payment|mrr)[a-z_]*":');
