#!/usr/bin/env bash
# AW-CRM-SCREEN DEAL ROAD ATTACK RUN, SANDBOX ONLY, never his server. Usage: run.sh <engine program> <scratch database with E290 to E292>. Exit 0 only when every attack was refused; then the receipt is sealed.
set -u
ENG="$1"; BASE="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; D=/var/tmp/dealatk; DB=dealatk_$$; cd "$ROOT"
FILES="server/rust/crmx_core.rs server/rust/crmx_glue.rs server/rust/crmd_glue.rs server/rust/workx_core.rs server/rust/workx_glue.rs docs/cursor-work/sql/E293_crm_company_words.sql server/rust/crmset_core.rs server/rust/crmset_glue.rs docs/cursor-work/sql/E294_crm_screen_facts.sql docs/cursor-work/server/deal-attack/hack.py"
for p in 3200 54387 54325; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; cp "$HERE/../sales-attack/seed.psql" $D/; cp docs/cursor-work/sql/E293_crm_company_words.sql $D/e293.sql; cp docs/cursor-work/sql/E294_crm_screen_facts.sql $D/e294.sql; chmod a+r $D/*.sql $D/*.psql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
python3 "$HERE/standin.py" $DB 54387 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!; E=0
trap 'kill $S $E 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/e293.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/seed.psql || exit 1
# SQL E294 comes after the companies, as on his server
$P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $D/e294.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
# the live database gives the engine role the older CRM tables by itself; this scratch copy has to be told (only tables whose name carries no file number, the newer ones keep their walls)
$P psql -X -q -d $DB -c "do \$\$ declare t text; begin for t in select relname from pg_class where relnamespace='public'::regnamespace and relkind='r' and relname ~ '^crm_[a-z_]+\$' loop execute format('grant select, insert, update, delete on public.%I to service_role', t); end loop; end \$\$; alter role service_role bypassrls" || exit 1
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
[ -n "${SCREEN:-}" ] && { bash "$SCREEN" $DB $D; exit $?; } # look at the pages with the same engine, no receipt
python3 "$HERE/hack.py" $DB | tee $D/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $D/run.log; sha256sum $FILES; } > docs/claude/state/DEAL-ATTACK-RECEIPT.txt
exit "$RC"
