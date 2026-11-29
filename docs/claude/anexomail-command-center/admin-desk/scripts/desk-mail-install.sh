#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK B11-M F3 (30 Nov 2026): connect the Desk's inbound mail door (lmtp.rs, F2) to Postfix. ONE command, root, safe to run twice.
# WHAT IT DOES: (1) preflight, nothing changed on failure; (2) backs up main.cf + master.cf; (3) systemd drop-in for anexomail-desk: socket directory /run/anexomail-desk (owner desk, group postfix, 0750),
# DESK_LMTP_SOCK / UID / GID / AUTHSERV; (4) restarts the Desk and waits for the line "LMTP door listening"; (5) a transport map ONLY for the Desk's own addresses (read from the Desk database), NEVER the whole domain,
# per his address plan (MAILBOX-ROLES-PLAN-22NOV.md): the 4 Desk mailboxes (hello, moveyourbusiness, resolved, billing) move to the Desk, each printed with the Postfix map that answered until now; leo@, the founder address and noreply@ are never touched; (6) postfix check + reload; (7) the real proof: a test mail through Postfix shows as a row in
# desk.fadm_inbound_message. ANY failure after step 2 rolls everything back (main.cf restored, drop-in removed, Desk restarted).
# Rule 52: unix socket + SO_PEERCRED (uid of postfix) + signed receipt; the Desk talks to nothing outside this machine. Port red line: this opens NO port at all.
set -uo pipefail
SVC=anexomail-desk; PF=${PF_DIR:-/etc/postfix}; SD=${SD_DIR:-/etc/systemd/system}; SOCK=${SOCK_PATH:-/run/anexomail-desk/lmtp.sock}; TS=$(date +%Y%m%d-%H%M%S); BK=${BK_DIR:-/root/desk-mail-backup-$TS}
DBENV=${DBENV:-/etc/anexomail-desk/db.env}; MAP=$PF/desk-transport; DROP=$SD/$SVC.service.d/lmtp.conf; STATE=none
say() { echo "$*"; }
fail() { say "FAIL: $1"; rollback; exit "${2:-2}"; }
rollback() {
  [ "$STATE" = none ] && { say "   (nothing had been changed)"; return; }
  say "== ROLLBACK"
  [ -f "$BK/main.cf" ] && cp -p "$BK/main.cf" "$PF/main.cf"; [ -f "$BK/master.cf" ] && cp -p "$BK/master.cf" "$PF/master.cf"
  [ -f "$BK/maps.list" ] && while IFS="$(printf '\t')" read -r f c; do [ -n "$f" ] && cp -p "$c" "$f" && postmap "$f"; done <"$BK/maps.list"
  rm -f "$DROP" "$MAP" "$MAP.db"; systemctl daemon-reload; systemctl restart $SVC; postfix reload >/dev/null 2>&1
  say "   main.cf + master.cf restored from $BK, drop-in and map removed, Desk restarted"
}
say "== 1/7 preflight (read only)"
[ "$(id -u)" = 0 ] || fail "run as root" 2
command -v postconf >/dev/null && command -v postmap >/dev/null && command -v postfix >/dev/null || fail "postfix is not installed here" 2
PUID=$(id -u postfix 2>/dev/null) && PGID=$(id -g postfix 2>/dev/null) || fail "user postfix missing" 2
id $SVC >/dev/null 2>&1 || fail "user $SVC missing (run desk-install.sh first)" 2
[ -f "$SD/$SVC.service.d/sign.conf" ] || fail "the Desk signing key drop-in is missing (run desk-install.sh first): receipts need it" 2
CH=$(postconf -M lmtp/unix 2>/dev/null | awk '{print $5}'); [ "$CH" = n ] || fail "the Postfix lmtp service is chrooted or missing (chroot column = '$CH', need n): a unix socket outside the chroot would not be reachable" 2
[ -r "$DBENV" ] || fail "$DBENV not readable (run ad-db-env.sh)" 2
. "$DBENV"; [ -n "${DESK_DB_URL:-}" ] || fail "no DESK_DB_URL" 2
ADDRS=$(psql "$DESK_DB_URL" -Atc "select local_part || '@' || domain || ':' || kind from desk.fadm_address a where a.kind in ('mailbox', 'forward') and a.visibility <> 'private' order by 1" 2>/dev/null) || fail "cannot read desk.fadm_address (is AD05 installed?)" 2
[ -n "$ADDRS" ] || fail "the Desk has no inbound address" 2
psql "$DESK_DB_URL" -Atc "select to_regprocedure('desk.mail_ingest(text,text,text,text,integer,text,jsonb)') is not null" 2>/dev/null | grep -q '^t$' || fail "AD43 is not installed yet: run the Desk SQL line first" 2
psql "$DESK_DB_URL" -Atc "select pg_get_functiondef('desk.mail_ingest(text,text,text,text,integer,text,jsonb)'::regprocedure) like '%kind = ''system''%'" 2>/dev/null | grep -q '^t$' || fail "AD44 is not installed yet (system addresses must be refused inside the database): run the Desk SQL line first" 2
VAM="$(postconf -h virtual_alias_maps 2>/dev/null | tr ',' ' ' | tr -s ' ')"
LOOK="$(postconf -h virtual_alias_maps virtual_mailbox_maps alias_maps local_recipient_maps 2>/dev/null | tr ',' ' ' | tr -s ' ')"
# HIS PLAN (MAILBOX-ROLES-PLAN-22NOV.md, AD05): hello@ moveyourbusiness@ resolved@ billing@ ARE the Desk's mailboxes; postmaster@ abuse@ dmarc@ are FORWARDS to resolved@ (Postfix expands an alias before delivery, so the Desk sees the final address resolved@ and cannot tell which alias was used: honest limit, the label comes later); leo@ (system), the founder address (private) and noreply@ (send-only) are never touched.
# Each address is printed with the Postfix map that answers for it today. Postfix expands virtual aliases FIRST and routes each final address after that, so an existing alias line like hello@ -> hello@, founder copy keeps sending the founder copy; only the final recipient hello@ itself goes to the Desk (the old mailbox keeps what it already holds; the backup has main.cf).
TAKE=""; FWD=""
# HIS ORDER 30 Nov 02:35 ("sab ke sab Desk mein jaye"): the three FORWARD addresses (postmaster, abuse, dmarc) also go to the Desk AS THEMSELVES, so the Desk sees which one was used and applies its label (technical, security, dmarc-filter; AD05). Their old alias line (-> resolved@) is rewritten to point at itself; the backup keeps the old file and the rollback puts it back.
for ak in $ADDRS; do
  a=${ak%:*}; k=${ak##*:}
  why="no Postfix map answered (it was undeliverable or caught by a domain-wide rule)"; mf=""
  for m in $LOOK; do case "$m" in *:*) r=$(postmap -q "$a" "$m" 2>/dev/null) && [ -n "$r" ] && { why="$m -> $(echo "$r" | head -c 60)"; case " $VAM " in *" $m "*) mf="${m#*:}";; esac; break; } ;; esac; done
  if [ "$k" = forward ]; then
    say "   HAND OVER  $a   (FORWARD kept as itself so the Desk can label it; until now: $why)"
    [ -n "$mf" ] && FWD="$FWD $a=$mf"
  else say "   HAND OVER  $a   (until now: $why)"; fi
  TAKE="$TAKE $a"
done
say "   Desk addresses to hand to the Desk:$TAKE"
[ -n "$TAKE" ] || fail "the Desk has no addressable mailbox" 3
AUTH=$(grep -hiE '^[[:space:]]*AuthservID' /etc/opendmarc.conf /etc/opendkim.conf 2>/dev/null | awk '{print $2}' | head -1); AUTH=${AUTH:-$(postconf -h myhostname)}
case "$AUTH" in HOSTNAME|hostname) AUTH=$(postconf -h myhostname);; esac
say "   postfix uid $PUID gid $PGID, border authserv-id: $AUTH"
say "== 2/7 backup -> $BK"
mkdir -p "$BK" && cp -p "$PF/main.cf" "$PF/master.cf" "$BK/" || fail "backup failed" 2
STATE=changed
: >"$BK/maps.list"; n=0
for pair in $FWD; do
  a=${pair%%=*}; mf=${pair#*=}; n=$((n+1))
  [ -f "$mf" ] && [ -w "$mf" ] || fail "the alias file $mf for $a is not a writable file" 5
  grep -q "^$mf	" "$BK/maps.list" || { cp -p "$mf" "$BK/map-$n" && printf '%s\t%s\n' "$mf" "$BK/map-$n" >>"$BK/maps.list" || fail "backup of $mf" 5; }   # one backup per file, taken BEFORE its first rewrite
  sed -i "\#^$a[[:space:]]#d" "$mf" && printf '%s\t%s\n' "$a" "$a" >>"$mf" && postmap "$mf" || fail "rewrite of $a in $mf" 5
done
say "== 3/7 systemd drop-in for $SVC"
mkdir -p "$SD/$SVC.service.d"
printf '[Service]\nRuntimeDirectory=anexomail-desk\nRuntimeDirectoryMode=0750\nRuntimeDirectoryPreserve=no\nSupplementaryGroups=postfix\nExecStartPre=+/bin/chgrp postfix /run/anexomail-desk\nEnvironment=DESK_LMTP_SOCK=%s\nEnvironment=DESK_LMTP_UID=%s\nEnvironment=DESK_LMTP_GID=%s\nEnvironment=DESK_AUTHSERV=%s\n' "$SOCK" "$PUID" "$PGID" "$AUTH" >"$DROP" || fail "drop-in" 2
say "== 4/7 restart the Desk, wait for the LMTP door"
systemctl daemon-reload; systemctl restart $SVC
up=0; for i in 1 2 3 4 5 6 7 8 9 10; do sleep 1; journalctl -u $SVC -n 40 --no-pager 2>/dev/null | grep -q "LMTP door listening" && { up=1; break; }; done
[ $up = 1 ] || { journalctl -u $SVC -n 8 --no-pager 2>/dev/null | grep -i lmtp | sed 's/^/   /'; fail "the Desk did not start its LMTP door" 4; }
[ -S "$SOCK" ] || fail "socket $SOCK missing" 4
say "   $(stat -c '%U:%G %a' "$SOCK") $SOCK"
[ "$(stat -c %g "$(dirname "$SOCK")")" = "$PGID" ] || chgrp "$PGID" "$(dirname "$SOCK")"
runuser -u postfix -- test -w "$SOCK" 2>/dev/null || fail "the postfix user cannot write the LMTP socket $SOCK (directory or socket rights): $(ls -ldn "$(dirname "$SOCK")" "$SOCK" | tr '\n' ' ')" 7
say "== 5/7 transport map for the Desk addresses only"
: >"$MAP"; for a in $TAKE; do printf '%s\tlmtp:unix:%s\n' "$a" "$SOCK" >>"$MAP"; done
postmap "$MAP" || fail "postmap" 5; chmod 644 "$MAP" "$MAP.db"
CUR=$(postconf -h transport_maps); case "$CUR" in *desk-transport*) ;; *) postconf -e "transport_maps = hash:$MAP${CUR:+, $CUR}" || fail "postconf" 5;; esac
postconf -e "lmtp_destination_recipient_limit = 1" >/dev/null   # one recipient per LMTP transaction keeps the per-recipient answer simple
say "== 6/7 postfix check + reload"
postfix check 2>&1 | sed 's/^/   /'; [ "${PIPESTATUS[0]}" = 0 ] || fail "postfix check refused the configuration" 6
postfix reload >/dev/null 2>&1 || fail "postfix reload" 6
for a in $TAKE; do postmap -q "$a" "hash:$MAP" | grep -q lmtp || fail "map lookup for $a" 6; done
say "== 7/7 proof: a test mail through Postfix must become a row in the Desk database"
A1=$(echo $TAKE | awk '{print $1}'); MID="desk-lmtp-selftest-$TS-$$"
printf 'From: Desk self test <desk-selftest@%s>\nTo: %s\nSubject: Desk LMTP self test %s\nMessage-ID: <%s@%s>\nContent-Type: text/plain\n\nThis is the automatic proof of the Desk inbound mail door. Delete this case.\n' "${A1#*@}" "$A1" "$TS" "$MID" "${A1#*@}" | sendmail -f "desk-selftest@${A1#*@}" -- "$A1" || fail "sendmail" 7
got=0; for i in $(seq 1 20); do sleep 1; n=$(psql "$DESK_DB_URL" -Atc "select count(*) from desk.fadm_inbound_message m where m.received_at > now() - interval '2 minutes' and m.outcome = 'ingested' and m.local_part = '${A1%@*}'" 2>/dev/null); [ "${n:-0}" -ge 1 ] && { got=1; break; }; done
[ $got = 1 ] || { say "   -- WHY (read only): queue reason, socket rights, last Postfix and Desk log lines"; postqueue -p 2>/dev/null | head -12 | sed 's/^/   /'; ls -ldn /run/anexomail-desk /run/anexomail-desk/lmtp.sock 2>&1 | sed 's/^/   /'; postconf -h transport_maps virtual_transport 2>&1 | sed 's/^/   /'; { grep -hE 'postfix/(lmtp|qmgr|trivial-rewrite)' /var/log/mail.log 2>/dev/null || journalctl -q -t postfix/lmtp -t postfix/qmgr -n 40 --no-pager 2>/dev/null; } | tail -8 | cut -c1-220 | sed 's/^/   /'; journalctl -q -u anexomail-desk -n 6 --no-pager 2>/dev/null | cut -c1-200 | sed 's/^/   /'; fail "no row arrived in desk.fadm_inbound_message within 20 s" 7; }
psql "$DESK_DB_URL" -Atc "select 'PROOF desk mail door: ingested ' || count(*) || ', receipts ' || (select count(*) from desk.fadm_inbound_receipt), 'audit ' || desk.mail_inbound_audit()::text from desk.fadm_inbound_message where received_at > now() - interval '2 minutes' and outcome = 'ingested'" 2>/dev/null | head -2
say "OK: the Desk inbound mail door is live for:$TAKE (backup in $BK; rollback = restore main.cf and master.cf from there, remove $DROP and $MAP)"
