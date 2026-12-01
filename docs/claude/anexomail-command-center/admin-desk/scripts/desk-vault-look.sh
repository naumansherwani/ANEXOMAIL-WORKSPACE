#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK: READ-ONLY look at the Security Vault lock (his 1 Dec 2026 16:34 "pehle working tha ab working nahi hai").
# Changes NOTHING (every statement runs with default_transaction_read_only=on), prints no key, challenge, signature or secret: only closed reason words, counts and times.
set +e
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL empty"; exit 2; }
export PGOPTIONS="-c default_transaction_read_only=on"
Q(){ env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -At -F ' | ' -c "$1" 2>&1 | head -${2:-30}; }
echo "== 1. last 15 vault lines of the ledger (time | word | closed detail)"
Q "select ts::timestamp(0), kind, detail::text from desk.fadm_ledger where kind like 'vault.%' order by ts desc limit 15" 17
echo "== 2. owners: active passkeys | live post-quantum keys | open rows right now | refusals in the last 10 minutes"
Q "select o.role, (select count(*) from desk.fadm_passkey p where p.owner_id=o.id and p.revoked_at is null), (select count(*) from desk.fadm_vault_pq q where q.owner_id=o.id and q.revoked_at is null), (select count(*) from desk.fadm_vault_open v where v.owner_id=o.id and v.locked_at is null and v.expires_at>now()), (select count(*) from desk.fadm_ledger l where l.actor=o.id and l.kind='vault.denied' and l.ts>now()-interval '10 minutes') from desk.fadm_owner o where o.role='owner'" 6
echo "== 3. the last 6 open rows (opened | expires | device-bound | lock reason)"
Q "select opened_at::timestamp(0), expires_at::timestamp(0), dbsc_bound, coalesce(lock_reason,'(open)') from desk.fadm_vault_open order by id desc limit 6" 8
echo "== 4. the device-bound rule (newest row; none = not required)"
Q "select set_at::timestamp(0), require_dbsc from desk.fadm_vault_policy order by id desc limit 1" 3
echo "DONE: read only, nothing was changed"
