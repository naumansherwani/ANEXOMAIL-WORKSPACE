#!/usr/bin/env bash
# AW-SIGNUP-FLOW ATTACK RUN, SANDBOX ONLY, never his server: the real engine program, the real SQL E295, a stand-in payment engine. Usage: run.sh <engine program> <scratch database with E294>.
set -u
ENG="$1"; BASE="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; D=/var/tmp/signatk; DB=signatk_$$; cd "$ROOT"
FILES="server/rust/startx_core.rs server/rust/startx_glue.rs docs/cursor-work/sql/E295_signup_flow.sql docs/cursor-work/sql/E303_onboard_questions.sql docs/cursor-work/server/signup-attack/hack.py"
for p in 3200 54387 54325 54340; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; cp docs/cursor-work/sql/E295_signup_flow.sql $D/e295.sql; cp docs/cursor-work/sql/E296_closed_countries_wall.sql $D/e296.sql; cp docs/cursor-work/sql/E297_one_account.sql $D/e297.sql; cp docs/cursor-work/sql/E303_onboard_questions.sql $D/e303.sql; chmod a+r $D/*.sql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
export STANDIN_DOORS='^(signup_[a-z_]+295|closed_[a-z_]+296|(one|agree)_[a-z_]+297|onboard_[a-z_]+303|billing_guest_intent_(open|claim)|resolve_plan)$' STANDIN_WHO='{"dan":["5a000000-0000-4000-8000-000000000004","dan@anexomail.com","a"],"sara":["5a000000-0000-4000-8000-000000000001","sara@anexomail.com","a"],"thief":["5a000000-0000-4000-8000-000000000002","thief@anexomail.com","b"],"third":["5a000000-0000-4000-8000-000000000003","third@anexomail.com","b"]}'
python3 "$HERE/../deal-attack/standin.py" $DB 54387 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!; E=
trap 'kill $S $E 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/e295.sql -f $D/e296.sql -f $D/e297.sql -f $D/e303.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -c "insert into auth.users (id, email) values ('5a000000-0000-4000-8000-000000000001','sara@anexomail.com'),('5a000000-0000-4000-8000-000000000002','thief@anexomail.com'),('5a000000-0000-4000-8000-000000000003','third@anexomail.com')" || exit 1
head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > $D/pcp.key # a made-up key of this run only
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 PCP_KEY_FILE=$D/pcp.key POLAR_ENGINE_URL=http://127.0.0.1:54340 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
[ -n "${SCREEN:-}" ] && { bash "$SCREEN" $DB $D; exit $?; } # look at the pages with the same engine, no receipt
python3 "$HERE/hack.py" $DB $D | tee $D/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $D/run.log; sha256sum $FILES; } > docs/claude/state/SIGNUP-ATTACK-RECEIPT.txt
exit "$RC"
