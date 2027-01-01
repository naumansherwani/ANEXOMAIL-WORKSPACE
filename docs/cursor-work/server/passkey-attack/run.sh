#!/usr/bin/env bash
# AW-PASSKEY-FIRST ATTACK RUN, SANDBOX ONLY, never his server: the real engine program, the real SQL E297 and E298. Usage: run.sh <engine program> <scratch database with E296>.
set -u
ENG="$1"; BASE="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; D=/var/tmp/passatk; DB=passatk_$$; cd "$ROOT"
FILES="server/rust/acctx_core.rs server/rust/acctx_glue.rs server/rust/loginx_core.rs server/rust/loginx_glue.rs server/rust/passkey_core.rs server/rust/passkey_glue.rs server/rust/startx_core.rs server/rust/startx_glue.rs docs/cursor-work/sql/E298_passkey_first.sql docs/cursor-work/sql/E303_onboard_questions.sql docs/cursor-work/server/closed-attack/front.py docs/cursor-work/server/passkey-attack/front.py docs/cursor-work/server/passkey-attack/hack.py docs/cursor-work/sql/E301_test_account_way.sql"
for p in 3200 54387 54388 54325 54340; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
rm -rf $D; mkdir -p $D/keys $D/wimse; chmod 755 $D; cp docs/cursor-work/sql/E297_one_account.sql $D/e297.sql; cp docs/cursor-work/sql/E298_passkey_first.sql $D/e298.sql; cp docs/cursor-work/sql/E299_fair_blocks.sql $D/e299.sql; cp docs/cursor-work/sql/E300_browser_wall.sql $D/e300.sql; chmod a+r $D/*.sql
P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
export STANDIN_DOORS='^(signup_[a-z_]+295|closed_[a-z_]+296|(one|agree)_[a-z_]+297|first_[a-z_]+298|fair_[a-z_]+299|onboard_[a-z_]+303|identity_signup_appeal_open|[a-z_]+269|session_[a-z_]+233|recovery_codes?_[a-z]+|auth_user_id_by_email|passkey_status|consume_password_reset_token|is_registered_test_account|identity_signup_(decide|check)|identity_register_signals|signup_device_gate|device_vault_register|billing_guest_intent_(open|claim)|resolve_plan)$'
export FRONT_PEOPLE='[["5e000000-0000-4000-8000-000000000001","old@anexomail.com"],["5e000000-0000-4000-8000-000000000002","boss@anexomail.com"]]'
python3 "$HERE/../deal-attack/standin.py" $DB 54388 54325 $D/standin.log $D/box.jsonl >$D/standin.err 2>&1 & S=$!
python3 "$HERE/front.py" $DB 54387 http://127.0.0.1:54388 $D >$D/front.err 2>&1 & F=$!; E=
trap 'kill $S $F $E 2>/dev/null; [ -n "${KEEP:-}" ] || $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
Q="$P psql -X -q -v ON_ERROR_STOP=1 -d $DB"
for i in "1 old" "2 boss"; do set -- $i
  $Q -c "insert into auth.users (id, email, created_at) values ('5e000000-0000-4000-8000-00000000000$1', '$2@anexomail.com', now() - interval '90 days')" -c "insert into public.account_profiles (user_id, email, legal_name, display_name, country_iso2) values ('5e000000-0000-4000-8000-00000000000$1', '$2@anexomail.com', '$2', '$2', 'PK') on conflict (user_id) do nothing" -c "insert into public.account_recovery (user_id, kind, email, hint) values ('5e000000-0000-4000-8000-00000000000$1', 'other_email', '$2.home@inbox.test.example', 'x')" >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }; done
$Q -f $D/e297.sql >$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$Q -f $D/e298.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; }
$Q -f $D/e299.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; } # SQL E299: the newest text of the privacy page stands in this file
$Q -f $D/e300.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; } # SQL E299: the newest text of the privacy page stands in this file
cp docs/cursor-work/sql/E301_test_account_way.sql $D/e301.sql; $Q -f $D/e301.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; } # SQL E301: a test account lives by the rule of every customer
cp docs/cursor-work/sql/E302_iron_doors.sql $D/e302.sql; $Q -f $D/e302.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; } # SQL E302: everything below runs with the iron doors
cp docs/cursor-work/sql/E303_onboard_questions.sql $D/e303.sql; $Q -f $D/e303.sql >>$D/install.log 2>&1 || { tail -3 $D/install.log; exit 1; } # SQL E303: the two questions of Create your workspace
$Q -c "grant select, insert, update, delete on public.organisations, public.org_members, public.account_organisations, public.account_org_members, public.user_roles to service_role" >>$D/install.log 2>&1 || exit 1 # the same for the company of the first day
$Q -c "grant select, insert, update on public.account_profiles, public.account_phones, public.account_recovery to service_role" -c "grant select, insert, update, delete on public.webauthn_challenges, public.webauthn_credentials to service_role" >>$D/install.log 2>&1 || exit 1 # the scratch copy carries no table rights for the engine role; his live database does
head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > $D/pcp.key # a made-up key of this run only
( cd $D && SUPABASE4_URL=http://127.0.0.1:54387 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR=$D/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$D/wimse MAIL_SMTP_PORT=54325 PCP_KEY_FILE=$D/pcp.key POLAR_ENGINE_URL=http://127.0.0.1:54340 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$D/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
[ -n "${SCREEN:-}" ] && { bash "$SCREEN" $DB $D; exit $?; } # look at the pages with the same engine, no receipt
python3 "$HERE/hack.py" $DB $D | tee $D/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $D/run.log; sha256sum $FILES; } > docs/claude/state/PASSKEY-ATTACK-RECEIPT.txt
exit "$RC"
