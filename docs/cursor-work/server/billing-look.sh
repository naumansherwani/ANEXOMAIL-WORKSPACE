#!/usr/bin/env bash
# ANEXOMAIL AWAM, Basic Bun zero, billing-sync plan step 1 (his 17 Dec 2026 05:28 word: "MERI HAAN HAIN" to the read-only command, then B1).
# READ ONLY. Changes nothing. Never prints a value of a key or token, never an id, an email, an amount of one customer or a checkout id.
# Prints: billing intents per state (counts), open intents waiting on a checkout (counts by age), which billing env names are SET (names only), who still calls the Bun minute job, the Rust billing doors, and the
# Polar payment engine state (pm2 name only).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/billing-look.sh) 2>&1 | tail -45
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq -F ' | ' "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-200; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -1 | cut -c1-200; }
have(){ [ "$(P -c "select to_regclass('public.$1') is not null")" = "t" ]; }

echo "== 1. billing_intents per state (counts only)"
if have billing_intents; then
  P -c "select coalesce(state,'(none)'), count(*) from public.billing_intents group by 1 order by 2 desc"
  echo "== 2. open intents that already have a checkout, by age (these are what B1 and B2 settle)"
  P -c "select case when created_at > now() - interval '1 hour' then 'under 1 hour' when created_at > now() - interval '1 day' then '1 hour to 1 day' else 'older than 1 day' end, count(*)
          from public.billing_intents where state = 'open' and polar_checkout_id is not null group by 1 order by 1"
  echo "== 3. guest intents (visitor checkout) per state"
  P -c "select case when user_id is null then 'no account yet' else 'has account' end, coalesce(state,'(none)'), count(*) from public.billing_intents group by 1,2 order by 1,2"
else
  echo "   billing_intents table nahi"
fi

echo "== 5. ledger lines for billing in the E225 system ledger (counts only; 0 = BILL-5 needs its own line)"
if have org_system_ledger225; then
  P -c "select kind, count(*) from public.org_system_ledger225 where kind ilike '%bill%' or kind ilike '%intent%' group by 1 order by 1"
  [ -z "$(P -c "select 1 from public.org_system_ledger225 where kind ilike '%bill%' or kind ilike '%intent%' limit 1")" ] && echo "   none yet"
else
  echo "   org_system_ledger225 table nahi"
fi

echo "== 6. billing env names that are SET (names only, never values)"
for f in /opt/anexomail/.env /opt/anexomail-rust/.env; do
  [ -r "$f" ] || continue
  names="$(grep -E '^(POLAR_[A-Z0-9_]+|CRON_SECRET)=' "$f" 2>/dev/null | awk -F= 'length($2)>0 {print $1}' | sort -u | tr '\n' ' ')"
  echo "   $f: ${names:-none}"
done

echo "== 7. who calls the Bun minute job (/api/public/billing/sync)"
( crontab -l 2>/dev/null; cat /etc/cron.d/* 2>/dev/null ) | grep -n "billing/sync" | sed -E 's/(x-anexomail-cron:)[^"'"'"' ]+/\1<hidden>/g' | cut -c1-160 || true
[ -z "$( ( crontab -l 2>/dev/null; cat /etc/cron.d/* 2>/dev/null ) | grep 'billing/sync')" ] && echo "   no cron line found"

echo "== 8. Rust engine answers the billing doors without a sign-in (401 = the engine is up; WITHOUT a sign-in it says 401 for every door, so this does not prove a door exists)"
for p in billing.subscription billing.state billing.settle billing.intentState; do
  c="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' --data '{}' "http://127.0.0.1:3200/rpc/$p" 2>/dev/null)"
  case "$c" in [0-9][0-9][0-9]) ;; *) c="?" ;; esac
  echo "   $p : $c"
done

echo "== 9. Polar payment engine (pm2 state only; its code is never touched)"
command -v pm2 >/dev/null && pm2 jlist 2>/dev/null | python3 -c "import sys,json
try:
  for x in json.load(sys.stdin):
    n=x.get('name','')
    if 'polar' in n: print('  ', n, x.get('pm2_env',{}).get('status'), 'restarts', x.get('pm2_env',{}).get('restart_time'))
except Exception: print('   pm2 list unreadable')" || echo "   pm2 nahi"
echo "DONE (read only, nothing changed)"
