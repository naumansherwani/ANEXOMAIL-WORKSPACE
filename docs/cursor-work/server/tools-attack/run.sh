#!/usr/bin/env bash
# AW-COMPANY-TOOLS ATTACK RUN, SANDBOX ONLY, never his server. Usage: run.sh <engine program> <scratch database with the CRM, E291 and E292>. Exit 0 only when every attack was refused; then the receipt is sealed.
set -u
ENG="$1"; BASE="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; D=/var/tmp/toolatk; DB=toolatk_$$; cd "$ROOT"
FILES="server/rust/toolx_core.rs server/rust/toolx_glue.rs server/rust/crmx_glue.rs server/rust/consentx_core.rs server/rust/consentx_glue.rs docs/cursor-work/sql/E292_company_tools.sql docs/cursor-work/server/tools-attack/hack.py"
for p in 3200 54387 54325; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > $D/v.key; cp "$HERE/../sales-attack/seed.psql" $D/; cp docs/cursor-work/sql/E292_company_tools.sql $D/e292.sql; chmod a+r $D/*.sql $D/*.psql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
python3 "$HERE/../sales-attack/standin.py" $DB 54387 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!; E=0
trap 'kill $S $E 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/e292.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/seed.psql || exit 1
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ATTACH_VAULT_KEY_FILE=$D/v.key ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
python3 "$HERE/hack.py" $DB $D/box.jsonl | tee $D/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $D/run.log; sha256sum $FILES; } > docs/claude/state/TOOLS-ATTACK-RECEIPT.txt
exit "$RC"
