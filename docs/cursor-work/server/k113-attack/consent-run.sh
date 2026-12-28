#!/usr/bin/env bash
# K11.3.E ATTACK RUN on the consent doors, SANDBOX ONLY, never his server: the REAL engine program, a stand-in database front and a HOSTILE relay.
# Usage: consent-run.sh <engine program> <work folder>. Exit 0 only when every attack was refused.
set -u
ENG="$1"; D="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"
FILES="server/rust/consentx_core.rs server/rust/consentx_glue.rs server/rust/ansign_core.rs"
for p in 3200 54386 44420 44499; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do [ "$ROOT/$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f: build it first"; exit 2; }; done
rm -rf "$D"; mkdir -p "$D/keys" "$D/wimse"; : > "$D/standin.log"; : > "$D/relay.log"; echo normal > "$D/mode"; printf '0123456789abcdef0123456789abcdef0123' > "$D/pcp.key"
python3 "$HERE/standin.py" none 54386 "$D/standin.log" >"$D/standin.err" 2>&1 & S=$!
python3 "$HERE/relay_hostile.py" 44420 "$D/mode" "$D/relay.log" >"$D/relay.err" 2>&1 & Y=$!
( cd "$D" && SUPABASE4_URL=http://127.0.0.1:54386 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR="$D/keys" FOUNDER_EMAILS=f@founder.test WIMSE_DIR="$D/wimse" POLAR_ENGINE_URL=http://127.0.0.1:34400 PCP_KEY_FILE="$D/pcp.key" \
  CONSENT_RELAY_URL=http://127.0.0.1:44420 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >"$D/engine.log" 2>&1 ) & E=$!
trap 'kill $S $Y $E 2>/dev/null' EXIT
sleep 7
python3 "$HERE/consent.py" "$D/relay.log" "$D/mode" | tee "$D/run.log"; RC=${PIPESTATUS[0]}
grep -c "SECRET\|cust" "$D/engine.log" >/dev/null && grep -n "SECRET\|Bearer" "$D/engine.log" | head -3 && { echo "FAIL | the engine log carries a secret or a sign-in"; RC=1; }
[ "$RC" = 0 ] && ( cd "$ROOT" && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^FAILS:' "$D/run.log"; sha256sum $FILES; } > docs/claude/state/K113E-ATTACK-RECEIPT.txt )
exit "$RC"
