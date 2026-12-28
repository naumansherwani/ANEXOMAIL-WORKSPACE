#!/usr/bin/env bash
# K11.3.D ATTACK RUN, SANDBOX ONLY, never his server: the REAL engine program and the REAL SQL E289 (scratch PostgreSQL) are attacked by newdoors.py.
# Usage: run.sh <engine program> <base scratch database that already carries E289> <work folder>. Exit 0 only when every attack was refused.
set -u
ENG="$1"; BASE="$2"; D="$3"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; DB="${BASE}_k113"
FILES="server/rust/platx_core.rs server/rust/platx_glue.rs server/rust/faultx_core.rs server/rust/faultx_glue.rs server/rust/billpub_core.rs server/rust/billpub_glue.rs server/rust/signx_core.rs docs/cursor-work/sql/E289_platform_doors_walls.sql"
for p in 3200 54386; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$ROOT/$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f: build it first"; exit 2; };; esac; done
rm -rf "$D"; mkdir -p "$D/keys" "$D/wimse"; : > "$D/standin.log"; printf '0123456789abcdef0123456789abcdef0123' > "$D/pcp.key"
su postgres -c "dropdb --if-exists $DB" 2>/dev/null; su postgres -c "createdb -T $BASE $DB" || exit 2
su postgres -c "psql -q -d $DB -c \"insert into auth.users(id,email) values ('22222222-2222-4222-8222-222222222222','c@customer.test') on conflict do nothing\""
python3 "$HERE/standin.py" "$DB" 54386 "$D/standin.log" >"$D/standin.err" 2>&1 & S=$!
( cd "$D" && SUPABASE4_URL=http://127.0.0.1:54386 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR="$D/keys" FOUNDER_EMAILS=f@founder.test WIMSE_DIR="$D/wimse" POLAR_ENGINE_URL=http://127.0.0.1:34400 PCP_KEY_FILE="$D/pcp.key" \
  WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >"$D/engine.log" 2>&1 ) & E=$!
trap 'kill $S $E 2>/dev/null; su postgres -c "dropdb --if-exists --force $DB" 2>/dev/null' EXIT
sleep 7
python3 "$HERE/newdoors.py" "$D/standin.log" "$DB" | tee "$D/run.log"; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && ( cd "$ROOT" && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^FAILS:' "$D/run.log"; sha256sum $FILES; } > docs/claude/state/K113D-ATTACK-RECEIPT.txt )
exit "$RC"
