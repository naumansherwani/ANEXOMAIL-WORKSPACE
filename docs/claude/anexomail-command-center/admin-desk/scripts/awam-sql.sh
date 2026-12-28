#!/usr/bin/env bash
# AWAM-DATABASE SQL for the Control Plane (his 25 Nov 2026 03:50 order: the WEB install carries NO SQL, like founder-install.sh; SQL runs only through SQL commands).
# Called by desk-sql-install.sh. Runs AD21..AD26 + AD82 + AD84 + AD87 + AD31 (+ CHECKs) on the awam database, sets the cp_lookup password and stores the read-only URL root-only in /etc/anexomail-controlplane/db.url for cp-install.sh.
set -u
REPO="${REPO:-/opt/anexomail-web}"; ETC=/etc/anexomail-controlplane
for t in psql openssl python3; do command -v $t >/dev/null 2>&1 || { echo "FAIL: $t not found"; exit 2; }; done
git -C "$REPO" fetch -q origin main || { echo "FAIL: fetch"; exit 2; }
show() { git -C "$REPO" show "origin/main:$1"; }
ADMIN="$( . /etc/anexomail/sync.env 2>/dev/null; printf %s "${WORKING_URL:-}" )"; [ -n "$ADMIN" ] || { echo "FAIL: no WORKING_URL in sync.env"; exit 2; }
psqla() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$ADMIN" -X -q -At -v ON_ERROR_STOP=1 "$@"; }
# SPEED (his 28 Dec 2026 10:25 word "SQL MAIN BHI ... YEH HAMESHA KE LIYE FIX KERO"): an AD file runs again (with its full selftest) ONLY when the file or its CHECK changed since its last GOOD run, or its CHECK is not all true now, or a file before it ran in this same install (cascade, so the order of the files is kept), or AD_FORCE=1. Otherwise only its CHECK runs. A stamp is written only after a run AND a true CHECK.
ADSTAMP=/etc/anexomail-controlplane/sql-applied; mkdir -p -m 700 "$ADSTAMP"; ADCASCADE="$(mktemp)"; trap 'rm -f "$ADCASCADE"' EXIT
adsha() { { show "admin-desk/sql/$1.sql"; show "admin-desk/sql/checks/$1-check.sql"; } 2>/dev/null | sha256sum | cut -d' ' -f1; }
adok() { local r; r="$(show "admin-desk/sql/checks/$1-check.sql" | psqla -f - 2>&1)"; [ -n "$r" ] && ! printf '%s\n' "$r" | grep -q '|f$' && ! printf '%s\n' "$r" | grep -qi error; }
# AD41 changes rights that AD25 gives (by design), so after AD41 the AD25 CHECK is false: AD25 is judged by its pair AD41 (stamp of both + the AD41 CHECK)
adrun() { local n="$1" h s rc chk="$1"; h="$(adsha "$n")"; [ "$n" = AD25 ] && { chk=AD41; [ -f "$ADSTAMP/AD41" ] && [ "$(cat "$ADSTAMP/AD41")" = "$(adsha AD41)" ] || chk=AD25; }
  if [ "${AD_FORCE:-}" != 1 ] && [ ! -s "$ADCASCADE" ] && [ -f "$ADSTAMP/$n" ] && [ "$(cat "$ADSTAMP/$n")" = "$h" ] && adok "$chk"; then echo "$n unchanged since its last good run, CHECK true: skipped (selftest not repeated)"; return 0; fi
  echo 1 >"$ADCASCADE"; s="$(mktemp)"; show "admin-desk/sql/$n.sql" >"$s"; psqla -f "$s" 2>&1 | tail -4; rc=${PIPESTATUS[0]}; rm -f "$s"
  if [ "$rc" = 0 ] && adok "$n"; then printf %s "$h" >"$ADSTAMP/$n"; else rm -f "$ADSTAMP/$n"; fi; return "$rc"; }
echo "== CP 3/7 database: AD21.sql + CHECK + read-only login cp_lookup"
adrun AD21 || { echo "FAIL: AD21.sql (a table it reads is missing?)"; exit 4; }; S="$(mktemp)"
show admin-desk/sql/checks/AD21-check.sql >"$S"; CH="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH" | sed 's/^/   /'
echo "$CH" | grep -q '|f$' && { echo "FAIL: AD21 CHECK has a false row"; exit 4; }; echo "$CH" | grep -qi error && { echo "FAIL: AD21 CHECK error"; exit 4; }
echo "== CP 3b/7 database: AD22.sql (census for Customers and Plans) + selftest + CHECK"
C2="$(adrun AD22)"; C2R=$?; echo "$C2" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD22-check.sql >"$S"; CH2="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH2" | sed 's/^/   /'
if echo "$CH2" | grep -q '|f$' || echo "$CH2" | grep -qi error || echo "$C2" | grep -qi "error"; then echo "WARN: AD22 did not install cleanly: the Customers and Plans card will say Data unavailable (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD22 census installed and CHECKed"; fi
echo "== CP 3c/7 database: AD23.sql (deliverability for the Deliverability card) + selftest + CHECK"
C3="$(adrun AD23)"; echo "$C3" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD23-check.sql >"$S"; CH3="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH3" | sed 's/^/   /'
if echo "$CH3" | grep -q '|f$' || echo "$CH3" | grep -qi error || echo "$C3" | grep -qi "error"; then echo "WARN: AD23 did not install cleanly: the Deliverability card will say Data unavailable (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD23 deliverability installed and CHECKed"; fi
echo "== CP 3d/7 database: AD24.sql (six packages, No plan yet, plan detail for the Customers card) + selftest + CHECK"
C4="$(adrun AD24)"; echo "$C4" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD24-check.sql >"$S"; CH4="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH4" | sed 's/^/   /'
if echo "$CH4" | grep -q '|f$' || echo "$CH4" | grep -qi error || echo "$C4" | grep -qi "error"; then echo "WARN: AD24 did not install cleanly: the Customers card will say Data unavailable (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD24 customers census installed and CHECKed"; fi
echo "== CP 3e/7 database: AD25.sql (B13 Z4a: customer consent inbox + hash-chained ledger, the Control Plane can push/cancel/poll but never decide) + selftest + CHECK"
C5="$(adrun AD25)"; echo "$C5" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD25-check.sql >"$S"; CH5="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH5" | sed 's/^/   /'
if echo "$CH5" | grep -q '|f$' || echo "$CH5" | grep -qi error || echo "$C5" | grep -qi "error"; then echo "WARN: AD25 did not install cleanly: customer consent stays closed (requests cannot be approved) until it is fixed; the rest of the install continues"; else echo "OK: AD25 consent inbox installed and CHECKed"; fi
echo "== CP 3e2/7 database: AD82.sql (Hub M5 Managed Move-In card: counts only over the Move-In tables, the E251 steps and the E253 chain) + selftest + CHECK"
C82="$(show admin-desk/sql/AD82.sql >/dev/null 2>&1 && adrun AD82 || echo "ERROR: AD82.sql is missing on origin/main")"; echo "$C82" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD82-check.sql >"$S"; CH82="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH82" | sed 's/^/   /'
if echo "$CH82" | grep -q '|f$' || echo "$CH82" | grep -qi error || echo "$C82" | grep -qi "error"; then echo "WARN: AD82 did not install cleanly: the Managed Move-In card will say Data unavailable (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD82 Managed Move-In census installed and CHECKed"; fi
echo "== CP 3e3/7 database: AD84.sql (K11.1 ATT-51: the Hub sees the automatic attachment key copy of E281, counts and states only) + selftest + CHECK"
C84="$(adrun AD84)"; echo "$C84" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD84-check.sql >"$S"; CH84="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH84" | sed 's/^/   /'
if echo "$CH84" | grep -q '|f$' || echo "$CH84" | grep -qi error || echo "$C84" | grep -qi "error"; then echo "WARN: AD84 did not install cleanly (E281 must run first through the awam SQL line): the Hub key-copy door stays closed; the rest of the install continues"; else echo "OK: AD84 key-copy door installed and CHECKed"; fi
echo "== CP 3e4/7 database: AD85.sql (K11.1 LV-13: the one answer of the Hub key copy card with its growth proof, benchmark and footer match) + selftest + CHECK"
C85="$(adrun AD85)"; echo "$C85" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD85-check.sql >"$S"; CH85="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH85" | sed 's/^/   /'
if echo "$CH85" | grep -q '|f$' || echo "$CH85" | grep -qi error || echo "$C85" | grep -qi "error"; then echo "WARN: AD85 did not install cleanly: the key copy card will say Data unavailable (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD85 key-copy card installed and CHECKed"; fi
echo "== CP 3e5/7 database: AD86.sql (K11.1: the server and the backup storage made bigger are accepted by themselves, a swap is held) + selftest + CHECK"
C86="$(adrun AD86)"; echo "$C86" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD86-check.sql >"$S"; CH86="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH86" | sed 's/^/   /'
if echo "$CH86" | grep -q '|f$' || echo "$CH86" | grep -qi error || echo "$C86" | grep -qi "error"; then echo "WARN: AD86 did not install cleanly: a rescale is not accepted by itself until it is fixed; the rest of the install continues"; else echo "OK: AD86 rescale rule installed and CHECKed"; fi
echo "== CP 3e6/7 database: AD87.sql (K11.3.C: the 24 customer doors that ran on the old server, closed list, no money, chained record) + selftest + CHECK"
C87="$(adrun AD87)"; echo "$C87" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD87-check.sql >"$S"; CH87="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH87" | sed 's/^/   /'
if echo "$CH87" | grep -q '|f$' || echo "$CH87" | grep -qi error || echo "$C87" | grep -qi "error"; then echo "WARN: AD87 did not install cleanly: the customer doors of the Hub stay closed (fail-closed) until it is fixed; the rest of the install continues"; else echo "OK: AD87 customer doors installed and CHECKed"; fi
echo "== CP 3f/7 database: AD26.sql (B13 T1: tenant registry check + versioned domain ownership + first history fill) + selftest + CHECK"
C6="$(adrun AD26)"; echo "$C6" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD26-check.sql >"$S"; CH6="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH6" | sed 's/^/   /'
if echo "$CH6" | grep -q '|f$' || echo "$CH6" | grep -qi error || echo "$C6" | grep -qi "error"; then echo "WARN: AD26 did not install cleanly: tenant binding stays closed (no consent request can be bound to a tenant) until it is fixed; the rest of the install continues"; else echo "OK: AD26 tenant registry + domain ownership installed and CHECKed"; fi
PW="$(openssl rand -hex 24)"
URL="$(ADMIN_URL="$ADMIN" CPW="$PW" python3 - <<'P'
import os,urllib.parse as u
a=u.urlsplit(os.environ["ADMIN_URL"]); user=u.unquote(a.username or "postgres")
nu="cp_lookup"+("."+user.split(".",1)[1] if "." in user else "")
host=a.hostname+(":"+str(a.port) if a.port else ""); q=dict(u.parse_qsl(a.query)); q.setdefault("sslmode","require")
print(u.urlunsplit((a.scheme,nu+":"+os.environ["CPW"]+"@"+host,a.path,u.urlencode(q),"")))
P
)" || { echo "FAIL: cp_lookup url"; exit 4; }
printf "alter role cp_lookup login password :'pw';\n" | psqla -v pw="$PW" 2>&1 | tail -2; [ "${PIPESTATUS[1]}" = 0 ] || { echo "FAIL: ALTER ROLE cp_lookup"; exit 4; }; unset PW
echo "== CP 3g/7 database: AD31.sql (B13 T3a: cp.resolve_sender, sender to tenant verdict) + selftest + CHECK"
C7="$(adrun AD31)"; echo "$C7" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD31-check.sql >"$S"; CH7="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH7" | sed 's/^/   /'
if echo "$CH7" | grep -q '|f$' || echo "$CH7" | grep -qi error || echo "$C7" | grep -qi "error"; then echo "WARN: AD31 did not install cleanly: the sender verdict stays closed (every sender is unknown) until it is fixed; the rest of the install continues"; else echo "OK: AD31 sender-to-tenant verdict installed and CHECKed"; fi
echo "== CP 3h/7 database: AD41.sql (B13 Z4c-1: one-time step-up challenge bound to the request; the customer decides only through the bound doors) + selftest + CHECK (runs AFTER AD25, which is re-run on every install)"
C8="$(adrun AD41)"; echo "$C8" | sed 's/^/   /'
S="$(mktemp)"; show admin-desk/sql/checks/AD41-check.sql >"$S"; CH8="$(psqla -f "$S" 2>&1)"; rm -f "$S"; echo "$CH8" | sed 's/^/   /'
if echo "$CH8" | grep -q '|f$' || echo "$CH8" | grep -qi error || echo "$C8" | grep -qi "error"; then echo "WARN: AD41 did not install cleanly: the customer step-up stays closed until it is fixed; the rest of the install continues"; else echo "OK: AD41 customer step-up challenge installed and CHECKed"; fi
# Z4c-2 (his 29 Nov 2026 20:20): the customer door of the Control Plane connects with its OWN login role cp_customer_door, a member of cp_consent_customer only (it can issue, decide_bound, revoke_bound, inbox and audit, nothing else). Its URL is stored root-only and never printed. The door stays OFF until this file AND the relay public key exist.
if echo "$CH8" | grep -q '|f$' || echo "$CH8" | grep -qi error; then echo "WARN: AD41 not clean: the customer door login is NOT created"
else
PW2="$(openssl rand -hex 24)"
printf "do \$\$ begin if not exists (select 1 from pg_roles where rolname='cp_customer_door') then create role cp_customer_door login nosuperuser nocreatedb nocreaterole noinherit; end if; end \$\$;\nalter role cp_customer_door login inherit password :'pw';\ngrant cp_consent_customer to cp_customer_door;\n" | psqla -v pw="$PW2" 2>&1 | tail -2; [ "${PIPESTATUS[1]}" = 0 ] || { echo "FAIL: customer door login role"; exit 4; }
URL2="$(ADMIN_URL="$ADMIN" CPW="$PW2" python3 - <<'P2'
import os,urllib.parse as u
a=u.urlsplit(os.environ["ADMIN_URL"]); user=u.unquote(a.username or "postgres")
nu="cp_customer_door"+("."+user.split(".",1)[1] if "." in user else "")
host=a.hostname+(":"+str(a.port) if a.port else ""); q=dict(u.parse_qsl(a.query)); q.setdefault("sslmode","require")
print(u.urlunsplit((a.scheme,nu+":"+os.environ["CPW"]+"@"+host,a.path,u.urlencode(q),"")))
P2
)" || { echo "FAIL: customer door url"; exit 4; }
unset PW2; mkdir -p -m 700 "$ETC"; ( umask 077; printf %s "$URL2" >"$ETC/db-customer.url" ); unset URL2; chmod 600 "$ETC/db-customer.url"; echo "   customer door login stored root-only (never printed)"
fi
mkdir -p -m 700 "$ETC"; ( umask 077; printf %s "$URL" >"$ETC/db.url" ); unset URL; chmod 600 "$ETC/db.url"; echo "   read-only login URL stored root-only (never printed)"
echo "== AWAM SQL PROOFS"
show(){ git -C "$REPO" show "origin/main:$1"; }
# 9b (his 23 Nov 2026 07:12: a step that is installed must be PROVEN in the last lines, never hidden above them): the census function of the Control Plane (AD22, Customers and Plans) is checked LAST, read-only.
ADMINU="$( . /etc/anexomail/sync.env 2>/dev/null; printf %s "${WORKING_URL:-}" )"
AD22="$(show admin-desk/sql/checks/AD22-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
CPT="$(printf '%s\n' "$AD22" | grep -c '|t$')"; CPF="$(printf '%s\n' "$AD22" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$CPT" -ge 8 ] && [ "$CPF" = 0 ]; then echo "   PROOF census (AD22): cp.census is in the awam database, CHECK $CPT of $CPT true"; else echo "   PROOF census (AD22): NOT PROVEN (true $CPT, false $CPF): the Customers and Plans card will say Data unavailable until this is fixed"; fi
AD24="$(show admin-desk/sql/checks/AD24-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD24T="$(printf '%s\n' "$AD24" | grep -c '|t$')"; AD24F="$(printf '%s\n' "$AD24" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD24T" -ge 6 ] && [ "$AD24F" = 0 ]; then echo "   PROOF customers plans (AD24): six packages + No plan yet + per-plan detail are in the awam database, CHECK $AD24T of $AD24T true"; else echo "   PROOF customers plans (AD24): NOT PROVEN (true $AD24T, false $AD24F): the Customers card will say Data unavailable until this is fixed"; fi
AD31="$(show admin-desk/sql/checks/AD31-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD31T="$(printf '%s\n' "$AD31" | grep -c '|t$')"; AD31F="$(printf '%s\n' "$AD31" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD31T" -ge 8 ] && [ "$AD31F" = 0 ]; then echo "   PROOF sender verdict (AD31): cp.resolve_sender is in the awam database, CHECK $AD31T of $AD31T true"; else echo "   PROOF sender verdict (AD31): NOT PROVEN (true $AD31T, false $AD31F): every sender stays unknown until this is fixed"; fi
AD23="$(show admin-desk/sql/checks/AD23-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD23T="$(printf '%s\n' "$AD23" | grep -c '|t$')"; AD23F="$(printf '%s\n' "$AD23" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD23T" -ge 9 ] && [ "$AD23F" = 0 ]; then echo "   PROOF deliverability (AD23): cp.deliverability is in the awam database, CHECK $AD23T of $AD23T true"; else echo "   PROOF deliverability (AD23): NOT PROVEN (true $AD23T, false $AD23F): the Deliverability card will say Data unavailable until this is fixed"; fi
AD82="$(show admin-desk/sql/checks/AD82-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD82T="$(printf '%s\n' "$AD82" | grep -c '|t$')"; AD82F="$(printf '%s\n' "$AD82" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD82T" -ge 12 ] && [ "$AD82F" = 0 ]; then echo "   PROOF Managed Move-In (AD82): cp.movein is in the awam database, CHECK $AD82T of $AD82T true"; else echo "   PROOF Managed Move-In (AD82): NOT PROVEN (true $AD82T, false $AD82F): the Managed Move-In card will say Data unavailable until this is fixed"; fi
# 25 Dec 2026 K11.1 ATT-51 (his 21:20 word): the AD84 key-copy door is proven HERE in the last lines too (before, its OK line printed above the 25 lines he sees)
AD84C="$(show admin-desk/sql/checks/AD84-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD84T="$(printf '%s\n' "$AD84C" | grep -c '|t$')"; AD84F="$(printf '%s\n' "$AD84C" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD84T" -ge 18 ] && [ "$AD84F" = 0 ]; then echo "   PROOF key copy door (AD84): cp.attach_vault is in the awam database, CHECK $AD84T of $AD84T true"; else echo "   PROOF key copy door (AD84): NOT PROVEN (true $AD84T, false $AD84F): the Hub key-copy card will say Data unavailable until this is fixed"; printf '%s\n' "$AD84C" | grep '|f$' | head -3 | sed 's/^/      /'; fi
# 26 Dec 2026 K11.1 LV-13: the AD85 card answer is proven here too
AD85C="$(show admin-desk/sql/checks/AD85-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD85T="$(printf '%s\n' "$AD85C" | grep -c '|t$')"; AD85F="$(printf '%s\n' "$AD85C" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD85T" -ge 20 ] && [ "$AD85F" = 0 ]; then echo "   PROOF key copy card (AD85): cp.key_copy_card is in the awam database, CHECK $AD85T of $AD85T true"; else echo "   PROOF key copy card (AD85): NOT PROVEN (true $AD85T, false $AD85F): the Hub key-copy card will say Data unavailable until this is fixed"; printf '%s\n' "$AD85C" | grep '|f$' | head -3 | sed 's/^/      /'; fi
# 26 Dec 2026 K11.1 (his 02:30 word): the AD86 rescale rule is proven here too
AD86C="$(show admin-desk/sql/checks/AD86-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD86T="$(printf '%s\n' "$AD86C" | grep -c '|t$')"; AD86F="$(printf '%s\n' "$AD86C" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD86T" -ge 19 ] && [ "$AD86F" = 0 ]; then echo "   PROOF rescale rule (AD86): a bigger server or backup storage is accepted by itself, a swap is held, CHECK $AD86T of $AD86T true"; else echo "   PROOF rescale rule (AD86): NOT PROVEN (true $AD86T, false $AD86F)"; printf '%s\n' "$AD86C" | grep '|f$' | head -3 | sed 's/^/      /'; fi
# 28 Dec 2026 K11.3.C (his 08:29 word): the AD87 customer doors are proven here too
AD87C="$(show admin-desk/sql/checks/AD87-check.sql | env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${ADMINU:-postgres://none}" -X -q -At -f - 2>&1)"
AD87T="$(printf '%s\n' "$AD87C" | grep -c '|t$')"; AD87F="$(printf '%s\n' "$AD87C" | grep -c '|f$')"
if [ -n "$ADMINU" ] && [ "$AD87T" -ge 12 ] && [ "$AD87F" = 0 ]; then echo "   PROOF customer doors (AD87): 24 doors on the Hub, no amounts, CHECK $AD87T of $AD87T true"; else echo "   PROOF customer doors (AD87): NOT PROVEN (true $AD87T, false $AD87F)"; printf '%s\n' "$AD87C" | grep '|f$' | head -3 | sed 's/^/      /'; fi
