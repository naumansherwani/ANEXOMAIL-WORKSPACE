#!/usr/bin/env bash
# ANEXOMAIL, K11.1 LV-14 V14-18 (his 26 Dec 2026 06:29 word: "MAILBOX BANYE GA USE MAIN JAYE GI security@anexomail.com ... SECUITY VAULT MAIN BANYE GA").
# Makes the mailbox security@anexomail.com receive mail, the way the Hub plan already defines it (AD05: security is a RESTRICTED Hub mailbox, the mail
# is taken by the Hub mail door and encrypted to the founder key; nobody holds a grant). His look of 26 Dec 08:56 proved the cause of the waiting notices:
# "550 5.1.1 <security@anexomail.com>: Recipient address rejected: User unknown in virtual mailbox table" and the address was in no Postfix map.
# Steps (root, safe to run twice; anything failing after step 2 is rolled back):
#   1 preflight (read only): Postfix, the Hub address row security (kind mailbox, visibility restricted)
#   2 the address joins the virtual mailbox table (backup first), so Postfix accepts it
#   3 the Hub mail door installer (admin-desk/scripts/desk-mail-install.sh, idempotent) routes every Hub address, security included, to the Hub (LMTP)
#   4 proof: both maps answer, and the local mail server says 250 to RCPT security@anexomail.com (no message is sent: RSET, QUIT)
# No port, no listener, no Caddy change. The Hub restarts once inside step 3 (its installer does that).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/security-mailbox-on.sh) 2>&1 | tail -20
set -uo pipefail
ADDR=security@anexomail.com; PF=${PF_DIR:-/etc/postfix}; V=$PF/vmailbox; REPO=${REPO:-/opt/anexomail-web}; TS=$(date +%Y%m%d-%H%M%S); BK=$V.bak-security-$TS
ENVF=${SYNC_ENV:-/etc/anexomail/sync.env}; CHANGED=0
say(){ echo "$*"; }
undo(){ [ "$CHANGED" = 1 ] && [ -f "$BK" ] && cp -p "$BK" "$V" && postmap "$V" && postfix reload >/dev/null 2>&1 && say "   ROLLBACK: $V restored from $BK"; exit "${1:-1}"; }

say "== 1/4 preflight (read only)"
[ "$(id -u)" = 0 ] || { say "FAIL: run as root"; exit 2; }
command -v postmap >/dev/null && command -v postconf >/dev/null || { say "FAIL: postfix is not installed here"; exit 2; }
[ -r "$ENVF" ] || { say "FAIL: $ENVF not readable"; exit 2; }
. "$ENVF"
ROW=""; for t in 1 2 3 4; do ROW="$(PGCONNECT_TIMEOUT=10 psql "$WORKING_URL" -X -Atq -c "select kind || ' ' || visibility from desk.fadm_address where local_part = 'security'" 2>/dev/null)" && [ -n "$ROW" ] && break; sleep 3; done
[ "$ROW" = "mailbox restricted" ] || { say "FAIL: the Hub has no restricted mailbox row for security (got '$ROW'); nothing changed"; exit 3; }
say "   the Hub address row: security = $ROW"
case " $(postconf -h virtual_mailbox_maps | tr ',' ' ') " in *"hash:$V"*) ;; *) say "FAIL: $V is not the virtual mailbox table of this Postfix; nothing changed"; exit 3;; esac

say "== 2/4 the address joins the virtual mailbox table"
if postmap -q "$ADDR" "hash:$V" >/dev/null 2>&1; then say "   already there"
else
  cp -p "$V" "$BK" || { say "FAIL: backup"; exit 4; }; CHANGED=1
  printf '%s  anexomail.com/security/\n' "$ADDR" >>"$V" && postmap "$V" && postfix reload >/dev/null 2>&1 || { say "FAIL: postmap or reload"; undo 4; }
  say "   added (backup $BK)"
fi

say "== 3/4 the Hub mail door routes its addresses (security included)"
DS="$(mktemp)"; git -C "$REPO" show origin/main:admin-desk/scripts/desk-mail-install.sh >"$DS" 2>/dev/null
[ -s "$DS" ] || { rm -f "$DS"; say "FAIL: the Hub mail door installer is not in origin/main"; undo 4; }
out="$(bash "$DS" 2>&1 </dev/null)"; rc=$?; rm -f "$DS"
printf '%s\n' "$out" | grep -E "HAND OVER  $ADDR|^OK|^FAIL|ROLLBACK" | cut -c1-200 | sed 's/^/   /'
[ "$rc" -eq 0 ] || { say "FAIL: the Hub mail door installer stopped (rc=$rc); it rolled itself back"; undo 5; }

say "== 4/4 proof (no message is sent)"
postmap -q "$ADDR" "hash:$V" >/dev/null 2>&1 || { say "FAIL: not in $V"; undo 6; }
T="$(postmap -q "$ADDR" "hash:$PF/desk-transport" 2>/dev/null)"; case "$T" in lmtp:*) say "   routed to the Hub: $T";; *) say "FAIL: desk-transport has no route for $ADDR"; undo 6;; esac
R="$(exec 3<>/dev/tcp/127.0.0.1/25 2>/dev/null || exit 1
  rd(){ local l; while IFS= read -r -t 8 l <&3; do l="${l%$'\r'}"; [ "${l:3:1}" = " " ] && { echo "$l"; return; }; done; }
  rd >/dev/null; printf 'EHLO anexomail.com\r\n' >&3; rd >/dev/null; printf 'MAIL FROM:<postmaster@anexomail.com>\r\n' >&3; rd >/dev/null
  printf 'RCPT TO:<%s>\r\n' "security@anexomail.com" >&3; rd; printf 'RSET\r\nQUIT\r\n' >&3)"
case "$R" in 250*) say "   PROOF security mailbox: the mail server accepts $ADDR ($R)";; *) say "FAIL: RCPT $ADDR answered '$R'"; undo 7;; esac
say "OK: the waiting key copy notices go out on the next round of the engine (every 10 minutes)"
