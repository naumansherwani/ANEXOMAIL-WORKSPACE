#!/usr/bin/env bash
# BL-29CC1-F4 F4-OPEN-3 (SIDE: FOUNDER, 3 Dec 2026) F4-61: PREPARES the SECOND PLACE of the signed bridge heads: the witness identity (two seed files of its OWN, root only, 0600, made once, never overwritten, never the bridge seeds),
# the witness folder (its own folder, 0700, NOT the folder of the head copy file) and the FBRIDGE_WITNESS_* drop-in. It registers nothing and switches nothing ON on the other side.
# usage: bash fbridge-witness-setup.sh <witness-dir> <witness-key-id>      (witness-dir = a folder on his Storage Box mount, different from FBRIDGE_HEAD_DIR)
# TEST HOOK: FBRIDGE_SETUP_ETC=/tmp/x puts the seeds and the drop-in under that folder (sandbox proof).
set -eu
[ $# -eq 2 ] || { echo "usage: fbridge-witness-setup.sh <witness-dir> <witness-key-id>"; exit 2; }
WDIR="$1"; WID="$2"
case "$WDIR" in /*) ;; *) echo "witness dir: an absolute path"; exit 2;; esac
case "$WID" in *[!A-Za-z0-9_-]*|'') echo "witness key id: letters, digits, _ and - only"; exit 2;; esac
[ ${#WID} -ge 4 ] && [ ${#WID} -le 64 ] || { echo "witness key id: 4 to 64 characters"; exit 2; }
ROOT="${FBRIDGE_SETUP_ETC:-/etc}"; SD="$ROOT/anexomail-founder"; mkdir -p "$SD"; umask 077
HD=""; [ -f "$ROOT/systemd/system/anexomail-founder.service.d/bridge.conf" ] && HD=$(sed -n 's/^Environment=FBRIDGE_HEAD_DIR=//p' "$ROOT/systemd/system/anexomail-founder.service.d/bridge.conf" | head -1)
[ -z "$HD" ] || [ "$HD" != "$WDIR" ] || { echo "witness dir must differ from the head copy folder ($HD): two places, two folders"; exit 2; }
mkdir -p "$WDIR"; chmod 0700 "$WDIR"
for n in ed pq; do f="$SD/witness-$n.seed"; [ -s "$f" ] || { head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$f"; chmod 0600 "$f"; echo "witness seed made: $f (root only)"; }; done
U="$ROOT/systemd/system/anexomail-founder.service.d"; mkdir -p "$U"
cat > "$U/witness.conf" <<CONF
[Service]
Environment=FBRIDGE_WITNESS_DIR=$WDIR
Environment=FBRIDGE_WITNESS_KEY_ID=$WID
Environment=FBRIDGE_WITNESS_ED_SEED_FILE=$SD/witness-ed.seed
Environment=FBRIDGE_WITNESS_PQ_SEED_FILE=$SD/witness-pq.seed
CONF
chmod 0644 "$U/witness.conf"
echo "config written: $U/witness.conf"
echo "WITNESS KEYS (public only): FBRIDGE_WITNESS_ED_SEED_FILE=$SD/witness-ed.seed FBRIDGE_WITNESS_PQ_SEED_FILE=$SD/witness-pq.seed anexomail-founder bridge-witness-keys"
echo "NEXT: systemctl daemon-reload && systemctl restart anexomail-founder ; the page then shows Saved in 2 of 2 places once the first head is witnessed."
