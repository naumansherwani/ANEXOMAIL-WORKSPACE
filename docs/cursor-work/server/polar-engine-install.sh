#!/usr/bin/env bash
# ANEXOMAIL: install the Polar engine (pm2 polar-rust-payment) from origin/main WITHOUT a git pull.
# Why: /opt/anexomail-web is kept by fetch + "git show" (pull.sh, sql-run.sh), so its working tree is
# never merged and "git pull" stops with "local changes would be overwritten" (20 Dec 2026). This script
# takes the engine folder straight out of origin/main into a temporary folder and runs the engine's own
# deploy.sh from there (backup of every changed file, cargo build, pm2 restart, health lines).
# It changes nothing in /opt/anexomail-web. The engine .env: ONLY the five product ids of Business Premium and
# Business Max (his 22 Dec 2026 ids, public product ids, no secret) are ADDED when their names are missing; a line
# that is already there is never changed, a backup is kept, no value of any other line is read or printed.
set -euo pipefail
WEB="${WEB_DIR:-/opt/anexomail-web}"
git -C "$WEB" fetch -q origin main
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
git -C "$WEB" archive origin/main server/rust/polar-payment | tar -x -C "$T"
echo "==> engine source: origin/main $(git -C "$WEB" rev-parse --short origin/main)"
ENV_FILE="${ENGINE_DIR:-/opt/polar-rust-payment}/.env"
if [ -f "$ENV_FILE" ]; then
  ADD=""
  while read -r NAME ID; do
    grep -qE "^(export )?$NAME=" "$ENV_FILE" || ADD="$ADD$NAME=$ID"$'\n'
  done <<'IDS'
POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY 44ba4f25-03ae-4993-b446-12a3ca855ea6
POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY 49dbf040-e3be-4b12-8ce8-e2dc2ad944e0
POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY ed0708d6-9772-4991-9dce-8f76b01ea237
POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH 5463349a-5ac6-4f41-8247-6fcba43b75c7
POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH ca01ff21-45fb-4293-bbbc-0ad8026a9ae4
IDS
  if [ -n "$ADD" ]; then
    cp -p "$ENV_FILE" "$ENV_FILE.bak.$(date +%Y%m%d%H%M%S)"
    { [ -z "$(tail -c1 "$ENV_FILE")" ] || echo; printf '%s' "$ADD"; } >> "$ENV_FILE"   # >> keeps the owner and the mode
    echo "==> product ids added: $(printf '%s' "$ADD" | cut -d= -f1 | tr '\n' ' ')"
  else
    echo "==> product ids: all five are already there"
  fi
fi
# WIMSE (28 Dec 2026, his word: the checkout call joins the mesh, everything else stays): the new engine REFUSES a checkout call without the
# awam engine's proof. So: check first, keep the old program, install, PROVE the road with a real signed probe (no order, the payment company
# is never called), and put the old program back when the proof does not come. Checkout can never be left broken by this script.
ENGINE_DIR="${ENGINE_DIR:-/opt/polar-rust-payment}"
MESH_PUB="${WIMSE_MESH_PUB:-/var/lib/anexomail/wimse/mesh.pub}"
BIN="$ENGINE_DIR/target/release/polar-rust-payment"
PM2="${PM2_BIN:-pm2}"
if [ ! -s "$MESH_PUB" ]; then
  echo "!! STOP: $MESH_PUB is not there yet (the awam engine writes it). Run the awam WEB line first. NOTHING was changed."
  exit 1
fi
if id polar >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 && ! runuser -u polar -- test -r "$MESH_PUB"; then
  echo "!! STOP: the engine user polar can not read $MESH_PUB. NOTHING was changed."
  exit 1
fi
if [ -f "$ENV_FILE" ] && grep -qE '^(export )?ANEXO_WIMSE=' "$ENV_FILE"; then
  cp -p "$ENV_FILE" "$ENV_FILE.bak.wimse.$(date +%Y%m%d%H%M%S)"
  sed -i -E '/^(export )?ANEXO_WIMSE=/d' "$ENV_FILE"   # his word: enforce is the default; only this one line is removed, a backup is kept
  echo "==> WIMSE: the old ANEXO_WIMSE line was removed from .env (backup kept)"
fi
OLD_BIN=""
if [ -x "$BIN" ]; then OLD_BIN="$BIN.before-wimse"; cp -p "$BIN" "$OLD_BIN"; fi
STARTED="$(date +%s)"
bash "${DEPLOY_SH:-$T/server/rust/polar-payment/deploy.sh}"
WAL="$( { [ -f "$ENV_FILE" ] && grep -E '^WAL_DIR=' "$ENV_FILE" | tail -1 | cut -d= -f2- | tr -d '[:space:]"'; } || true )"; WAL="${WAL:-$ENGINE_DIR/wal}"
PCP_CALL="${PCP_CALL:-$T/server/rust/polar-payment/pcp-call.sh}"
# 1) a call without any proof must be refused
NOPROOF="$(bash "$PCP_CALL" POST /api/v1/checkout/intent '{"wimse_probe":true}' 2>&1 | tr '\n' ' ' || true)"
# 2) the awam engine's own two-signature probe (every minute) must be accepted
PROVEN=""
for _ in $(seq 1 "${PROOF_TRIES:-30}"); do
  M="$(cut -d' ' -f1 "$WAL/wimse-last-proven" 2>/dev/null || echo 0)"
  case "$M" in ''|*[!0-9]*) M=0 ;; esac
  if [ "$M" -ge "$STARTED" ]; then PROVEN=1; break; fi
  sleep "${PROOF_WAIT:-5}"
done
case "$NOPROOF" in *wimse_*401*) echo "==> PROOF enforce: a checkout call without the engine proof is refused";; *) PROVEN=""; echo "!! the engine did not refuse a call without proof: ${NOPROOF:0:120}";; esac
if [ -n "$PROVEN" ]; then
  echo "==> PROOF WIMSE: the awam engine's two-signature call is accepted. Checkout is on the mesh."
else
  WHY="$(cat "$WAL/wimse-last-refused" 2>/dev/null | cut -c1-120 || true)"
  if [ -n "$OLD_BIN" ]; then
    cp -p "$OLD_BIN" "$BIN.new" && mv -f "$BIN.new" "$BIN"
    "$PM2" restart polar-rust-payment --update-env >/dev/null 2>&1 || true
    echo "!! FAIL: no proof from the awam engine (${WHY:-nothing seen}). The OLD engine is back; checkout works as before. Send this output."
  else
    echo "!! FAIL: no proof from the awam engine (${WHY:-nothing seen}) and there was no old program to put back. Send this output."
  fi
  exit 1
fi
