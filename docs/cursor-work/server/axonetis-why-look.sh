#!/usr/bin/env bash
# ANEXOMAIL AWAM, BL-AWAM-BASE step BASE-18 (13 Dec 2026): WHY does the name axonetis still sit on the buyer companies?
# His 20:27 paste: the WEB line said "axonetis naam hata diya = 5 5 1" (5 companies, 5 account rows, 1 domain row) and
# the domain row really changed, but the look right after still showed the companies with the old name.
# READ ONLY: only SELECT and grep -l, nothing is changed. Prints company ids (8 characters), domain labels, times,
# event kinds, trigger and function NAMES. Never a password, token, key or another person's address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/axonetis-why-look.sh) 2>&1 | tail -60
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-230; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -2 | cut -c1-230; }
HAS(){ [ "$(P -c "select to_regclass('$1') is not null")" = "t" ]; }
SEEDS="'basic.buyer@anexomail.com','pro.buyer@anexomail.com','pro.buyer2@anexomail.com','business.buyer@anexomail.com','bpro.buyer@anexomail.com','business.max.test@anexomail.com','business.premium.test@anexomail.com'"
OWNED="select o.id from public.organisations o join auth.users u on u.id=o.owner_id where lower(u.email) in ($SEEDS)"

echo "== 1 the domain of each seed company NOW, in both tables (organisations / account_organisations)"
P -c "select left(o.id::text,8)||' | '||split_part(u.email,'@',1)||' | organisations='||coalesce(o.domain,'none')||' | account_organisations='||coalesce((select a.domain from public.account_organisations a where a.id=o.id),'no row')||coalesce(' | updated='||to_char((to_jsonb(o)->>'updated_at')::timestamptz,'DD Mon HH24:MI'),'') from public.organisations o join auth.users u on u.id=o.owner_id where lower(u.email) in ($SEEDS) order by u.email"

echo "== 2 the domain history of those companies (org_events, E129 chain; the newest 4 per company)"
if HAS public.org_events; then
  P -c "select left(e.org_id::text,8)||' | seq '||e.seq||' | '||e.event_type||' | '||to_char(e.created_at,'DD Mon HH24:MI:SS')||' | '||case when e.detail->>'domain_sha256' is null then '-' when e.detail->>'domain_sha256'=encode(sha256(convert_to(split_part(o.domain,'.',1)||'.example.com','UTF8')),'hex') then 'set to the example.com name' when e.detail->>'domain_sha256'=encode(sha256(convert_to(split_part(o.domain,'.',1)||'.axonetis.com','UTF8')),'hex') then 'set to the axonetis name' else 'set to another name' end||' | actor='||coalesce(left(e.actor::text,8),'none') from (select e.*, row_number() over (partition by org_id order by seq desc) rn from public.org_events e where e.org_id in ($OWNED) and e.event_type in ('domain_set','domain_cleared','created')) e join public.organisations o on o.id=e.org_id where e.rn<=4 order by e.org_id, e.seq"
else echo "org_events: MISSING"; fi

echo "== 3 triggers on the three tables (name | on | enabled | function)"
P -c "select t.tgname||' | '||c.relname||' | '||t.tgenabled::text||' | '||p.proname from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace join pg_proc p on p.oid=t.tgfoid where n.nspname='public' and c.relname in ('organisations','account_organisations','org_domains') and not t.tgisinternal order by c.relname, t.tgname"

echo "== 4 database functions whose body names axonetis or sets an organisation domain from a seed (names only)"
P -c "select n.nspname||'.'||p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname not in ('pg_catalog','information_schema') and (p.prosrc ilike '%axonetis%') order by 1" | grep . | sed "s/^/   names axonetis: /"
if HAS cron.job; then P -c "select 'cron job '||jobid||' | '||schedule||' | '||left(regexp_replace(command,'\s+',' ','g'),120) from cron.job where command ilike '%organisation%' or command ilike '%axonetis%' or command ilike '%seed%'"; else echo "   cron.job: not present"; fi

echo "== 5 files on this server that still name axonetis (names only)"
for d in /opt/anexomail-web/docs/cursor-work/server /opt/anexomail-web/server /etc/cron.d /etc/anexomail /usr/local/sbin /root/test-accounts; do
  [ -d "$d" ] || continue
  grep -rIl --exclude-dir=node_modules --exclude-dir=.git -i axonetis "$d" 2>/dev/null | head -8 | sed 's/^/   /'
done
echo "DONE: read only, nothing was changed"
