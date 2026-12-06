#!/usr/bin/env bash
# ANEXOMAIL RESOLUTION HUB (SIDE: ADMIN DESK): set the DISPLAY NAME of the SAME owner row (BL-R3A0-MIGRATE MIG-23, his 6 Dec 2026 word: the old words Admin Desk must not be seen anywhere; the row shows the name Command Head).
# Touches ONLY desk.fadm_owner.display_name of the one owner row (a display name is not a security field, so no ledger kind is added). No password, no email, no passkey, no session. Safe to run twice.
# Usage: bash desk-owner-name.sh   (optional env: OWNER_EMAIL, OWNER_NAME). DESK ISOLATION: schema desk only, the Desk's own /etc/anexomail-desk/db.env.
set -uo pipefail
ENVF=/etc/anexomail-desk/db.env
EM="$(printf '%s' "${OWNER_EMAIL:-resolutionhub@anexomail.com}" | tr 'A-Z' 'a-z')"; NM="${OWNER_NAME:-Command Head}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing (run ad-db-env.sh)"; exit 2; }; . "$ENVF"
env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -v ON_ERROR_STOP=1 -v em="$EM" -v nm="$NM" <<'S'
begin;
select 1 / (select count(*)::int from desk.fadm_owner where role = 'owner' and email = :'em');   -- exactly one owner row, else stop, nothing written
update desk.fadm_owner set display_name = :'nm' where email = :'em' and role = 'owner';
commit;
select email, display_name, role, active from desk.fadm_owner where email = :'em';
S
[ $? = 0 ] || { echo "FAIL: the database refused, NOTHING was changed"; exit 3; }
echo "done: the owner row shows the name $NM"
