#!/usr/bin/env bash
# AW-PACKAGE-TRUTH ATTACK RUN, SANDBOX ONLY, never his server. Makes a fresh copy of a template database that carries AD25 and AD41 (the consent tables),
# gives the test company a package the way the live system does, installs E290 and runs every attack of sqlhack.py.
# Usage: run.sh <template database>. Exit 0 only when every attack was refused; then the receipt is sealed to the bytes of E290.
set -u
T="${1:?template database}"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"
F="$ROOT/docs/cursor-work/sql/E290_package_truth.sql"; D=pkgatk_$$; W=/var/tmp/pkgatk; mkdir -p $W; chmod 755 $W; cp "$F" $W/e290.sql; chmod 644 $W/e290.sql
su postgres -c "createdb -T $T $D" || exit 2
trap 'su postgres -c "dropdb --if-exists $D" >/dev/null 2>&1' EXIT
su postgres -c "psql -X -q -At -d $D" <<'SQL' >/dev/null
create table if not exists public.trial_accounts (user_id uuid primary key, plan text);
insert into public.trial_accounts values ('f0000000-0000-4000-8000-000000000001', 'business_max') on conflict (user_id) do update set plan = excluded.plan;
insert into public.orgs (id, name) values ('f0000000-0000-4000-8000-0000000000a1', 'F1') on conflict do nothing;
SQL
su postgres -c "psql -X -q -v ON_ERROR_STOP=1 -d $D -f $W/e290.sql" >$W/install.log 2>&1 || { echo "FAIL | E290 did not install"; tail -3 $W/install.log; exit 1; }
python3 "$HERE/sqlhack.py" "$D" | tee $W/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $W/run.log; echo "template $T"; sha256sum "$F" | sed "s#$ROOT/##"; } > "$ROOT/docs/claude/state/PKG-ATTACK-RECEIPT.txt"
exit "$RC"
