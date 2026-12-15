#!/usr/bin/env bash
# ANEXOMAIL AWAM, P7-AUTH AW-SIGNIN S5 TWO-ID live try (16 Dec 2026, his 01:11 word: "TUM FAISLA KERO 1 YA 2 ...
# JO BHI BANAO TEMPORARY HOGA LEKIN YEH s5try@axonetis.com YEHI RAKHO, BUSINESS KE SARAY PACKAGES MAIN DEKHNA HAIN").
# Decision 1: the TEMPORARY test address s5try@axonetis.com is put in the E76 test registry, so the test account
# business.test may take it as its second sign-in name (E242 check class_mismatch -> ok). Nothing else is changed:
# no account is made, no password is set or printed, no mailbox, domain or DNS row is touched.
# Idempotent. Writes exactly one row in public.test_accounts (E240 writes one class.change ledger line, address only as SHA-256).
# Way back (at the end of the try, together with his delete order): UNDO=1 removes the row again (only while the address
# is not an active sign-in name, so nothing is left half joined).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/s5try-test-name.sh) 2>&1 | tail -20
set -uo pipefail
A="s5try@axonetis.com"; U="${USERMAIL:-business.test@anexomail.com}"
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
P(){ psql "$WORKING_URL" -X -Atq -v ON_ERROR_STOP=1 "$@" 2>&1 | cut -c1-200; }
echo "== before"
P -c "select 'class of $A: '||public.account_class('$A')" | sed 's/^/   /'
P -c "select 'check reason for $U: '||public.sign_in_name_check242(u.id,'$A') from auth.users u where lower(u.email)='$U'" | sed 's/^/   /'
if [ "${UNDO:-0}" = "1" ]; then
  n="$(P -c "select count(*) from public.sign_in_names242 where lower(address)='$A' and state='active'")"
  if [ "$n" != "0" ]; then echo "STOP: $A is still an active sign-in name ($n). Remove it on the Account page first."; exit 3; fi
  out="$(P -c "delete from public.test_accounts where email='$A' returning 'removed'")"
  echo "== undo: ${out:-already not in the registry}"
else
  out="$(P -c "select public.register_test_account('$A','S5 TWO-ID live try, temporary (his 16 Dec 01:11 word)')")"
  echo "== register: $out"
  case "$out" in *'"ok": true'*|*'"ok":true'*) ;; *) echo "FAIL: registry refused (upar dekho), nothing changed"; exit 4;; esac
fi
echo "== after"
P -c "select 'class of $A: '||public.account_class('$A')" | sed 's/^/   /'
P -c "select 'check reason for $U: '||public.sign_in_name_check242(u.id,'$A') from auth.users u where lower(u.email)='$U'" | sed 's/^/   /'
echo "DONE: only the E76 test registry row of $A changed (no account, password, mailbox, domain or DNS touched)"
