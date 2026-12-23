#!/usr/bin/env bash
# ANEXOMAIL AWAM, P10 Business Max compose live test (his 23 Dec 2026 05:27 word: "EK USER KI TARAH TEST KERO ... SAB BUTTUN CHALO").
# READ ONLY. Changes nothing. Why did a mail sent from the Max test account not show in Sent?
# Prints only times, states, error words and counts. Never a key, token, password, body or another customer's address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/mail-send-look.sh) 2>&1 | tail -40
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq -F ' | ' "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-220; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -1 | cut -c1-220; }
TEST="business.max.test@anexomail.com"
UID_="$(P -c "select id from auth.users where lower(email)='$TEST' limit 1")"
[ -z "$UID_" ] && { echo "FAIL: test account nahi mila"; exit 3; }

echo "== 1. held mails of the Max test account, newest 6 (state, error, when)"
P -c "select status, coalesce(left(error,120),'-'), to_char(created_at,'DD Mon HH24:MI'), to_char(release_at,'HH24:MI:SS'), coalesce(to_char(sent_at,'HH24:MI:SS'),'-')
        from public.mail_scheduled where user_id='$UID_' order by created_at desc limit 6"
echo "== 2. held mails by state, last 2 hours (all accounts, counts only)"
P -c "select status, count(*) from public.mail_scheduled where created_at > now()-interval '2 hours' group by 1 order by 1"
echo "== 3. outbox lines of the last 2 hours (ok, error word, count)"
P -c "select state, coalesce(left(error,100),'-'), count(*) from public.mail_outbox where created_at > now()-interval '2 hours' group by 1,2 order by 1" 
echo "== 4. Sent folder rows of the Max test company"
ORG="$(P -c "select org_id from public.mail_scheduled where user_id='$UID_' and org_id is not null order by created_at desc limit 1")"
echo "   company id known: $([ -n "$ORG" ] && echo yes || echo no)"
[ -n "$ORG" ] && P -c "select folder, count(*), coalesce(to_char(max(last_message_at),'DD Mon HH24:MI'),'-') from public.mail_threads where org_id='$ORG' group by 1 order by 1"
[ -n "$ORG" ] && P -c "select 'mail_accounts', count(*) from public.mail_accounts where org_id='$ORG' union all select 'mailboxes', count(*) from public.mailboxes where org_id='$ORG'" 2>/dev/null
echo "== 5. engine log lines of the mail worker (newest 15)"
if command -v pm2 >/dev/null; then
  pm2 logs anexomail-rust --lines 400 --nostream 2>/dev/null | grep -E '\[mail(-worker)?\]' | tail -15 | cut -c1-200
else
  echo "   pm2 nahi"
fi
echo "==> done (read only)"
