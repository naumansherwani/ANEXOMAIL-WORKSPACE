#!/usr/bin/env bash
# BL-29CC1-D4a (SIDE: FOUNDER, 2 Dec 2026) D4a-1: PREPARES the founder half of the live wire: two seed files (root only, 0600, made once, never overwritten), the FBRIDGE_* drop-in, and the fingerprint line for the key ceremony.
# It NEVER registers a key on the other side and NEVER switches anything ON (that is the other side's owner, with a hardware touch).
# usage: bash fbridge-setup.sh <desk-host> <desk-addr host:port> <door-path-glance> <door-path-escalate> <peer-ed-b64> <peer-pq-b64> <key-id> <founder-uid>
# TEST HOOK: FBRIDGE_SETUP_ETC=/tmp/x puts everything under that folder (sandbox proof).
set -eu
[ $# -eq 8 ] || { echo "usage: fbridge-setup.sh <desk-host> <desk-addr> <door-path> <esc-path> <peer-ed-b64> <peer-pq-b64> <key-id> <founder-uid>"; exit 2; }
HOST="$1"; ADDR="$2"; DPATH="$3"; EPATH="$4"; PED="$5"; PPQ="$6"; KID="$7"; FUID="$8"
case "$FUID" in [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-*) ;; *) echo "founder uid: a uuid"; exit 2;; esac
case "$KID" in *[!A-Za-z0-9_.:-]*|'') echo "key id: letters, digits and _ . : - only"; exit 2;; esac
ROOT="${FBRIDGE_SETUP_ETC:-/etc}"; SD="$ROOT/anexomail-founder"; mkdir -p "$SD"; umask 077
for n in ed pq; do f="$SD/bridge-$n.seed"; [ -s "$f" ] || { head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$f"; chmod 0600 "$f"; echo "seed made: $f (root only)"; }; done
U="$ROOT/systemd/system/anexomail-founder.service.d"; mkdir -p "$U"
cat > "$U/bridge.conf" <<CONF
[Service]
Environment=FBRIDGE_HOST=$HOST
Environment=FBRIDGE_ADDR=$ADDR
Environment=FBRIDGE_DOOR_PATH=$DPATH
Environment=FBRIDGE_ESC_PATH=$EPATH
Environment=FBRIDGE_KEY_ID=$KID
Environment=FBRIDGE_ED_SEED_FILE=$SD/bridge-ed.seed
Environment=FBRIDGE_PQ_SEED_FILE=$SD/bridge-pq.seed
Environment=FBRIDGE_PEER_ED=$PED
Environment=FBRIDGE_PEER_PQ=$PPQ
Environment=FBRIDGE_UID=$FUID
CONF
chmod 0644 "$U/bridge.conf"
echo "config written: $U/bridge.conf"
echo "KEY CEREMONY (D4a-2): run  FBRIDGE_ED_SEED_FILE=$SD/bridge-ed.seed FBRIDGE_PQ_SEED_FILE=$SD/bridge-pq.seed anexomail-founder bridge-ceremony  and compare every group with the Desk side, out of band."
echo "THEN (D4a-3, D4a-4, by his hand only): anexomail-founder bridge-register, then anexomail-founder bridge-confirm <desk fingerprint>."
echo "NOT done on purpose: this script registers no key and switches nothing ON; the Desk window opens only by the Desk owner with a hardware touch."
