#!/usr/bin/env bash
# ANEXOMAIL awam: the email attachment of his package table really goes out (his 13 Dec 2026 23:16 word: only his note counts).
# His table: Basic 25 MB, Pro 35 MB, Business 45 MB, Business Pro 60 MB, Business Premium 100 MB, Business Max 250 MB per file.
# Today the mail server carries 35 MB (E93), so 45 to 250 MB would bounce. This script, run by the ONE WEB line (pull.sh), idempotent:
#   1. reads the largest attachment of his table from the database (package_fact), default 250 MiB
#   2. Postfix: message_size_limit >= raw x 4/3 + 200 000 (base64 + headers); mailbox_size_limit and virtual_mailbox_limit never below it (Postfix refuses otherwise)
#   3. ClamAV: StreamMaxLength, MaxFileSize >= raw, MaxScanSize >= raw (the whole file is scanned, never skipped)
#   4. backups first (/root/i9/mail-size-<time>), postfix check, reload; any failure puts the backups back and stops
#   5. only after 2 and 3 are proven: the database door package_mail_ceiling_raise237 (E237) raises the ceiling and writes the promises as kept
# Prints no secret. Changes nothing when everything already carries the size. SKIP_MAIL_SIZE=1 in pull.sh skips it.
set -uo pipefail
say() { echo "   mail-size: $*"; }
command -v postconf >/dev/null 2>&1 || { say "no Postfix on this server, nothing to do"; exit 0; }

DBURL=""
if [ -r /etc/anexomail/sync.env ]; then DBURL="$(grep -E '^(export +)?WORKING_URL=' /etc/anexomail/sync.env | tail -1 | sed -E 's/^(export +)?WORKING_URL=//; s/^"//; s/"$//; s/^'"'"'//; s/'"'"'$//')"; fi
q() { [ -n "$DBURL" ] && command -v psql >/dev/null 2>&1 && psql "$DBURL" -X -At -v ON_ERROR_STOP=1 -c "$1" 2>/dev/null | head -1; }

RAW="$(q "select max(round(attach_mb * 1048576))::bigint from public.package_fact" || true)"
[[ "$RAW" =~ ^[0-9]+$ ]] || RAW=262144000
NEED_PF=$(( RAW * 4 / 3 + 200000 ))
SET_PF=$(( (NEED_PF / 10000000 + 1) * 10000000 ))   # rounded up to a clean number
say "largest attachment of his table: $RAW bytes; the mail server must carry $NEED_PF bytes"

TS="$(date +%Y%m%d-%H%M%S)"; BK="/root/i9/mail-size-$TS"; changed=0
PF="$(postconf -h message_size_limit 2>/dev/null | head -1)"
MB="$(postconf -h mailbox_size_limit 2>/dev/null | head -1)"
VM="$(postconf -h virtual_mailbox_limit 2>/dev/null | head -1)"
CF=""; for f in /etc/clamav/clamd.conf /etc/clamd.d/scan.conf /etc/clamd.conf; do [ -w "$f" ] && CF="$f" && break; done
to_b() { case "$1" in *[Mm]) echo $(( ${1%[Mm]} * 1048576 ));; *[Kk]) echo $(( ${1%[Kk]} * 1024 ));; *[Gg]) echo $(( ${1%[Gg]} * 1073741824 ));; ''|*[!0-9]*) echo 26214400;; *) echo "$1";; esac; }
cval() { [ -n "$CF" ] && awk -v k="$1" '$1==k{print $2}' "$CF" | tail -1; }
SM_B="$(to_b "$(cval StreamMaxLength)")"; MF_B="$(to_b "$(cval MaxFileSize)")"; MS_RAW="$(cval MaxScanSize)"; MS_B="$(to_b "${MS_RAW:-100M}")"

restore() {
  say "!! $1: putting the backups back"
  [ -f "$BK/main.cf" ] && cp -p "$BK/main.cf" /etc/postfix/main.cf && postfix reload >/dev/null 2>&1
  [ -n "$CF" ] && [ -f "$BK/clamd.conf" ] && cp -p "$BK/clamd.conf" "$CF" && systemctl restart clamav-daemon >/dev/null 2>&1
  say "NOT DONE: the ceiling in the database stays where it was, the big attachments stay 'todo' (nothing is promised that the server would bounce)"
  exit 1
}

# 2. Postfix
pf_need=0
[[ "$PF" =~ ^[0-9]+$ ]] && [ "$PF" -ge "$NEED_PF" ] || pf_need=1
if [ "$pf_need" = 1 ]; then
  mkdir -p "$BK" && cp -p /etc/postfix/main.cf "$BK/main.cf" || { say "!! cannot back up main.cf, nothing changed"; exit 1; }
  postconf -e "message_size_limit = $SET_PF"
  [[ "$MB" =~ ^[0-9]+$ ]] && [ "$MB" -ne 0 ] && [ "$MB" -lt "$SET_PF" ] && postconf -e "mailbox_size_limit = $SET_PF"
  [[ "$VM" =~ ^[0-9]+$ ]] && [ "$VM" -ne 0 ] && [ "$VM" -lt "$SET_PF" ] && postconf -e "virtual_mailbox_limit = $SET_PF"
  postfix check >/dev/null 2>&1 || restore "postfix check failed"
  postfix reload >/dev/null 2>&1 || restore "postfix reload failed"
  PF="$(postconf -h message_size_limit | head -1)"; changed=1
  say "Postfix message_size_limit raised to $PF (backup $BK)"
else
  say "Postfix already carries it (message_size_limit $PF)"
fi

# 3. ClamAV
if [ -n "$CF" ]; then
  want_scan=$(( RAW + 10485760 ))
  if [ "$SM_B" -lt "$RAW" ] || [ "$MF_B" -lt "$RAW" ] || [ "$MS_B" -lt "$want_scan" ]; then
    mkdir -p "$BK" && cp -p "$CF" "$BK/clamd.conf" || restore "cannot back up clamd.conf"
    M=$(( want_scan / 1048576 + 1 ))
    for k in StreamMaxLength MaxFileSize MaxScanSize; do
      if grep -qE "^$k[[:space:]]" "$CF"; then sed -i -E "s/^$k[[:space:]].*/$k ${M}M/" "$CF"; else echo "$k ${M}M" >>"$CF"; fi
    done
    systemctl restart clamav-daemon >/dev/null 2>&1 || restore "the virus scanner did not restart"
    for _ in $(seq 1 30); do systemctl is-active --quiet clamav-daemon && break; sleep 2; done
    systemctl is-active --quiet clamav-daemon || restore "the virus scanner is not active after the change"
    SM_B="$(to_b "$(cval StreamMaxLength)")"; changed=1
    say "ClamAV StreamMaxLength, MaxFileSize, MaxScanSize set to ${M}M (backup $BK)"
  else
    say "ClamAV already scans it (StreamMaxLength $SM_B bytes)"
  fi
else
  say "no ClamAV config found; the database door needs the scanner size, so the ceiling stays (todo)"
  exit 0
fi

# 5. the database: only now, with the proven numbers
if [ -z "$(q "select to_regprocedure('public.package_mail_ceiling_raise237(bigint,bigint,bigint,text)')::text")" ]; then
  say "E237 not installed yet (run the SQL line first); the server side is ready, the ceiling follows on the next WEB line"
  exit 0
fi
CUR="$(q "select value from public.mail_attach_limits where key = 'server_ceiling_bytes'")"
if [[ "$CUR" =~ ^[0-9]+$ ]] && [ "$CUR" -ge "$RAW" ]; then
  say "database ceiling already $CUR bytes; every attachment promise of his table is kept"
else
  R="$(q "select (public.package_mail_ceiling_raise237($RAW, $PF, $SM_B, 'E237 mail-size-raise.sh: Postfix and ClamAV proven to carry the largest attachment of his table'))::text" || true)"
  if [ -n "$R" ]; then say "database ceiling raised from ${CUR:-?} to $RAW bytes; the attachment promises are now kept"; else say "!! the database door refused (see CHECK_E237); the server change stays, the promises stay todo"; fi
fi
say "PROOF: Postfix $(postconf -h message_size_limit | head -1) bytes, ClamAV stream $SM_B bytes, database ceiling $(q "select value from public.mail_attach_limits where key = 'server_ceiling_bytes'") bytes"
say "note: a receiving server outside Anexomail may still refuse a large mail (Gmail takes about 25 MB); between Anexomail mailboxes the full size goes through"
exit 0
