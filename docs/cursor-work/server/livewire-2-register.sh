#!/usr/bin/env bash
# LIVE WIRE, STEP 2 (his word 4 Dec 2026 HAAN HAI): REGISTERS the founder bridge key on BOTH sides and records the key comparison. Run after step 1 (livewire-1-prepare.sh) said DONE.
# FOUNDER half: the founder program itself registers its hybrid key (Ed25519 AND ML-DSA-65 fingerprints, door fbridge_key_register) and records the comparison (door fbridge_ceremony_record).
# HUB half: the one administrator registers the founder composite fingerprint through the Hub's own door desk.fadm_bridge_key_register (the Hub has no screen for this).
# THE COMPARISON: the Hub keys are read again from the Hub key door on this server and must equal, byte for byte, the Hub keys the founder service was given in step 1; only then it is recorded.
# It NEVER opens the window: the window opens only by the administrator with ONE hardware touch on the Hub screen. No seed, no database address and no account id is printed.
# Safe to run twice: a key that is already registered is reported as already there, the comparison is recorded once.
# TEST HOOK (sandbox only): LW_ETC, LW_KEY_JSON=<file>, LW_FRUN=<program that stands in for the founder program>, LW_DESK_URL, LW_WORKING_URL.
set -u
ETC="${LW_ETC:-/etc}"
FSVC=anexomail-founder; FUSER=anexomail-founder; KID=founder-bridge-1; HOST=commandcenteros.anexomail.com
FU="$ETC/systemd/system/$FSVC.service.d"; CONF="$FU/bridge.conf"
PSQL="env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql"
stop(){ echo "STOP: $*"; echo "The window was not opened. Paste this output."; exit 1; }
command -v python3 >/dev/null || stop "python3 is missing"
command -v psql >/dev/null || stop "psql is not installed"
[ -n "${LW_FRUN:-}" ] || [ "$(id -u)" = 0 ] || stop "run as root"
[ -r "$CONF" ] || stop "step 1 has not run yet (the founder bridge settings are missing)"

# the founder program is run exactly as the service runs it: same user, same settings file, same bridge settings
EARGS=(); while IFS= read -r L; do EARGS+=(-E "$L"); done < <(sed -n 's/^Environment=\(FBRIDGE_[A-Z_]*=.*\)$/\1/p' "$CONF")
[ "${#EARGS[@]}" -ge 8 ] || stop "the founder bridge settings are incomplete"
frun(){
  if [ -n "${LW_FRUN:-}" ]; then "$LW_FRUN" "$@"; return; fi
  EF="$(systemctl show "$FSVC" -p EnvironmentFiles --value 2>/dev/null | awk '{print $1}')"; [ -n "$EF" ] || EF=/etc/anexomail/founder.env
  systemd-run --wait --pipe -q --collect -p User="$FUSER" -p EnvironmentFile="$EF" "${EARGS[@]}" /opt/anexomail-founder/anexomail-founder "$@" 2>&1
}
conf(){ sed -n "s/^Environment=$1=//p" "$CONF" | head -1; }

echo "== 1/5 the founder key (public fingerprint)"
FFP="$(frun bridge-keys | sed -n 's/^fingerprint: *//p' | head -1)"
case "$FFP" in *[!0-9a-f]*|"") stop "the founder program did not give its fingerprint";; esac
[ "${#FFP}" = 64 ] || stop "the founder fingerprint is not 64 characters"
echo "   founder fingerprint: $FFP"

echo "== 2/5 the comparison: Hub keys now against the Hub keys given to the founder in step 1"
if [ -n "${LW_KEY_JSON:-}" ]; then KJ="$(cat "$LW_KEY_JSON")"; else KJ="$(curl -s -m 8 -H "Host: $HOST" http://127.0.0.1:4400/desk/v1/key)"; fi
CMP="$(printf '%s' "$KJ" | PED="$(conf FBRIDGE_PEER_ED)" PPQ="$(conf FBRIDGE_PEER_PQ)" python3 -c '
import sys, os, json, base64, hashlib
try:
    j = json.load(sys.stdin); ed = bytes.fromhex(j["pub"]); pq = bytes.fromhex(j["pq"]["pub"])
    ced = base64.b64decode(os.environ["PED"]); cpq = base64.b64decode(os.environ["PPQ"])
except Exception:
    print("BAD"); sys.exit(0)
if len(ed) != 32 or len(pq) != 1952:
    print("BAD"); sys.exit(0)
if ed != ced or pq != cpq:
    print("DIFF"); sys.exit(0)
print(hashlib.sha256(b"anexo-bridge-hybrid-v1" + ed + pq).hexdigest())
')"
[ "$CMP" != BAD ] && [ -n "$CMP" ] || stop "the Hub key door did not answer with both keys"
[ "$CMP" != DIFF ] || stop "the Hub keys changed since step 1; run step 1 again, then this step"
HUBFP="$CMP"; [ "$HUBFP" != "$FFP" ] || stop "the two fingerprints are the same, which can never be right"
echo "   equal, byte for byte. Hub fingerprint: $HUBFP"

echo "== 3/5 founder side: register the key, record the comparison"
R1="$(frun bridge-register | tail -1)"
case "$R1" in "bridge-register: ok") echo "   founder key registered";; "bridge-register: exists") echo "   founder key was already registered";; *) stop "founder registration answered: $(printf '%s' "$R1" | cut -c1-80)";; esac
if [ -n "${LW_WORKING_URL:-}" ]; then WORKING_URL="$LW_WORKING_URL"; else WORKING_URL="$( ( set +u; . "$ETC/anexomail/sync.env" >/dev/null 2>&1; printf '%s' "${WORKING_URL:-}" ) )"; fi
PST=""; [ -n "$WORKING_URL" ] && PST="$($PSQL "$WORKING_URL" -X -q -t -A -c "select coalesce(public.fbridge_pause_state() ->> 'reason', '') || ':' || coalesce(public.fbridge_pause_state() ->> 'paused', '')" 2>/dev/null)"
if [ "${PST#*:}" = false ]; then echo "   comparison was already recorded (the sender is not held)"
elif [ -n "$PST" ] && [ "${PST%%:*}" != ceremony ]; then echo "   comparison was already recorded; the sender is held for another reason: ${PST%%:*}"
else
  R2="$(frun bridge-confirm "$HUBFP" | tail -1)"
  [ "$R2" = "bridge-confirm: ok" ] || stop "recording the comparison answered: $(printf '%s' "$R2" | cut -c1-80)"
  echo "   comparison recorded"
fi

echo "== 4/5 Hub side: the administrator registers the founder key"
if [ -n "${LW_DESK_URL:-}" ]; then DESK_DB_URL="$LW_DESK_URL"; else [ -r "$ETC/anexomail-desk/db.env" ] || stop "the Hub database settings are not readable"; DESK_DB_URL="$( ( set +u; . "$ETC/anexomail-desk/db.env" >/dev/null 2>&1; printf '%s' "${DESK_DB_URL:-}" ) )"; fi
[ -n "$DESK_DB_URL" ] || stop "the Hub database address is not set"
NADM="$($PSQL "$DESK_DB_URL" -X -q -t -A -c "SELECT count(*) FROM desk.fadm_owner WHERE role = 'owner' AND active AND status = 'active'" 2>/dev/null)" || stop "the Hub database did not answer"
[ "$NADM" = 1 ] || stop "expected exactly one active administrator on the Hub, found ${NADM:-none}"
R3="$($PSQL "$DESK_DB_URL" -X -q -t -A -v fp="$FFP" -v kid="$KID" 2>/dev/null <<'SQL'
SELECT CASE
  WHEN EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE key_id = :'kid' AND retired_at IS NULL AND fingerprint = decode(:'fp', 'hex')) THEN 'same'
  WHEN EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE key_id = :'kid') THEN 'other'
  ELSE desk.fadm_bridge_key_register((SELECT id FROM desk.fadm_owner WHERE role = 'owner' AND active AND status = 'active'), :'kid', decode(:'fp', 'hex')) ->> 'why' END;
SQL
)"
case "$R3" in ok) echo "   founder key registered on the Hub";; same) echo "   founder key was already registered on the Hub (same fingerprint)";;
  other) stop "the Hub already holds another key under this name; nothing was changed";; *) stop "Hub registration answered: $(printf '%s' "$R3" | cut -c1-80)";; esac

echo "== 5/5 state now"
echo "   Hub: live founder keys: $($PSQL "$DESK_DB_URL" -X -q -t -A -c 'SELECT count(*) FROM desk.fadm_bridge_key WHERE retired_at IS NULL' 2>/dev/null) (1 wanted) | window open: $($PSQL "$DESK_DB_URL" -X -q -t -A -c 'SELECT desk.fadm_bridge_on()' 2>/dev/null) (f wanted: this step never opens it)"
[ -n "$WORKING_URL" ] && echo "   founder: sender held: $($PSQL "$WORKING_URL" -X -q -t -A -c "select public.fbridge_pause_state() ->> 'paused'" 2>/dev/null) (false wanted)"
echo "== DONE step 2. Both sides know the key. The window is still closed."
echo "   STEP 3 (the administrator, ONE touch): Hub screen > Bridge > Security tab > paste this fingerprint > 15 minutes > open > touch the passkey:"
echo "   $FFP"
