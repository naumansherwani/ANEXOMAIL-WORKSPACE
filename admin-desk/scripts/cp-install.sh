#!/usr/bin/env bash
# ANEXOMAIL CONTROL PLANE installer CP-INSTALL (D5a-3b, 22 Nov 2026). Called by desk-install.sh as its last step (his rule: ONE install command, nothing typed, no secret printed).
# Own user anexomail-cp, own dir /opt/anexomail-controlplane, own unit, own key, own certificate, own read-only database role cp_lookup (EXECUTE on cp.lookup only). Loopback UDP 4410 (HTTP/3 only).
# Does NOT touch: founder, awam, Caddy, ufw. PORT RED LINE: it reads the live listeners first and refuses (changing nothing) if UDP 4410 is held by anything else.
. <(git -C "${REPO:-/opt/anexomail-web}" show origin/main:admin-desk/scripts/hub-host.sh); : "${HUBH:?hub-host.sh not loaded}"   # MIG-1: the ONE place for the Hub host name
set -u
REPO="${REPO:-/opt/anexomail-web}"; ROOT=/opt/anexomail-controlplane; SVC=anexomail-controlplane; ETC=/etc/anexomail-controlplane; DESKSVC=anexomail-desk; DESKROOT=/opt/anexomail-desk
LISTEN=127.0.0.1:4410; HOST=controlplane.internal; export CARGO_TARGET_DIR="$ROOT/target"
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
for t in cargo psql openssl python3 curl; do command -v $t >/dev/null 2>&1 || { echo "FAIL: $t not found"; exit 2; }; done
git -C "$REPO" fetch -q origin main || { echo "FAIL: fetch"; exit 2; }
show() { git -C "$REPO" show "origin/main:$1"; }
echo "== CP 1/7 port red line (read-only)"
HOLD="$(ss -ulnp 2>/dev/null | awk '$4 ~ /:4410$/')"
OWN="$(systemctl show -p MainPID --value anexomail-controlplane 2>/dev/null)"   # ss shows the process name cut to 15 letters (anexomail-contr), so the owner is proven by the unit's own PID
own_ok(){ [ -n "$OWN" ] && [ "$OWN" != 0 ] && echo "$1" | grep -q "pid=$OWN,"; }
if [ -n "$HOLD" ] && ! own_ok "$HOLD"; then echo "FAIL: UDP 4410 is held by something else, nothing changed:"; echo "$HOLD" | sed 's/^/     /'; exit 2; fi
if [ -n "$HOLD" ]; then echo "   UDP 4410: held by the Control Plane itself (rerun)"; else echo "   UDP 4410: free"; fi
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env not readable"; exit 2; }
ADMIN="$( . /etc/anexomail/sync.env 2>/dev/null; printf %s "${WORKING_URL:-}" )"; [ -n "$ADMIN" ] || { echo "FAIL: no WORKING_URL in sync.env"; exit 2; }
psqla() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$ADMIN" -X -q -At -v ON_ERROR_STOP=1 "$@"; }
echo "== CP 2/7 source (control-plane/ from origin/main) + build"
mkdir -p "$ROOT/src/src" "$ROOT/src/contract"; show control-plane/Cargo.toml >"$ROOT/src/Cargo.toml"; show control-plane/Cargo.lock >"$ROOT/src/Cargo.lock" 2>/dev/null
rm -f "$ROOT"/src/src/*.rs "$ROOT"/src/contract/*.json
for f in $(git -C "$REPO" ls-tree --name-only origin/main control-plane/src/ | grep '\.rs$'); do show "$f" >"$ROOT/src/src/$(basename "$f")"; done
for f in $(git -C "$REPO" ls-tree --name-only origin/main control-plane/contract/ | grep '\.json$'); do show "$f" >"$ROOT/src/contract/$(basename "$f")"; done
echo "   rust files: $(ls "$ROOT"/src/src/*.rs | wc -l)"
NEW="$ROOT/target/release/anexomail-controlplane"
RSRC="$(cd "$ROOT/src" && find src contract Cargo.toml Cargo.lock -type f 2>/dev/null | LC_ALL=C sort | while IFS= read -r f; do printf '== %s\n' "$f"; cat "$f"; done | sha256sum | cut -d' ' -f1)"
# SPEED (his 28 Dec 2026 10:25 word "YEH MUJHE UNDER 3MINS MAIN COMPILE HO JAYE ... YEH HAMESHA KE LIYE FIX KERO"): the same method as desk-install.sh: the release build runs ONLY when the Rust inputs (every file name and content) differ from the last GOOD build; never skipped when the binary or the stamp is missing
if [ -x "$NEW" ] && [ -f "$ROOT/.last-good-rust" ] && [ "$(cat "$ROOT/.last-good-rust")" = "$RSRC" ]; then echo "   Rust unchanged since the last good build: build skipped (binary kept)"
else T0=$(date +%s); rm -f "$NEW"; (cd "$ROOT/src" && nice cargo build --release >"$ROOT/build.log" 2>&1); [ -x "$NEW" ] && { printf %s "$RSRC" >"$ROOT/.last-good-rust"; echo "   build took $(( $(date +%s) - T0 )) s"; }; fi
if [ ! -x "$NEW" ]; then echo "FAIL: build (nothing installed)"; grep -E "^error" -A6 "$ROOT/build.log" | head -20; exit 3; fi
[ -s "$ETC/db.url" ] || { echo "FAIL: the SQL step has not run yet: run the SQL command first (desk-sql-install.sh), then this web command"; exit 4; }
URL="$(cat "$ETC/db.url")"
echo "== CP 4/7 user, key, certificate"
id anexomail-cp >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin anexomail-cp
mkdir -p -m 700 "$ETC"; chown root:root "$ETC"
[ -s "$ETC/seed" ] && echo "   own signing key: kept" || { ( umask 077; head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' >"$ETC/seed" ); echo "   own signing key: created (root-only, never printed)"; }
if [ -s "$ETC/cert.pem" ] && [ -s "$ETC/key.pem" ] && openssl x509 -in "$ETC/cert.pem" -noout -checkend 2592000 >/dev/null 2>&1; then echo "   certificate: kept (more than 30 days left)"
else ( umask 077; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 825 -subj "/CN=$HOST" -addext "subjectAltName=DNS:$HOST,IP:127.0.0.1" -addext "basicConstraints=critical,CA:FALSE" -keyout "$ETC/key.pem" -out "$ETC/cert.pem" 2>/dev/null ) && echo "   certificate: created (ECDSA P-256, 825 days, name $HOST, loopback only)" || { echo "FAIL: certificate"; exit 5; }; fi
chmod 600 "$ETC"/seed "$ETC"/key.pem "$ETC"/cert.pem
DESKPUB="$(curl -s -H "Host: $HUBH" http://127.0.0.1:4400/desk/v1/key | python3 -c 'import sys,json;print(json.load(sys.stdin)["pub"])' 2>/dev/null)"
case "$DESKPUB" in [0-9a-f][0-9a-f]*) [ ${#DESKPUB} = 64 ] || DESKPUB="";; *) DESKPUB="";; esac
[ -n "$DESKPUB" ] || { echo "FAIL: could not read the Desk public key from 127.0.0.1:4400 (is the Desk up?)"; exit 5; }
( umask 077; printf 'CP_DB_URL=%s\nCP_DESK_PUBKEY=%s\nCP_LISTEN=%s\n' "$URL" "$DESKPUB" "$LISTEN" >"$ETC/cp.env" ); unset URL; chmod 600 "$ETC/cp.env"
# Z4c-2: the customer door turns on ONLY when both its login URL (SQL step) and the relay public key (relay installer) exist; otherwise it stays off and answers 503.
if [ -s "$ETC/db-customer.url" ] && [ -s "$ETC/customer.pub" ] && [ "$(wc -c <"$ETC/customer.pub")" -ge 64 ]; then ( umask 077; printf 'CP_CUSTOMER_DB_URL=%s\nCP_CUSTOMER_PUBKEY=%s\n' "$(cat "$ETC/db-customer.url")" "$(tr -d ' \n' <"$ETC/customer.pub")" >>"$ETC/cp.env" ); echo "   customer door: ON (login + relay key present)"; else echo "   customer door: OFF (needs the SQL login and the relay public key; the relay is not installed yet)"; fi
CA=""; [ -s /etc/anexomail-desk/db-ca.pem ] && CA="LoadCredential=db-ca.pem:/etc/anexomail-desk/db-ca.pem
Environment=CP_DB_CA=%d/db-ca.pem"
echo "== CP 5/7 binary + unit"
[ -f "$ROOT/anexomail-controlplane" ] && cp "$ROOT/anexomail-controlplane" "$ROOT/anexomail-controlplane.bak.$(date +%s)"
install -m 755 "$NEW" "$ROOT/anexomail-controlplane.new" && mv -f "$ROOT/anexomail-controlplane.new" "$ROOT/anexomail-controlplane"
cat >/etc/systemd/system/$SVC.service <<U
[Unit]
Description=Anexomail Control Plane (own process, loopback UDP 4410, HTTP/3 only)
After=network.target
[Service]
User=anexomail-cp
ExecStart=$ROOT/anexomail-controlplane
EnvironmentFile=$ETC/cp.env
LoadCredential=seed:$ETC/seed
LoadCredential=cert.pem:$ETC/cert.pem
LoadCredential=key.pem:$ETC/key.pem
Environment=CP_SEED_FILE=%d/seed
Environment=CP_CERT=%d/cert.pem
Environment=CP_KEY=%d/key.pem
$CA
Restart=on-failure
RestartSec=2
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
PrivateDevices=true
RestrictAddressFamilies=AF_INET AF_INET6
MemoryDenyWriteExecute=true
[Install]
WantedBy=multi-user.target
U
CPPUB="$(CP_SEED_FILE=$ETC/seed "$ROOT/anexomail-controlplane" --print-pubkey)"; [ ${#CPPUB} = 64 ] || { echo "FAIL: public key"; exit 5; }
echo "== CP 6/7 start + wire the Desk to it"
systemctl daemon-reload && systemctl enable $SVC >/dev/null 2>&1; systemctl restart $SVC; sleep 2
if ! systemctl is-active --quiet $SVC; then echo "FAIL: the Control Plane did not start; the Desk stays fail-closed (Data unavailable). Journal:"; journalctl -u $SVC --since '-30s' --no-pager | tail -6 | sed 's/^/     /'; exit 6; fi
echo "   $(journalctl -u $SVC --since '-20s' --no-pager | grep 'control plane ready' | tail -1 | sed 's/.*control plane ready/control plane ready/')"
echo "   listener:"; ss -ulnp | grep ':4410' | sed 's/^/     /'
mkdir -p /etc/systemd/system/$DESKSVC.service.d
printf '[Service]\nLoadCredential=cp-ca.pem:%s/cert.pem\nEnvironment=DESK_CONTROL_PLANE_ADDR=%s\nEnvironment=DESK_CONTROL_PLANE_HOST=%s\nEnvironment=DESK_CONTROL_PLANE_CA=%%d/cp-ca.pem\nEnvironment=DESK_CONTROL_PLANE_PUBKEY=%s\n' "$ETC" "$LISTEN" "$HOST" "$CPPUB" >/etc/systemd/system/$DESKSVC.service.d/cp.conf
systemctl daemon-reload; systemctl restart $DESKSVC; sleep 3
echo "== CP 7/7 end-to-end proof (Desk -> HTTP/3 -> Control Plane -> read-only database -> signed answer -> Desk verifies)"
ORG="$(psqla -c "select id from public.orgs order by created_at limit 1" 2>/dev/null)"
if [ -z "$ORG" ]; then echo "   note: no company row to look up; end-to-end proof skipped (the Control Plane is up)"; exit 0; fi
# 9 Dec 2026 fix (his 00:26 order, Control Plane answered 'database unavailable (db error)' right after a SQL install): the SQL install sets a NEW password for the read-only login cp_lookup and a pooled database may need a short time to accept it.
# So BEFORE the end-to-end proof the installer logs in as cp_lookup with the stored URL and calls the SAME function the Control Plane calls; it waits up to 90 s and, if it still cannot, prints the database's own reason (the password is never printed) and stops with code 7.
CPURL="$(cat "$ETC/db.url" 2>/dev/null)"
cp_probe() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$CPURL" -X -q -At -v ON_ERROR_STOP=1 -c "select (cp.lookup('$ORG'::text) is not null)" 2>&1 | tr '\n\t' '  ' | sed -e 's#://[^ ]*#://<hidden>#g' | cut -c1-200 | sed -e 's/[[:space:]]*$//'; }
PRB=""; for N in 1 2 3 4 5 6 7 8 9; do PRB="$(cp_probe)"; case "$PRB" in t|f) break;; esac; [ "$N" -lt 9 ] && { echo "   cp_lookup login not ready yet ($PRB), waiting 10 s"; sleep 10; }; done
case "$PRB" in t|f) echo "   cp_lookup login + cp.lookup: answered by the database";; *) echo "FAIL: cp_lookup cannot call cp.lookup, the database says: $PRB"; unset CPURL; exit 7;; esac
unset CPURL
# B12 side fix (30 Nov 2026): a cold first connection to the database may be slow right after a restart: up to 3 tries, 5 s apart; a real failure still stops the install with code 7
for TRY in 1 2 3; do
  R="$(env DESK_SIGN_SEED_FILE=/etc/anexomail-desk/sign.seed DESK_CONTROL_PLANE_ADDR=$LISTEN DESK_CONTROL_PLANE_HOST=$HOST DESK_CONTROL_PLANE_CA=$ETC/cert.pem DESK_CONTROL_PLANE_PUBKEY=$CPPUB "$DESKROOT/anexomail-desk" lookup-selftest "$ORG" 2>&1 | tail -1)"
  case "$R" in "LOOKUP SELFTEST OK"*) break;; esac
  if [ "$TRY" -lt 3 ]; then echo "   try $TRY did not pass ($R), waiting 5 s"; sleep 5; fi
done
echo "   $R"
case "$R" in "LOOKUP SELFTEST OK"*) echo "OK: Control Plane live on UDP 4410; the Desk can now ask it (D5a-3b)";; *) echo "FAIL: end-to-end proof did not pass (paste these lines); the Desk stays fail-closed"; exit 7;; esac
R2="$(env DESK_SIGN_SEED_FILE=/etc/anexomail-desk/sign.seed DESK_CONTROL_PLANE_ADDR=$LISTEN DESK_CONTROL_PLANE_HOST=$HOST DESK_CONTROL_PLANE_CA=$ETC/cert.pem DESK_CONTROL_PLANE_PUBKEY=$CPPUB "$DESKROOT/anexomail-desk" resolve-selftest 2>&1 | tail -1)"
echo "   $R2"
case "$R2" in "RESOLVE SELFTEST OK"*) echo "OK: sender-resolve door live over HTTP/3 (B13 T3b: signed request with its path, signed verdict, replay refused)";; *) echo "WARN: the sender-resolve proof did not pass (paste these lines); every sender stays unresolved (fail closed)";; esac
R3="$(env DESK_SIGN_SEED_FILE=/etc/anexomail-desk/sign.seed DESK_CONTROL_PLANE_ADDR=$LISTEN DESK_CONTROL_PLANE_HOST=$HOST DESK_CONTROL_PLANE_CA=$ETC/cert.pem DESK_CONTROL_PLANE_PUBKEY=$CPPUB "$DESKROOT/anexomail-desk" tenant-selftest 2>&1 | tail -1)"
echo "   $R3"
case "$R3" in "TENANT SELFTEST OK"*) echo "OK: tenant-exists door live over HTTP/3 (B13 T4e: signed request with its path, signed answer {exists, name}, replay refused)";; *) echo "WARN: the tenant-exists proof did not pass (paste these lines); a manual company proposal stays closed (fail closed)";; esac
