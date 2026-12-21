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
bash "$T/server/rust/polar-payment/deploy.sh"
