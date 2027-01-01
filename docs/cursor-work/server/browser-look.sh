#!/usr/bin/env bash
# BROWSER LOOK (his 1 Jan 2027 10:34 word: "YEH READ ONLY COMMAND DO PHIR USE PHER KE EK HI SQL MAIN USE KO GUARD LAGA DAI GAY?")
# READS ONLY, in one read only transaction: which doors of the database a browser may open today, and whether the database remembers that one ever did.
# It prints names and counts only: no secret, no address, no customer data. The guard is SQL E300; run this again after it.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/browser-look.sh)
set -uo pipefail
if [ -z "${WORKING_URL:-}" ]; then ENV_FILE="${ENV_FILE:-/etc/anexomail/sync.env}"; [ -r "$ENV_FILE" ] || { echo "FAIL: $ENV_FILE nahi mila"; exit 2; }; . "$ENV_FILE" 2>/dev/null; fi
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: database ka pata nahi mila"; exit 2; }
P(){ psql "$WORKING_URL" -X -q -At -F ' | ' -v ON_ERROR_STOP=1 -c "begin transaction read only; $1; commit" 2>/dev/null; }
HEAVY="'billing_apply_entitlement','activate_paid_account','account_purge','account_deletion_request','consume_password_reset_token','account_integrity_release','org_domain_add','org_ledger_append','storage_purge'"
F="from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and p.prokind <> 'w' and p.prorettype not in ('trigger'::regtype, 'event_trigger'::regtype) and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')"
echo "== BROWSER LOOK: sirf padha, kuch nahi badla"
P "select 'guard E300 lagi hai: ' || case when to_regclass('public.browser_events300') is null then 'NAHI' else 'HAAN' end" || { echo "FAIL: database ne jawab nahi diya"; exit 2; }
P "select 'owner ke haq wale darwaze jo BINA sign-in browser khol sakta hai: ' || count(*) filter (where has_function_privilege('anon', p.oid, 'execute')) || ' | jo SIGNED-IN browser khol sakta hai: ' || count(*) filter (where has_function_privilege('authenticated', p.oid, 'execute')) $F"
echo "== bhari darwaze (signed-in browser ke liye)"
P "select p.proname || ' | ' || case when bool_or(has_function_privilege('authenticated', p.oid, 'execute')) then 'KHULA' else 'band' end $F and p.proname in ($HEAVY) group by p.proname order by 1"
P "select 'tables jin par signed-in browser ko seedha haq hai (row rules phir bhi lagti hain): ' || count(*) || ' | un mein bina row security: ' || count(*) filter (where not relrowsecurity) from pg_class where relnamespace = 'public'::regnamespace and relkind in ('r','p') and has_table_privilege('authenticated', oid, 'select, insert, update, delete')"
echo "== kya database ko yaad hai ke kisi browser ne yeh darwaze khole"
S="$(P "select coalesce(to_regclass('extensions.pg_stat_statements')::text, to_regclass('public.pg_stat_statements')::text, '')")"
if [ -z "$S" ]; then echo "pata nahi chal sakta: database calls ki ginti nahi rakhta"
elif [ "$(P "select count(*) from $S where query = '<insufficient privilege>'")" != "0" ]; then echo "pata nahi chal sakta: is login ko doosron ki calls parhne ka haq nahi"
else
  P "with c as (select s.query, s.calls from $S s join pg_roles r on r.oid = s.userid where r.rolname in ('anon','authenticated') and s.dbid = (select oid from pg_database where datname = current_database())),
     f as (select distinct p.proname $F),
     h as (select f.proname, sum(c.calls) n from f join c on c.query ~ ('\\m' || f.proname || '\\M') group by f.proname)
     select 'browser ki taraf se owner wale darwazon ki calls: ' || coalesce(sum(n), 0) || ' | kitne alag darwaze: ' || count(*) || ' | bhari darwazon mein se: ' || coalesce(string_agg(proname || ' x' || n, ', ') filter (where proname in ($HEAVY)), 'koi nahi') from h"
  P "select 'yeh ginti tab se hai: ' || coalesce((select stats_reset::text from ${S}_info), 'maloom nahi') || ' (purani ya bohot kam chalne wali calls database bhool sakta hai)'" || true
fi
echo "== khatam"
