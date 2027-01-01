#!/usr/bin/env bash
# AW-CLOSED-COUNTRIES ATTACK RUN, SANDBOX ONLY, never his server: the real engine program, the real SQL E295 and E296. Usage: run.sh <engine program> <scratch database with E294>.
set -u
ENG="$1"; BASE="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; D=/var/tmp/closedatk; DB=closedatk_$$; cd "$ROOT"
FILES="server/rust/signx_core.rs server/rust/signx_glue.rs server/rust/loginx_glue.rs server/rust/passkey_glue.rs server/rust/acctx_glue.rs server/rust/startx_glue.rs server/rust/billpub_glue.rs server/rust/billx_glue.rs docs/cursor-work/sql/E296_closed_countries_wall.sql docs/cursor-work/server/closed-attack/front.py docs/cursor-work/server/closed-attack/hack.py"
for p in 3200 54387 54388 54325 54340; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; cp docs/cursor-work/sql/E295_signup_flow.sql $D/e295.sql; cp docs/cursor-work/sql/E296_closed_countries_wall.sql $D/e296.sql; cp docs/cursor-work/sql/E297_one_account.sql $D/e297.sql; chmod a+r $D/*.sql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
export STANDIN_DOORS='^(signup_[a-z_]+295|closed_[a-z_]+296|(one|agree)_[a-z_]+297|identity_signup_(decide|check)|identity_register_signals|signup_device_gate|billing_guest_intent_(open|claim)|billing_intent_open|recovery_code_redeem|resolve_plan)$'
export FRONT_PEOPLE='[["5c000000-0000-4000-8000-000000000001","sara@anexomail.com"],["5c000000-0000-4000-8000-000000000002","shut@anexomail.com"],["5c000000-0000-4000-8000-000000000003","none@anexomail.com"]]'
python3 "$HERE/../deal-attack/standin.py" $DB 54388 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!
python3 "$HERE/front.py" $DB 54387 http://127.0.0.1:54388 $D >$D/front.err 2>&1 & F=$!; E=
trap 'kill $S $F $E 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
Q="$P psql -X -q -v ON_ERROR_STOP=1 -d $DB"
$Q -f $D/e295.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
# the people stand there BEFORE the wall: one of an open country, one of a closed country, one who never said where he is
for i in "1 sara PK" "2 shut IL" "3 none "; do set -- $i
  $Q -c "insert into auth.users (id, email) values ('5c000000-0000-4000-8000-00000000000$1', '$2@anexomail.com')" -c "insert into public.account_profiles (user_id, email, legal_name, display_name, country_iso2) values ('5c000000-0000-4000-8000-00000000000$1', '$2@anexomail.com', '$2', '$2', nullif('${3:-}', '')) on conflict (user_id) do update set country_iso2 = excluded.country_iso2" >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }; done
$Q -f $D/e296.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$Q -f $D/e297.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
# the scratch copy carries no table rights for the engine role; his live database does
$Q -c "grant select, insert, update on public.account_profiles, public.account_phones, public.account_recovery to service_role" >>$D/install.log 2>&1 || exit 1
# the recovery code itself is another run's business: here every code is right, so only the closed country can say no
$Q -c "create or replace function public.recovery_code_redeem(_email text, _code text) returns jsonb language sql as 'select ''{\"ok\":true,\"codes_left\":5}''::jsonb'" >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > $D/pcp.key # a made-up key of this run only
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 PCP_KEY_FILE=$D/pcp.key POLAR_ENGINE_URL=http://127.0.0.1:54340 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
python3 "$HERE/hack.py" $DB $D | tee $D/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $D/run.log; sha256sum $FILES; } > docs/claude/state/CLOSED-ATTACK-RECEIPT.txt
exit "$RC"
