#!/bin/bash
case " $* " in *" --back "*) echo "CLOSED (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS FR-8): this script belongs to the time of two Hub names. The old name is ended for ever (AD66 retired it in the database), so running it again would be a mistake. Nothing was changed. (--back would bring the old name back)"; exit 3;; esac   # FR-8 CLOSED
# founder-bridge-newname.sh: BL-R3A0-MIGRATE step 4 (MIG-14), SIDE: ADMIN DESK (RESOLUTION HUB), founder config only.
# HIS LAW (6 Dec 2026, capitals): admindesk.anexomail.com is removed from the root for ever; the Hub lives only at
# commandcenteros.anexomail.com. The founder code names no Hub host: the founder reaches the Hub only through its own
# config line FBRIDGE_HOST in the founder drop-in bridge.conf (written by livewire-1-prepare.sh). This script moves that
# ONE line from the old name to the new name. Nothing else in the founder, the Hub or awam is touched.
# It REFUSES to change anything until the Hub really serves the new name (the switch, step 7): before that the new name
# in the founder config would break the founder-Hub link.
#   0 founder config present
#   1 the Hub serves the new name (health 200) and no longer serves the old name with data
#   2 RFC 9525: the certificate of the Hub QUIC listener carries the new name as a DNS-ID (subjectAltName dNSName, never
#     the Common Name), valid for at least one more day
#   3 real QUIC handshake + HTTP/3 health with server name = new name (anexomail-desk h3check: X25519MLKEM768 + AES-256-GCM
#     only; rustls compares the name it intended to reach with the certificate)
#   4 the Hub key door on the new name gives the SAME Ed25519 and ML-DSA-65 keys the founder pins (FBRIDGE_PEER_ED/PQ)
#   5 backup, the one line replaced atomically, daemon-reload, founder restart, health 200, bridge reader started
#   6 proof: the old name is gone from the founder config; any failure after the backup restores it by itself
# --back: puts back the founder config as it was before the first change (only together with the Hub rollback, step 5).
# Prints no seed, no key, no address of a visitor.
set -u
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com; FSVC=anexomail-founder
ETC="${FBN_ETC:-/etc}"; FU="$ETC/systemd/system/$FSVC.service.d"; CONF="$FU/bridge.conf"
HUB="${FBN_HUB:-http://127.0.0.1:4400}"; QADDR="${FBN_QADDR:-127.0.0.1:4400}"; FH="${FBN_FH:-http://127.0.0.1:3210/healthz}"
DESK_BIN="${FBN_DESK_BIN:-/opt/anexomail-desk/anexomail-desk}"; CRT="${FBN_CRT:-$ETC/anexomail/tls/desk/$NEW.crt}"
BK="${FBN_BK:-/root/founder-bridge-backups}"; STAMP="$(date +%Y%m%d-%H%M%S)"
say(){ echo "founder-bridge newname: $*"; }
stop(){ say "STOP: $*; nothing was changed."; exit 1; }
code(){ curl -s -o /dev/null -m 8 -w '%{http_code}' -H "Host: $1" "$HUB$2" 2>/dev/null; }
reader_ok(){ ! journalctl -u "$FSVC" --since "@$1" --no-pager -o cat 2>/dev/null | grep -qE 'bridge reader (NOT started|OFF)'; }
wait_health(){ for i in $(seq 1 40); do [ "$(curl -s -o /dev/null -m 3 -w '%{http_code}' "$FH" 2>/dev/null)" = 200 ] && return 0; sleep 1; done; return 1; }
restart_founder(){ systemctl daemon-reload && systemctl restart "$FSVC"; }

if [ "${1:-}" = "--back" ]; then
  [ -f "$BK/bridge.conf.first" ] || { say "no backup at $BK/bridge.conf.first"; exit 1; }
  cp -p "$BK/bridge.conf.first" "$CONF.tmp.$$" && mv -f "$CONF.tmp.$$" "$CONF" && restart_founder
  wait_health && say "BACK: founder config restored from $BK/bridge.conf.first, founder health 200" || say "BACK: config restored, but founder health is not 200"
  exit 0
fi

# 0. config present, exactly one FBRIDGE_HOST line, on the old or the new name
[ -f "$CONF" ] || stop "founder bridge config $CONF not found"
nh="$(grep -c '^Environment=FBRIDGE_HOST=' "$CONF")"; [ "$nh" = 1 ] || stop "the founder config must hold exactly one FBRIDGE_HOST line (found $nh)"
CUR="$(sed -n 's/^Environment=FBRIDGE_HOST=//p' "$CONF")"
[ "$CUR" = "$OLD" ] || [ "$CUR" = "$NEW" ] || stop "FBRIDGE_HOST is neither the old nor the new Hub name"
say "0/6 founder config present (Hub name now: $([ "$CUR" = "$NEW" ] && echo new || echo old))"

# 1. the Hub serves the new name, and the old name no longer gets data (after the switch it gets only a 308)
HN="$(code "$NEW" /desk/v1/health)"; HO="$(code "$OLD" /desk/v1/health)"
[ "$HN" = 200 ] || stop "the Hub does not serve $NEW yet (health $HN); the switch (step 7) comes first, the founder keeps the working name"
[ "$HO" != 200 ] || stop "the Hub still serves $OLD with data (health 200); the old name must be switched off first"
say "1/6 the Hub serves the new name (health 200); the old name gets no data (answer $HO)"

# 2. RFC 9525: DNS-ID in subjectAltName (never the Common Name), at least one more day
[ -f "$CRT" ] || stop "the certificate of the Hub QUIC listener $CRT is missing"
openssl x509 -in "$CRT" -noout -ext subjectAltName 2>/dev/null | tr ',' '\n' | sed 's/^ *//' | grep -qx "DNS:$NEW" || stop "the Hub certificate has no DNS-ID $NEW in subjectAltName (RFC 9525: the Common Name is never used)"
openssl x509 -in "$CRT" -noout -checkend 86400 >/dev/null 2>&1 || stop "the Hub certificate ends within one day"
say "2/6 Hub certificate carries the DNS-ID $NEW (RFC 9525), valid for more than one day"

# 3. real QUIC handshake with server name = new name (post-quantum key exchange only)
H3="$("$DESK_BIN" h3check "$QADDR" "$NEW" "$CRT" 2>&1)"
printf '%s' "$H3" | grep -q 'H3CHECK OK: HTTP/3 200' || stop "QUIC handshake with server name $NEW failed: $(printf '%s' "$H3" | head -1)"
say "3/6 QUIC handshake + HTTP/3 health with server name $NEW: OK (TLS 1.3, X25519MLKEM768, AES-256-GCM)"

# 4. the same Hub keys on the new name as the founder pins (Rule 52 hybrid: Ed25519 AND ML-DSA-65)
KJ="$(curl -s -m 8 -H "Host: $NEW" "$HUB/desk/v1/key" 2>/dev/null)"
GOT="$(printf '%s' "$KJ" | python3 -c '
import sys, json, base64
try:
    j = json.load(sys.stdin); ed = bytes.fromhex(j["pub"]); pq = bytes.fromhex(j["pq"]["pub"])
    assert len(ed) == 32 and len(pq) == 1952 and j.get("alg") == "ed25519" and j["pq"].get("alg") == "ml-dsa-65"
    print(base64.b64encode(ed).decode(), base64.b64encode(pq).decode())
except Exception:
    print("BAD")
')"
PIN="$(sed -n 's/^Environment=FBRIDGE_PEER_ED=//p' "$CONF") $(sed -n 's/^Environment=FBRIDGE_PEER_PQ=//p' "$CONF")"
[ "$GOT" != BAD ] && [ -n "$GOT" ] || stop "the Hub key door on $NEW did not give an Ed25519 key and an ML-DSA-65 key"
[ "$GOT" = "$PIN" ] || stop "the Hub keys on $NEW differ from the keys the founder pins (Ed25519 AND ML-DSA-65)"
say "4/6 the Hub keys on $NEW equal the keys the founder pins (Ed25519 AND ML-DSA-65)"

if [ "$CUR" = "$NEW" ]; then say "DONE 6/6: the founder already reaches the Hub at $NEW; nothing changed. The old name is not in the founder config."; exit 0; fi

# 5. backup, one line replaced atomically, restart, health, reader started
mkdir -p "$BK" && chmod 700 "$BK" && cp -p "$CONF" "$BK/bridge.conf.$STAMP" || stop "backup failed"
[ -f "$BK/bridge.conf.first" ] || cp -p "$CONF" "$BK/bridge.conf.first"
restore(){ cp -p "$BK/bridge.conf.$STAMP" "$CONF.tmp.$$" && mv -f "$CONF.tmp.$$" "$CONF"; restart_founder; wait_health; say "FAIL: $1; the founder config was restored from $BK/bridge.conf.$STAMP"; exit 1; }
sed "s|^Environment=FBRIDGE_HOST=$OLD\$|Environment=FBRIDGE_HOST=$NEW|" "$CONF" > "$CONF.tmp.$$" && chmod --reference="$CONF" "$CONF.tmp.$$" && mv -f "$CONF.tmp.$$" "$CONF" || restore "the config could not be written"
[ "$(grep -c "^Environment=FBRIDGE_HOST=$NEW\$" "$CONF")" = 1 ] || restore "the new FBRIDGE_HOST line is not in the config"
T0="$(date +%s)"; restart_founder || restore "the founder did not restart"
wait_health || restore "founder health is not 200 after the restart"
sleep 3; systemctl is-active --quiet "$FSVC" || restore "the founder service is not active"
reader_ok "$T0" || restore "the founder bridge reader did not start with the new name"
say "5/6 founder config moved to $NEW (backup $BK/bridge.conf.$STAMP), founder restarted, health 200, bridge reader started"

# 6. proof: no trace of the old name in the founder config
grep -q "$OLD" "$CONF" && restore "the old name is still in the founder config"
say "6/6 the old name $OLD is gone from the founder config"
say "DONE 6/6: the founder reaches the Hub only at $NEW. Next proof: the founder page Dual-OS Command Bridge answers with both signatures. Send this output to Claude."
