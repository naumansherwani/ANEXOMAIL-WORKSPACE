#!/bin/bash
echo "CLOSED (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS FR-8): this script belongs to the time of two Hub names. The old name is ended for ever (AD66 retired it in the database), so running it again would be a mistake. Nothing was changed."; exit 3   # FR-8 CLOSED
# hub-switch.sh: BL-R3A0-MIGRATE MIG-2 LIVE SWITCH + MIG-22 ROLLBACK, SIDE: ADMIN DESK (RESOLUTION HUB).
# HIS LAW (6 Dec 2026, capitals): the Hub lives only at commandcenteros.anexomail.com; the old name ends for ever.
# This script makes the new name the served name of the Hub. It touches ONLY the Hub's own systemd drop-ins
# (host.conf, h3.conf), the Hub's own certificate copy folder, and then runs the founder bridge address step (MIG-14).
# It opens no port, changes no firewall rule, no Caddy block, no DNS, no quic-steer list (all done before, his pastes).
#   0 facts first: services active, the new certificate is in the TLS edge folder, carries the new name as a DNS-ID
#     (RFC 9525), is valid for more than one day and its key belongs to it; nothing is changed if any of this fails
#   1 backup of the Hub drop-ins (first backup kept for --back)
#   2 the Hub's own copy of the new certificate (root only, reaches the Hub as a systemd credential); h3.conf points to it;
#     host.conf: DESK_HOST = new name, DESK_LEGACY_HOST = old name (the old name answers ONLY a 308, MIG-2)
#   3 restart, proof on the loopback: new name 200, old name 308 to the same path on the new name, QUIC listener up,
#     real QUIC handshake + HTTP/3 with server name = new name (X25519MLKEM768, AES-256-GCM only)
#   4 proof from outside: https new name 200, https old name 308
#   5 MIG-14: the founder bridge address moves to the new name (founder-bridge-newname.sh, both keys Ed25519 AND ML-DSA-65
#     compared first); if it does not finish, EVERYTHING is put back by itself
#   6 summary
# Any failure after the backup restores the backup by itself and proves the old name answers 200 again.
# --back (MIG-22): puts the Hub and the founder bridge address back as they were before the first switch.
# Prints no seed, no key, no address of a visitor, no account id.
set -u
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com; SVC=anexomail-desk; FSVC=anexomail-founder
ETC="${HSW_ETC:-/etc}"; DROP="$ETC/systemd/system/$SVC.service.d"; HOSTC="$DROP/host.conf"; H3C="$DROP/h3.conf"
AWD="$ETC/anexomail/tls/awam"; DD="$ETC/anexomail/tls/desk"; PORT=4400
HUB="${HSW_HUB:-http://127.0.0.1:4400}"; QADDR="${HSW_QADDR:-127.0.0.1:4400}"
DESK_BIN="${HSW_DESK_BIN:-/opt/anexomail-desk/anexomail-desk}"; REPO="${REPO:-/opt/anexomail-web}"
BK="${HSW_BK:-/root/hub-switch-backups}"; STAMP="$(date +%Y%m%d-%H%M%S)"
FBCONF="$ETC/systemd/system/$FSVC.service.d/bridge.conf"
say(){ echo "hub-switch: $*"; }
stop(){ say "STOP: $*; nothing was changed."; exit 1; }
lcode(){ curl -s -o /dev/null -m 8 -w '%{http_code}' -H "Host: $1" "$HUB$2" 2>/dev/null; }
lloc(){ curl -s -o /dev/null -m 8 -w '%{redirect_url}' -H "Host: $1" "$HUB$2" 2>/dev/null; }
pcode(){ curl -s -o /dev/null -m 10 -w '%{http_code}' "https://$1$2" 2>/dev/null; }
wait_l(){ for i in $(seq 1 40); do [ "$(lcode "$1" /desk/v1/health)" = "$2" ] && return 0; sleep 1; done; return 1; }
wait_p(){ for i in $(seq 1 20); do [ "$(pcode "$1" "$2")" = "$3" ] && return 0; sleep 2; done; return 1; }
restart_hub(){ systemctl daemon-reload && systemctl restart "$SVC"; }
fbridge(){ if [ -n "${HSW_FBN:-}" ]; then bash "$HSW_FBN" "$@"; else bash <(git -C "$REPO" show origin/main:docs/cursor-work/server/founder-bridge-newname.sh) "$@"; fi; }
# puts the drop-ins of backup folder $1 back (host.conf is removed when the backup has none) and restarts the Hub
put_back(){
  [ -f "$1/h3.conf" ] && cp -p "$1/h3.conf" "$H3C.tmp.$$" && mv -f "$H3C.tmp.$$" "$H3C"
  if [ -f "$1/host.conf" ]; then cp -p "$1/host.conf" "$HOSTC.tmp.$$" && mv -f "$HOSTC.tmp.$$" "$HOSTC"; else rm -f "$HOSTC"; fi
  restart_hub; wait_l "$OLD" 200
}

if [ "${1:-}" = "--back" ]; then
  [ -f "$BK/first/h3.conf" ] || { say "no first backup at $BK/first; nothing to put back"; exit 1; }
  if put_back "$BK/first"; then say "BACK 1/2: the Hub serves $OLD again (health 200); the new name gets no data (answer $(lcode "$NEW" /desk/v1/health))"
  else say "BACK 1/2: drop-ins restored, but the Hub health on $OLD is not 200; look at: journalctl -u $SVC -n 20"; exit 1; fi
  if grep -q "^Environment=FBRIDGE_HOST=$NEW\$" "$FBCONF" 2>/dev/null; then fbridge --back; else say "BACK 2/2: the founder bridge address was already the old name; not touched"; fi
  say "BACK DONE: everything is as before the switch. Send this output to Claude."
  exit 0
fi

# 0. facts first, nothing changed yet
for u in "$SVC" "$FSVC" caddy; do systemctl is-active --quiet "$u" || stop "service $u is not active"; done
[ -f "$H3C" ] || stop "the Hub HTTP/3 drop-in $H3C is missing"
[ -f "$AWD/$NEW.crt" ] && [ -f "$AWD/$NEW.key" ] || stop "the certificate of $NEW is not in the TLS edge folder"
openssl x509 -in "$AWD/$NEW.crt" -noout -ext subjectAltName 2>/dev/null | tr ',' '\n' | sed 's/^ *//' | grep -qx "DNS:$NEW" || stop "the certificate has no DNS-ID $NEW in subjectAltName (RFC 9525)"
openssl x509 -in "$AWD/$NEW.crt" -noout -checkend 86400 >/dev/null 2>&1 || stop "the certificate of $NEW ends within one day"
[ "$(openssl x509 -in "$AWD/$NEW.crt" -noout -pubkey 2>/dev/null | openssl pkey -pubin -outform DER 2>/dev/null | sha256sum)" = "$(openssl pkey -in "$AWD/$NEW.key" -pubout -outform DER 2>/dev/null | sha256sum)" ] || stop "the key of $NEW does not belong to its certificate"
CURH="$(sed -n 's/^Environment=DESK_HOST=//p' "$HOSTC" 2>/dev/null | tail -1)"
case "$CURH" in ""|"$OLD") WAS=old ;; "$NEW") WAS=new ;; *) stop "host.conf holds a name that is not a Hub name" ;; esac
[ "$WAS" = old ] && { [ "$(lcode "$OLD" /desk/v1/health)" = 200 ] || stop "the Hub does not answer 200 on $OLD now; the switch starts only from a healthy Hub"; }
say "0/6 facts: services active; certificate of $NEW present, DNS-ID right (RFC 9525), valid more than one day, key belongs to it; the Hub serves the $WAS name now"

if [ "$WAS" = old ]; then
  # 1. backup
  mkdir -p "$BK/$STAMP" && chmod 700 "$BK" && cp -p "$H3C" "$BK/$STAMP/h3.conf" || stop "backup failed"
  [ -f "$HOSTC" ] && cp -p "$HOSTC" "$BK/$STAMP/host.conf"
  [ -d "$BK/first" ] || cp -rp "$BK/$STAMP" "$BK/first"
  say "1/6 backup of the Hub drop-ins: $BK/$STAMP"
  fail(){ say "FAIL: $1"; grep -q "^Environment=FBRIDGE_HOST=$NEW\$" "$FBCONF" 2>/dev/null && fbridge --back; if put_back "$BK/$STAMP"; then say "ROLLED BACK by itself: the Hub serves $OLD again (health 200). Send this output to Claude."; else say "ROLLED BACK the files, but the Hub health on $OLD is not 200; run the --back line and send the output to Claude."; fi; exit 1; }

  # 2. the Hub's own copy of the certificate, h3.conf, host.conf
  install -d -m 700 -o root -g root "$DD" 2>/dev/null || install -d -m 700 "$DD" || fail "the Hub certificate folder could not be made"
  for e in crt key; do install -m 600 "$AWD/$NEW.$e" "$DD/$NEW.$e" || fail "the certificate copy failed"; done
  if grep -q "$DD/$OLD\." "$H3C"; then
    sed "s|$DD/$OLD\.|$DD/$NEW.|g" "$H3C" > "$H3C.tmp.$$" && chmod --reference="$H3C" "$H3C.tmp.$$" && mv -f "$H3C.tmp.$$" "$H3C" || fail "h3.conf could not be written"
  fi
  [ "$(grep -c "^LoadCredential=desk\.\(crt\|key\):$DD/$NEW\.\(crt\|key\)\$" "$H3C")" = 2 ] || fail "h3.conf does not point to the certificate of $NEW"
  printf '[Service]\nEnvironment=DESK_HOST=%s\nEnvironment=DESK_LEGACY_HOST=%s\n' "$NEW" "$OLD" > "$HOSTC.tmp.$$" && chmod 644 "$HOSTC.tmp.$$" && mv -f "$HOSTC.tmp.$$" "$HOSTC" || fail "host.conf could not be written"
  say "2/6 Hub settings written: served name $NEW, old name only redirects; HTTP/3 certificate = $NEW"

  # 3. restart + loopback proof
  restart_hub || fail "the Hub did not restart"
  wait_l "$NEW" 200 || fail "the Hub does not answer 200 on $NEW after the restart"
  [ "$(lcode "$OLD" /desk/v1/health)" = 308 ] || fail "the old name does not answer 308"
  [ "$(lloc "$OLD" /dashboard/bridge)" = "https://$NEW/dashboard/bridge" ] || fail "the old name does not redirect to the same path on $NEW"
  ss -ulnp 2>/dev/null | grep -E "[:.]$PORT[[:space:]]" | grep -q "$SVC" || fail "the Hub QUIC listener on udp $PORT is not up"
else
  say "1/6 2/6 already switched: settings not written again"
  fail(){ say "FAIL: $1; the Hub settings were written by an earlier run and are left as they are. Run the --back line if the Hub must go back, and send this output to Claude."; exit 1; }
  wait_l "$NEW" 200 || fail "the Hub does not answer 200 on $NEW"
  [ "$(lcode "$OLD" /desk/v1/health)" = 308 ] || fail "the old name does not answer 308"
fi
H3="$("$DESK_BIN" h3check "$QADDR" "$NEW" "$DD/$NEW.crt" 2>&1)"
printf '%s' "$H3" | grep -q 'H3CHECK OK: HTTP/3 200' || fail "QUIC handshake with server name $NEW failed: $(printf '%s' "$H3" | head -1)"
say "3/6 loopback proof: $NEW answers 200; $OLD answers only 308 to the same path on $NEW; QUIC + HTTP/3 with server name $NEW OK (TLS 1.3, X25519MLKEM768, AES-256-GCM)"

# 4. proof from outside
wait_p "$NEW" /desk/v1/health 200 || fail "from outside https://$NEW does not answer 200 (answer $(pcode "$NEW" /desk/v1/health))"
wait_p "$OLD" /dashboard 308 || fail "from outside https://$OLD does not answer 308 (answer $(pcode "$OLD" /dashboard))"
say "4/6 outside proof: https://$NEW answers 200; https://$OLD answers only 308"

# 5. MIG-14 founder bridge address (its own checks, its own backup; both Hub keys compared first)
fbridge || fail "the founder bridge address step did not finish"
grep -q "^Environment=FBRIDGE_HOST=$NEW\$" "$FBCONF" || fail "the founder bridge address is not $NEW after its step"
say "5/6 founder bridge address = $NEW (MIG-14)"

# 6. summary
for u in "$SVC" "$FSVC" caddy; do systemctl is-active --quiet "$u" || fail "service $u is not active at the end"; done
say "6/6 services active: $SVC, $FSVC, caddy"
say "DONE 6/6: the Hub is served at https://$NEW/dashboard; $OLD only redirects to it. Rollback = the same line with --back. Send this output to Claude."
