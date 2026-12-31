#!/usr/bin/env bash
# AW-CLOSED-COUNTRIES: the wall of the closed countries in the kernel. Reads the newest repo commit; the work is done by country_wall.py.
#   MODE=plan (default, reads only, nothing changes) | apply | rollback
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/country-wall.sh)
set -uo pipefail
MODE="${MODE:-plan}"; R="${REPO:-/opt/anexomail-web}"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; chmod 700 "$T"
git -C "$R" show origin/main:docs/cursor-work/server/country_wall.py > "$T/country_wall.py" && git -C "$R" show origin/main:src/lib/answer-key-pin.ts > "$T/pin.ts" || { echo "STOP: the repo could not be read; nothing changed"; exit 1; }
export PIN256="$(grep -oE '^ +"[0-9a-f]{64}"' "$T/pin.ts" | head -1 | tr -d ' "')" PIN512="$(grep -oE '^ +"[0-9a-f]{128}"' "$T/pin.ts" | head -1 | tr -d ' "')"
python3 -I "$T/country_wall.py" "$MODE"
