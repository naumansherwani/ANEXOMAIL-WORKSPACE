#!/usr/bin/env bash
# ANEXOMAIL RESOLUTION HUB (SIDE: ADMIN DESK): replace the SIGN-IN ADDRESS of the SAME owner row, by HIS hands on the server (BL-R3A0-MIGRATE MIG-23, his 5 and 6 Dec 2026 word: only the email is replaced, all data stays, the password is typed TWICE on the server).
# Made from his GOLD CODE desk-owner.sh (a preserved copy sits in the folder codes: GOLD-desk-owner.sh). The difference that matters: desk-owner.sh would make a NEW owner row for a new address; THIS script calls the AD65 door desk.fadm_owner_email_set, so the row, its passkeys, sessions, level and ledger identity stay exactly as they are.
# Flow: password twice with no echo -> `anexomail-desk hashpw` makes the ARGON2ID hash from stdin -> ONE psql transaction: AD65 door replaces the address (hash-chained record + ledger line), the new hash is stored on the same row, one ledger line owner.password_set. The password is never printed, never in a file, never in argv.
# DESK ISOLATION: touches ONLY schema desk, using the Desk's own /etc/anexomail-desk/db.env. Usage: bash desk-owner-email.sh   (optional env: OLD_EMAIL, NEW_EMAIL). Safe to run twice: the second run only sets the password again.
set -uo pipefail
ENVF=/etc/anexomail-desk/db.env; BIN=/opt/anexomail-desk/anexomail-desk
OLD="$(printf '%s' "${OLD_EMAIL:-admindesk@anexomail.com}" | tr 'A-Z' 'a-z')"; NEW="$(printf '%s' "${NEW_EMAIL:-resolutionhub@anexomail.com}" | tr 'A-Z' 'a-z')"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing (run ad-db-env.sh)"; exit 2; }; . "$ENVF"
[ -x "$BIN" ] || { echo "FAIL: $BIN missing (run desk-install.sh first)"; exit 2; }
"$BIN" hashpw </dev/null >/dev/null 2>&1; [ $? = 3 ] || { echo "FAIL: installed Desk binary has no hashpw (run desk-install.sh again)"; exit 2; }
[ -r /dev/tty ] || { echo "FAIL: needs a terminal (it asks for the password)"; exit 2; }
PSQL() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -t -A -v ON_ERROR_STOP=1 "$@"; }
# 0 facts first, nothing is written yet: AD65 must be installed, and the row must be there under the old OR the new address
[ "$(PSQL -c "select to_regprocedure('desk.fadm_owner_email_set(text,text,text)') is not null" 2>/dev/null)" = "t" ] || { echo "FAIL: AD65 is not installed (run the desk SQL install first)"; exit 2; }
HAVE="$(PSQL -v o="$OLD" -v n="$NEW" 2>/dev/null <<'Q'
select count(*) from desk.fadm_owner where role = 'owner' and email in (:'o', :'n');
Q
)"
[ "$HAVE" = "1" ] || { echo "FAIL: exactly one active owner row must carry $OLD or $NEW (found: ${HAVE:-none}); nothing changed"; exit 2; }
echo "Hub sign-in address: $OLD -> $NEW (same row, same keys). Type the password (12+ characters), nothing is shown." >/dev/tty
printf "%s" "password: " >/dev/tty; read -rs P1 </dev/tty; echo >/dev/tty; printf "%s" "again:    " >/dev/tty; read -rs P2 </dev/tty; echo >/dev/tty
[ "$P1" = "$P2" ] || { unset P1 P2; echo "FAIL: the two passwords differ, nothing changed"; exit 3; }
H="$(printf '%s\n' "$P1" | "$BIN" hashpw)" || { unset P1 P2; echo "FAIL: password refused (12 to 256 characters)"; exit 3; }; unset P1 P2
case "$H" in '$argon2id$'*) ;; *) echo "FAIL: not an ARGON2ID hash"; exit 3;; esac
env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -v ON_ERROR_STOP=1 -v o="$OLD" -v n="$NEW" -v h="$H" <<'S'
begin;
select 'address: ' || (r->>'why') as result from (select desk.fadm_owner_email_set(:'o', :'n') as r) q;
select 1 / (case when (desk.fadm_owner_email_set(:'o', :'n')->>'ok')::boolean then 1 else 0 end) as door_ok;   -- a refusal stops the whole transaction, nothing is written
update desk.fadm_owner set pw_hash = :'h', active = true where email = :'n' and role = 'owner';
insert into desk.fadm_ledger (kind, detail) values ('owner.password_set', jsonb_build_object('email', :'n', 'role', 'owner'));
commit;
select email, role, active, left(pw_hash, 9) as hash_kind from desk.fadm_owner where email = :'n';
S
[ $? = 0 ] || { echo "FAIL: the database refused, NOTHING was changed (read the line above)"; exit 3; }
echo "done: the sign-in address is $NEW on the SAME owner row; the password was never stored, only the ARGON2ID hash. Sign in at https://commandcenteros.anexomail.com/adminlogin with the new address."
