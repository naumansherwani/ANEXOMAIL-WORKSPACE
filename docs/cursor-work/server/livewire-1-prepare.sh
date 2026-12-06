#!/usr/bin/env bash
# LIVE WIRE, STEP 1 (his word 4 Dec 2026 HAAN HAI): PREPARES both halves of the bridge on his ONE server and finds every value itself (no value is typed by hand).
# FOUNDER half: four seed files (made once, never overwritten, readable only by the service user), the bridge settings, the folders of the two places on the Storage Box.
# HUB half: the network pin (the two bridge doors answer only this server itself). Then both services are restarted and their health is shown.
# It NEVER registers a key and NEVER opens the window: the window opens only by the administrator with ONE hardware touch on the Hub screen. No secret is printed.
# Facts used (his paste of livewire-facts.sh): Hub HTTP/3 on udp 4400, founder unit User=anexomail-founder with ProtectSystem=strict (so the two Storage Box folders need ReadWritePaths).
# TEST HOOK (sandbox only): LW_ETC=/tmp/x LW_BOX=/tmp/box LW_KEY_JSON=<file> LW_FUID=<uuid> LW_DRY=1 writes under those folders and touches no service.
set -u
ETC="${LW_ETC:-/etc}"; BOX="${LW_BOX:-/mnt/anexomail-box}"; DRY="${LW_DRY:-0}"
FSVC=anexomail-founder; DSVC=anexomail-desk; FUSER=anexomail-founder
KID=founder-bridge-1; WID=founder-witness-1
HOST=commandcenteros.anexomail.com; ADDR=127.0.0.1:4400; DPATH=/desk/v1/bridge/glance; EPATH=/desk/v1/bridge/escalate
SD="$ETC/anexomail-founder"; FU="$ETC/systemd/system/$FSVC.service.d"; DU="$ETC/systemd/system/$DSVC.service.d"
HEADS="$BOX/founder-bridge-heads"; WDIR="$BOX/founder-bridge-witness"
stop(){ echo "STOP: $*"; echo "Nothing was switched on. Paste this output."; exit 1; }
command -v python3 >/dev/null || stop "python3 is missing"
[ "$DRY" = 1 ] || [ "$(id -u)" = 0 ] || stop "run as root"

echo "== 1/6 the Hub public keys (public values)"
if [ -n "${LW_KEY_JSON:-}" ]; then KJ="$(cat "$LW_KEY_JSON")"; else KJ="$(curl -s -m 8 -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/key)"; fi
PEERS="$(printf '%s' "$KJ" | python3 -c '
import sys, json, base64, hashlib
try:
    j = json.load(sys.stdin); ed = bytes.fromhex(j["pub"]); pq = bytes.fromhex(j["pq"]["pub"])
except Exception:
    print("BAD"); sys.exit(0)
if len(ed) != 32 or len(pq) != 1952 or j.get("alg") != "ed25519" or j["pq"].get("alg") != "ml-dsa-65":
    print("BAD"); sys.exit(0)
fp = hashlib.sha256(b"anexo-bridge-hybrid-v1" + ed + pq).hexdigest()
print(base64.b64encode(ed).decode(), base64.b64encode(pq).decode(), fp)
')"
[ "$PEERS" != BAD ] && [ -n "$PEERS" ] || stop "the Hub key door did not give an Ed25519 key (32 bytes) and an ML-DSA-65 key (1952 bytes)"
PED="${PEERS%% *}"; R="${PEERS#* }"; PPQ="${R%% *}"; HUBFP="${R#* }"
echo "   Hub keys read: Ed25519 and ML-DSA-65. Hub fingerprint: $HUBFP"

echo "== 2/6 the founder account"
if [ -n "${LW_FUID:-}" ]; then FUID="$LW_FUID"; else
  [ -r "$ETC/anexomail/sync.env" ] || stop "$ETC/anexomail/sync.env is not readable"
  # the file is a shell file (it may say export, or use quotes): it is read the same way sql-run.sh reads it, inside a subshell
  WORKING_URL="$( ( set +u; . "$ETC/anexomail/sync.env" >/dev/null 2>&1; printf '%s' "${WORKING_URL:-}" ) )"
  [ -n "$WORKING_URL" ] || stop "the database address is not set in $ETC/anexomail/sync.env"
  command -v psql >/dev/null || stop "psql is not installed"
  # more than one founder account can exist: the one the Chairman really signs in with is taken = the account whose live (not revoked) passkey was used most recently
  FUID="$(psql "$WORKING_URL" -X -q -t -A -c 'select a.user_id from public.founder_accounts a join public.founder_passkeys p on p.user_id = a.user_id where p.revoked_at is null and p.last_used_at is not null order by p.last_used_at desc limit 1' 2>/dev/null)" || stop "the database did not answer the founder account question"
  NACC="$(psql "$WORKING_URL" -X -q -t -A -c 'select count(*) from public.founder_accounts' 2>/dev/null)"
  [ -n "$FUID" ] || stop "no founder account has a passkey that was ever used ($NACC accounts)"
  echo "   founder accounts: ${NACC:-?}; taken = the one whose passkey signed in most recently"
fi
case "$FUID" in [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-????-????-????-????????????) ;; *) stop "the founder id is not a uuid";; esac
echo "   founder account found (id not printed)"

echo "== 3/6 founder keys (made once, never overwritten, never printed)"
mkdir -p "$SD" "$FU" "$DU"; umask 077
for n in bridge-ed bridge-pq witness-ed witness-pq; do f="$SD/$n.seed"
  if [ -s "$f" ]; then echo "   $n.seed: kept (already there)"; else head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$f"; echo "   $n.seed: made"; fi
  chmod 0400 "$f"; [ "$DRY" = 1 ] || chown "$FUSER":root "$f"
done
[ "$DRY" = 1 ] || { chown root:"$FUSER" "$SD"; chmod 0750 "$SD"; }

echo "== 4/6 the two places on the Storage Box"
BOXOK=1
for d in "$HEADS" "$WDIR"; do mkdir -p "$d" 2>/dev/null || BOXOK=0; done
if [ "$BOXOK" = 1 ] && [ "$DRY" != 1 ]; then
  chown "$FUSER" "$HEADS" "$WDIR" 2>/dev/null; chmod 0700 "$HEADS" "$WDIR" 2>/dev/null
  for d in "$HEADS" "$WDIR"; do runuser -u "$FUSER" -- sh -c "touch '$d/.lw-probe' && rm -f '$d/.lw-probe'" 2>/dev/null || BOXOK=0; done
fi
[ "$BOXOK" = 1 ] && echo "   both folders are ready and the founder service can write them" || echo "   WARNING: the founder service cannot write the Storage Box folders; the wire still works, but the page will show Saved in 0 of 2 places until this is fixed (paste this line)"

# ReadWritePaths carries a minus sign: a missing folder (Storage Box not mounted) never stops the founder service.
echo "== 5/6 settings written (no secret inside; the keys in it are the Hub PUBLIC keys)"
umask 022
{ echo "[Service]"
  echo "Environment=FBRIDGE_HOST=$HOST"; echo "Environment=FBRIDGE_ADDR=$ADDR"; echo "Environment=FBRIDGE_DOOR_PATH=$DPATH"; echo "Environment=FBRIDGE_ESC_PATH=$EPATH"
  echo "Environment=FBRIDGE_KEY_ID=$KID"; echo "Environment=FBRIDGE_ED_SEED_FILE=$SD/bridge-ed.seed"; echo "Environment=FBRIDGE_PQ_SEED_FILE=$SD/bridge-pq.seed"
  echo "Environment=FBRIDGE_PEER_ED=$PED"; echo "Environment=FBRIDGE_PEER_PQ=$PPQ"; echo "Environment=FBRIDGE_UID=$FUID"
  if [ "$BOXOK" = 1 ]; then echo "Environment=FBRIDGE_HEAD_DIR=$HEADS"; echo "ReadWritePaths=-$HEADS -$WDIR"; fi
} > "$FU/bridge.conf"
if [ "$BOXOK" = 1 ]; then
  { echo "[Service]"; echo "Environment=FBRIDGE_WITNESS_DIR=$WDIR"; echo "Environment=FBRIDGE_WITNESS_KEY_ID=$WID"
    echo "Environment=FBRIDGE_WITNESS_ED_SEED_FILE=$SD/witness-ed.seed"; echo "Environment=FBRIDGE_WITNESS_PQ_SEED_FILE=$SD/witness-pq.seed"; } > "$FU/witness.conf"
fi
printf '[Service]\nEnvironment=DESK_BRIDGE_PIN=127.0.0.1,::ffff:127.0.0.1\n' > "$DU/bridge-pin.conf"
chmod 0644 "$FU/bridge.conf" "$DU/bridge-pin.conf"; [ -f "$FU/witness.conf" ] && chmod 0644 "$FU/witness.conf"
echo "   founder: $FU/bridge.conf$([ -f "$FU/witness.conf" ] && echo ' + witness.conf')"
echo "   Hub: network pin = this server only (127.0.0.1); every other address gets Not found before any signature work"

echo "== 6/6 restart and health"
if [ "$DRY" = 1 ]; then echo "   DRY RUN: no service touched"; else
  systemctl daemon-reload
  systemctl restart "$DSVC"; systemctl restart "$FSVC"
  for W in $(seq 1 40); do [ "$(curl -s -o /dev/null -w %{http_code} http://127.0.0.1:3210/healthz)" = 200 ] && break; sleep 1; done
  for W2 in $(seq 1 40); do [ "$(curl -s -o /dev/null -w %{http_code} -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/health)" = 200 ] && break; sleep 1; done
  FH="$(curl -s -o /dev/null -w %{http_code} http://127.0.0.1:3210/healthz)"; DH="$(curl -s -o /dev/null -w %{http_code} -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/health)"
  if [ "$FH" != 200 ]; then   # SAFETY: the founder site comes first; the new settings are taken away again and the service restarted as it was
    rm -f "$FU/bridge.conf" "$FU/witness.conf"; systemctl daemon-reload; systemctl restart "$FSVC"; sleep 4
    echo "   ROLLED BACK: the founder service did not answer with the bridge settings, so they were removed; founder health now: $(curl -s -o /dev/null -w %{http_code} http://127.0.0.1:3210/healthz)"
    journalctl -u "$FSVC" -n 12 --no-pager 2>/dev/null | cut -c1-200 | sed 's/^/     /'; stop "founder settings rolled back"
  fi
  if [ "$DH" != 200 ]; then
    rm -f "$DU/bridge-pin.conf"; systemctl daemon-reload; systemctl restart "$DSVC"; sleep 4
    echo "   ROLLED BACK: the Hub did not answer with the pin, so the pin was removed; Hub health now: $(curl -s -o /dev/null -w %{http_code} -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/health)"; stop "Hub pin rolled back"
  fi
  echo "   founder health: $(curl -s -o /dev/null -w %{http_code} http://127.0.0.1:3210/healthz) (200 wanted) | Hub health: $(curl -s -o /dev/null -w %{http_code} -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/health) (200 wanted)"
  echo "   founder log lines about the bridge (newest):"
  journalctl -u "$FSVC" --since "-90s" --no-pager 2>/dev/null | grep -iE 'bridge|witness' | tail -6 | cut -c1-200 | sed 's/^/     /'
  echo "   founder bridge identity (public):"
  runuser -u "$FUSER" -- env FBRIDGE_ED_SEED_FILE="$SD/bridge-ed.seed" FBRIDGE_PQ_SEED_FILE="$SD/bridge-pq.seed" /opt/anexomail-founder/anexomail-founder bridge-keys 2>&1 | grep -E '^fingerprint' | cut -c1-120 | sed 's/^/     /'
  if [ -r /etc/anexomail-desk/db.env ]; then . /etc/anexomail-desk/db.env
    echo "   Hub window open now: $(env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${DESK_DB_URL:-}" -X -q -t -A -c 'SELECT desk.fadm_bridge_on()' 2>/dev/null || echo unknown) (false wanted: this step never opens it)"
  fi
fi
echo "== DONE step 1. No key registered, window still closed. Next step = key registration (step 2), then ONE touch on the Hub screen."
