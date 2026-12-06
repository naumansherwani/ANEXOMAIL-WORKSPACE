#!/bin/bash
case " $* " in *" --back "*) echo "CLOSED (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS FR-8): this script belongs to the time of two Hub names. The old name is ended for ever (AD66 retired it in the database), so running it again would be a mistake. Nothing was changed. (--back would bring the old name back)"; exit 3;; esac   # FR-8 CLOSED
# BL-R3A0-MIGRATE DOMAIN, FINAL REMOVAL OF THE OLD NAME, FR-2 + FR-3 + FR-4 TOGETHER (his 6 Dec word: the first three go together).
# FR-2 the Hub setting DESK_LEGACY_HOST is taken away (no 308 any more), FR-3 the Caddy block of the old name is removed,
# FR-4 the old certificate leaves the TLS edge folder AND the web server certificate store, so the certificate sync can never copy it back.
# EXISTING CODE NO TOUCH: only the old name is retired; the new name, founder, awam, the other names and every other file stay as they are.
# Backup of every file first (/root/oldname-removal-backups/<stamp>). Any failure after the backup puts everything back by itself.
# --back = the same line with --back: puts the newest backup back. Prints no secret, no visitor address, no account id.
set -u
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com; SVC=anexomail-desk; FSVC=anexomail-founder
ETC="${HOR_ETC:-/etc}"; DROP="$ETC/systemd/system/$SVC.service.d"; HOSTC="$DROP/host.conf"
CF="${CF:-$ETC/caddy/Caddyfile}"; AWD="${HOR_AWD:-$ETC/anexomail/tls/awam}"
CC="${HOR_CADDY_CERTS:-/var/lib/caddy/.local/share/caddy/certificates}"
BK="${HOR_BK:-/root/oldname-removal-backups}"; STAMP="$(date +%Y%m%d-%H%M%S)"
HUB="${HOR_HUB:-http://127.0.0.1:4400}"
say(){ echo "hub-oldname-remove-1: $*"; }
stop(){ say "STOP: $*; nothing was changed."; exit 1; }
lcode(){ curl -s -o /dev/null -m 8 -w '%{http_code}' -H "Host: $1" "$HUB$2" 2>/dev/null; }
pcode(){ curl -s -o /dev/null -m 10 -w '%{http_code}' "https://$1$2" 2>/dev/null; }
wait_l(){ for i in $(seq 1 40); do [ "$(lcode "$1" /desk/v1/health)" = "$2" ] && return 0; sleep 1; done; return 1; }
restart_hub(){ systemctl daemon-reload && systemctl restart "$SVC"; }
has_block(){ awk -v h="$1" 'BEGIN{gsub(/\./,"\\.",h)} $0 ~ "^"h"[[:space:]]*\\{"{f=1} END{exit !f}' "$CF"; }
# puts backup folder $1 back
put_back(){
  local B="$1"
  [ -f "$B/host.conf" ] && cp -p "$B/host.conf" "$HOSTC.tmp.$$" && mv -f "$HOSTC.tmp.$$" "$HOSTC"
  [ -f "$B/Caddyfile" ] && cp -p "$B/Caddyfile" "$CF"
  [ -f "$B/edge/$OLD.crt" ] && cp -p "$B/edge/$OLD.crt" "$AWD/$OLD.crt"
  [ -f "$B/edge/$OLD.key" ] && cp -p "$B/edge/$OLD.key" "$AWD/$OLD.key"
  if [ -d "$B/caddy-certs" ]; then (cd "$B/caddy-certs" && find . -type d -name "$OLD" 2>/dev/null | while read -r d; do mkdir -p "$CC/$(dirname "$d")" && rm -rf "$CC/$d" && cp -a "$d" "$CC/$d"; done); fi
  systemctl reload caddy 2>/dev/null; restart_hub
}
fail(){ say "FAIL: $*"; say "putting everything back from $BKD"; put_back "$BKD"; wait_l "$NEW" 200 && say "ROLLED BACK: the Hub answers $NEW again and the old name is as it was." || say "ROLLED BACK but the Hub health is not 200: journalctl -u $SVC -n 20"; exit 1; }

if [ "${1:-}" = "--back" ]; then
  L=""; for d in $(ls -1dt "$BK"/removal-* 2>/dev/null); do grep -q "^Environment=DESK_LEGACY_HOST=$OLD\$" "$d/host.conf" 2>/dev/null && { L="$d"; break; }; done; [ -n "$L" ] || { say "no backup at $BK; nothing to put back"; exit 1; }
  put_back "$L"; wait_l "$NEW" 200 && say "BACK DONE from $L: the old name is served by the Hub again (308) as before the removal." && exit 0
  say "BACK: files restored but the Hub health is not 200: journalctl -u $SVC -n 20"; exit 1
fi

# 0. facts first, nothing changed yet
for u in "$SVC" "$FSVC" caddy; do systemctl is-active --quiet "$u" || stop "service $u is not active"; done
[ -f "$HOSTC" ] || stop "the Hub host drop-in $HOSTC is missing"
grep -q "^Environment=DESK_HOST=$NEW\$" "$HOSTC" || stop "the Hub does not serve $NEW (DESK_HOST) so the old name must not be retired"
[ "$(lcode "$NEW" /desk/v1/health)" = "200" ] || stop "the Hub does not answer 200 on $NEW"
[ -f "$CF" ] || stop "no Caddyfile at $CF"
N_ALL="$(ls "$AWD" 2>/dev/null | grep -c '\.crt$')"
say "0/6 facts right: Hub serves $NEW (200), old name block in Caddyfile: $(has_block "$OLD" && echo yes || echo no), certificates in the TLS edge folder: $N_ALL"

# already removed? (no legacy setting, no block, no certificate anywhere): nothing to do, no new backup
if ! grep -q "^Environment=DESK_LEGACY_HOST=" "$HOSTC" && ! has_block "$OLD" && [ ! -e "$AWD/$OLD.crt" ] && [ -z "$(find "$CC" -type d -name "$OLD" 2>/dev/null)" ]; then
  say "ALREADY DONE: the old name is retired (no legacy setting, no Caddy block, no certificate); nothing to change. Send this output to Claude."; exit 0
fi
# 1. backup
BKD="$BK/removal-$STAMP"; mkdir -p "$BKD/edge" "$BKD/caddy-certs" || stop "cannot make the backup folder"
cp -p "$HOSTC" "$BKD/host.conf"; cp -p "$CF" "$BKD/Caddyfile"
[ -f "$AWD/$OLD.crt" ] && cp -p "$AWD/$OLD.crt" "$BKD/edge/"; [ -f "$AWD/$OLD.key" ] && cp -p "$AWD/$OLD.key" "$BKD/edge/"
find "$CC" -type d -name "$OLD" 2>/dev/null | while read -r d; do rel="${d#$CC/}"; mkdir -p "$BKD/caddy-certs/$(dirname "$rel")" && cp -a "$d" "$BKD/caddy-certs/$rel"; done
say "1/6 backup: $BKD"

# 2. FR-2: the Hub forgets the old name (DESK_LEGACY_HOST gone)
printf '[Service]\nEnvironment=DESK_HOST=%s\n' "$NEW" > "$HOSTC.tmp.$$" && chmod 644 "$HOSTC.tmp.$$" && mv -f "$HOSTC.tmp.$$" "$HOSTC" || fail "host.conf could not be written"
restart_hub || fail "the Hub did not restart"
wait_l "$NEW" 200 || fail "the Hub does not answer 200 on $NEW after the restart"
LC="$(lcode "$OLD" /dashboard)"; [ "$LC" != "308" ] && [ "$LC" != "200" ] || fail "the old name still gets $LC from the Hub"
say "2/6 FR-2 done: the Hub answers $NEW 200; the old name now gets $LC (no 308, no page)"

# 3. FR-3: the Caddy block of the old name
if has_block "$OLD"; then
  awk -v o="$OLD" 'BEGIN{p=o; gsub(/\./,"\\.",p)} $0 ~ "^"p"[[:space:]]*\\{"{skip=1} !skip{print} skip&&/^\}/{skip=0}' "$BKD/Caddyfile" > "$CF.new" && cp "$CF.new" "$CF" && rm -f "$CF.new" || fail "the Caddyfile could not be written"
  has_block "$OLD" && fail "the old block is still in the Caddyfile"
  has_block "$NEW" || fail "the new block vanished from the Caddyfile"
  caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 || fail "caddy validate"
  systemctl reload caddy || fail "caddy reload"
  say "3/6 FR-3 done: the Caddy block of $OLD is removed, validate OK, reloaded, the $NEW block is intact"
else say "3/6 FR-3 already done: no $OLD block in the Caddyfile"; fi

# 4. FR-4: old certificate out of the web server store and out of the TLS edge folder (the sync copies from the store, so both)
find "$CC" -type d -name "$OLD" 2>/dev/null | while read -r d; do rm -rf "$d"; done
rm -f "$AWD/$OLD.crt" "$AWD/$OLD.key"
[ -z "$(find "$CC" -type d -name "$OLD" 2>/dev/null)" ] && [ ! -e "$AWD/$OLD.crt" ] || fail "the old certificate is still there"
N_NOW="$(ls "$AWD" 2>/dev/null | grep -c '\.crt$')"
[ -f "$AWD/$NEW.crt" ] || fail "the certificate of $NEW vanished from the TLS edge folder"
say "4/6 FR-4 done: old certificate gone from the store and the TLS edge folder; certificates left in the edge folder: $N_NOW (was $N_ALL); $NEW certificate present"

# 5. proof
for u in "$SVC" "$FSVC" caddy; do systemctl is-active --quiet "$u" || fail "service $u is not active"; done
PN="$(pcode "$NEW" /desk/v1/health)"; [ "$PN" = "200" ] || fail "from outside $NEW answers $PN, not 200"
PO="$(pcode "$OLD" /dashboard)"; [ "$PO" != "200" ] && [ "$PO" != "308" ] || fail "from outside the old name still answers $PO"
say "5/6 proof: from outside $NEW answers 200; the old name answers $PO (no page, no redirect); Hub, founder and caddy active"
say "6/6 DONE. Rollback line: the same line with --back. Send this output to Claude."
