#!/usr/bin/env bash
# ANEXOMAIL AWAM — READ-ONLY look (14 Dec 2026, his 03:57 word): (A) where is alikhan@anexomail.com, (B) are real customer
# accounts ever mixed with test, founder or family accounts. Changes NOTHING (only SELECT). Prints counts; the only addresses
# printed are the ones that contain "alikhan" and the test, founder and family names that are already his own.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/isolation-look.sh) 2>&1 | tail -40
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq -c "$1" 2>&1 | head -"${2:-12}"; }
echo "== A1 auth accounts whose address contains alikhan (address | made | email confirmed | deleted | class)"
P "select lower(u.email)||' | '||to_char(u.created_at,'YYYY-MM-DD')||' | confirmed='||(u.email_confirmed_at is not null)||' | deleted='||(u.deleted_at is not null)||' | '||public.account_class(u.email) from auth.users u where u.email ilike '%alikhan%' order by 1"
echo "== A2 its workspace row (plan | state | anexomail address)"
P "select lower(u.email)||' | '||coalesce(t.plan,'none')||' | '||coalesce(t.status,'-') from public.trial_accounts t join auth.users u on u.id=t.user_id where u.email ilike '%alikhan%'"
echo "== A3 any other table row naming alikhan (sign-up held, identity, profiles): table | rows"
for tb in signup_holds identity_claims profiles account_organisations; do
  [ "$(P "select to_regclass('public.$tb') is not null")" = t ] || continue
  cols="$(P "select string_agg(quote_ident(column_name)||'::text ilike ''%alikhan%''',' or ') from information_schema.columns where table_schema='public' and table_name='$tb' and data_type in ('text','character varying')")"
  [ -n "$cols" ] && echo "$tb | $(P "select count(*) from public.$tb where $cols")"
done
echo "== B1 sign-in accounts by class (counts only)"
P "select c||' = '||n from (select public.account_class(email) as c, count(*) as n from auth.users where deleted_at is null group by public.account_class(email)) x order by c"
echo "== B2 E76 mix report (a test name used by a real person, or the other way): rows"
P "select count(*) from public.account_mix_report()"
echo "== B3 companies where a real person sits in a test, founder or family company, or the other way (counts only)"
P "select count(*) from public.org_members m join public.organisations o on o.id=m.org_id join auth.users mu on mu.id=m.user_id join auth.users ou on ou.id=o.owner_id where (public.account_class(mu.email)='real') <> (public.account_class(ou.email)='real')"
echo "== B4 founder addresses inside awam company member lists (counts only)"
P "select count(*) from public.org_members m join auth.users mu on mu.id=m.user_id where public.account_class(mu.email)='founder'"
echo "== B4b which founder address sits in which awam company (his own founder addresses only) | company domain | owner class | role | status"
P "select lower(mu.email)||' | '||coalesce(o.domain,'-')||' | owner '||public.account_class(ou.email)||' | '||coalesce(m.role::text,'-')||' | '||coalesce(m.status::text,'-') from public.org_members m join auth.users mu on mu.id=m.user_id join public.organisations o on o.id=m.org_id left join auth.users ou on ou.id=o.owner_id where public.account_class(mu.email)='founder'"
echo "== A4 sign-up attempts naming alikhan in other tables of the public schema that have an email column (table | rows)"
for tb in $(P "select table_name from information_schema.columns where table_schema='public' and column_name in ('email','address','handle','requested_email') group by table_name" 40); do
  col="$(P "select string_agg(quote_ident(column_name)||'::text ilike ''%alikhan%''',' or ') from information_schema.columns where table_schema='public' and table_name='$tb' and column_name in ('email','address','handle','requested_email')")"
  n="$(P "select count(*) from public.$tb where $col")"; [ "$n" != "0" ] && echo "$tb | $n"
done
echo "== B5 money tables: rows that belong to a non-real account (E222 wall should keep this 0)"
P "select count(*) from public.revenue_accounts where public.account_class(company)<>'real'"
echo "DONE: read only, nothing was changed"
