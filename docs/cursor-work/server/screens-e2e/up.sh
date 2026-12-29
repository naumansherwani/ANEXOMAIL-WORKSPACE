#!/bin/sh
# SANDBOX ONLY. up.sh <engine binary> <base scratch database>: engine + database stand-in until /var/tmp/toole2e/stop exists.
# No demo rows unless DEMO_SEED=1.
set -u
ENG="$1"; BASE="$2"; ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"; HERE=$ROOT/docs/cursor-work/server/tools-attack; D=/var/tmp/toole2e; DB=toolatk_$$; cd "$ROOT"
FILES="server/rust/toolx_core.rs server/rust/toolx_glue.rs server/rust/crmx_glue.rs server/rust/consentx_core.rs server/rust/consentx_glue.rs docs/cursor-work/sql/E292_company_tools.sql docs/cursor-work/server/tools-attack/hack.py"
for p in 3200 54387 54325; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > $D/v.key; cp "$HERE/../sales-attack/setup.sql" $D/; cp docs/cursor-work/sql/E292_company_tools.sql $D/e292.sql; chmod a+r $D/*.sql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
python3 "$ROOT/docs/cursor-work/server/screens-e2e/standin.py" $DB 54387 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!; E=0
trap 'kill $S $E 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/e292.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
if [ "${DEMO_SEED:-0}" = 1 ]; then $P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/setup.sql || exit 1; fi
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ATTACH_VAULT_KEY_FILE=$D/v.key ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
echo $DB > $D/db; touch $D/up; while [ ! -f $D/stop ]; do sleep 1; done; exit 0
