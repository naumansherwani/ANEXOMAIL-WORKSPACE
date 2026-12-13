#!/usr/bin/env bash
# ANEXOMAIL AWAM, BL-AWAM-BASE step BASE-16: is every package's test account its OWN company, and where does the name
# axonetis still sit? (13 Dec 2026, his word: every package individual, nothing connected to axonetis or to Business Pro,
# prove it with a read-only command on my server).
# READ ONLY: only SELECT, nothing is changed. It prints the six known test account names, company names, domain names,
# yes or no and counts. It never prints a password, token, key, verify token or any other person's address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/account-individual-look.sh) 2>&1 | tail -70
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1 | cut -c1-230; }
HAS(){ [ "$(P -c "select to_regclass('$1') is not null")" = "t" ]; }
NEEDLE="${NEEDLE:-axonetis}"
case "$NEEDLE" in *[!a-z0-9.-]*|"") echo "FAIL: NEEDLE may hold only a-z 0-9 . -"; exit 2;; esac
ACCTS="business.max.test business.premium.test bpro.buyer business.buyer pro.buyer basic.buyer"
LIST="'business.max.test@anexomail.com','business.premium.test@anexomail.com','bpro.buyer@anexomail.com','business.buyer@anexomail.com','pro.buyer@anexomail.com','basic.buyer@anexomail.com'"
for t in auth.users public.organisations public.org_members; do HAS "$t" || { echo "FAIL: $t missing"; exit 2; }; done
BAD=0

echo "== 1 each package's test account: its plan, its company, and who else is inside that company"
for a in $ACCTS; do
  e="$a@anexomail.com"
  uid=$(P -c "select id from auth.users where lower(email)='$e' limit 1")
  if [ -z "$uid" ]; then echo "$a: account not found"; continue; fi
  plan="n/a"; HAS public.trial_accounts && plan=$(P -c "select coalesce((select coalesce(plan,'none')||'/'||status from public.trial_accounts where user_id='$uid' limit 1),'no row')")
  ent="n/a";  HAS public.entitlement_state && ent=$(P -c "select coalesce((select coalesce(plan,'none') from public.entitlement_state where user_id='$uid'),'no row')")
  ncomp=$(P -c "select count(distinct org_id) from public.org_members where user_id='$uid'")
  echo "$a: plan=$plan entitlement=$ent companies=$ncomp"
  [ "$ncomp" = "1" ] || [ "$ncomp" = "0" ] || BAD=1
  P -c "select '   company '||left(o.id::text,8)||' | name='||o.name||' | domain='||coalesce(o.domain,'none')||' | owner_is_this_account='||(o.owner_id='$uid')||' | active_members='||(select count(*) from public.org_members m2 where m2.org_id=o.id and coalesce(m2.status,'active')='active')||' | this_account_role='||m.role::text from public.org_members m join public.organisations o on o.id=m.org_id where m.user_id='$uid' order by o.created_at"
done

echo "== 2 is any company shared by two test accounts (must be none: every package is its own company)"
r=$(P -c "select left(o.id::text,8)||' | '||o.name||' | '||string_agg(split_part(u.email,'@',1),', ' order by u.email) from public.org_members m join auth.users u on u.id=m.user_id join public.organisations o on o.id=m.org_id where lower(u.email) in ($LIST) group by o.id, o.name having count(distinct m.user_id) > 1")
if [ -z "$r" ]; then echo "none"; else echo "$r"; BAD=1; fi

echo "== 3 is a test account inside a company owned by somebody else (must be none)"
r=$(P -c "select split_part(u.email,'@',1)||' sits in '||left(o.id::text,8)||' | '||o.name from public.org_members m join auth.users u on u.id=m.user_id join public.organisations o on o.id=m.org_id where lower(u.email) in ($LIST) and o.owner_id <> m.user_id")
if [ -z "$r" ]; then echo "none"; else echo "$r"; BAD=1; fi

echo "== 4 every place the name '$NEEDLE' still sits (who owns it: a test account, or another account)"
OWN="case when lower(u.email) in ($LIST) then 'test account '||split_part(u.email,'@',1) when u.id is null then 'no owner row' else 'another account (not one of the six)' end"
HITS=0
r=$(P -c "select 'organisations: '||left(o.id::text,8)||' | name='||o.name||' | domain='||coalesce(o.domain,'none')||' | owner='||($OWN) from public.organisations o left join auth.users u on u.id=o.owner_id where o.name ilike '%$NEEDLE%' or o.domain ilike '%$NEEDLE%' or o.slug ilike '%$NEEDLE%'"); [ -n "$r" ] && { echo "$r"; HITS=1; }
if HAS public.account_organisations; then
  r=$(P -c "select 'account_organisations: '||left(o.id::text,8)||' | name='||o.name||' | domain='||coalesce(o.domain,'none')||' | owner='||($OWN) from public.account_organisations o left join auth.users u on u.id=o.created_by where o.name ilike '%$NEEDLE%' or o.domain ilike '%$NEEDLE%' or o.slug ilike '%$NEEDLE%'"); [ -n "$r" ] && { echo "$r"; HITS=1; }
fi
if HAS public.org_domains; then
  r=$(P -c "select 'org_domains: '||d.domain||' | status='||d.status||' | company='||left(d.org_id::text,8)||' '||coalesce(o.name,'(no company row)')||' | owner='||($OWN) from public.org_domains d left join public.organisations o on o.id=d.org_id left join auth.users u on u.id=o.owner_id where d.domain ilike '%$NEEDLE%'"); [ -n "$r" ] && { echo "$r"; HITS=1; }
fi
if HAS public.mail_domains; then
  r=$(P -c "select 'mail_domains: '||d.domain||' | primary='||d.is_primary||' | company='||coalesce(left(d.org_id::text,8),'none') from public.mail_domains d where d.domain ilike '%$NEEDLE%'"); [ -n "$r" ] && { echo "$r"; HITS=1; }
fi
if HAS public.org_addresses; then
  n=$(P -c "select count(*) from public.org_addresses where address ilike '%$NEEDLE%'"); [ "$n" != "0" ] && { echo "org_addresses: $n address(es) on a $NEEDLE domain"; HITS=1; }
fi
n=$(P -c "select count(*) from auth.users where email ilike '%$NEEDLE%'"); [ "$n" != "0" ] && { echo "sign-in accounts with a $NEEDLE address: $n"; HITS=1; }
[ "$HITS" = "0" ] && echo "none: the name does not sit in any company, domain or address table"

echo "== 5 all customer domains on the system today (domain, state, which company)"
if HAS public.org_domains; then
  P -c "select d.domain||' | status='||d.status||' | txt='||d.txt_ok||' mx='||d.mx_ok||' spf='||d.spf_ok||' dkim='||d.dkim_ok||' dmarc='||d.dmarc_ok||' | company='||left(d.org_id::text,8)||' '||coalesce(o.name,'(no company row)') from public.org_domains d left join public.organisations o on o.id=d.org_id order by d.created_at"
else echo "org_domains: MISSING"; fi
if HAS public.mail_domains; then
  P -c "select 'mail_domains: '||d.domain||' | primary='||d.is_primary||' | company='||coalesce(left(d.org_id::text,8),'none') from public.mail_domains d order by d.created_at"
fi

echo "== VERDICT"
if [ "$BAD" = "0" ]; then echo "INDIVIDUAL: every test account found is in exactly one company and owns it itself; no company is shared between packages."
else echo "NOT INDIVIDUAL: see sections 1 to 3 above (a shared company, or an account inside another owner's company)."; fi
if [ "$HITS" = "0" ]; then echo "NAME: '$NEEDLE' is not connected to any company, domain or address."
else echo "NAME: '$NEEDLE' still sits in the rows of section 4. Nothing was removed; Claude reads this paste and gives the exact way."; fi
echo "DONE: read only, nothing was changed"
