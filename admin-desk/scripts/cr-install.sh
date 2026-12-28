#!/usr/bin/env bash
# ANEXOMAIL CUSTOMER RELAY installer CR-INSTALL (B13 Z4c-4, 29 Nov 2026). Called by desk-install.sh right after cp-install.sh (his rule: ONE web command, nothing typed, no secret printed).
# Own user anexomail-cr, own dir /opt/anexomail-customer-relay, own unit, own Ed25519 seed (root-only). Loopback TCP 4420 only. It does NOT touch founder, awam, Caddy or ufw. The Caddy route for /api/consent/* is a separate step that needs his fresh ss paste (port red line + Caddy law).
# It gives the Control Plane the relay PUBLIC key (/etc/anexomail-controlplane/customer.pub) and turns the Control Plane customer door ON (CP_CUSTOMER_DB_URL + CP_CUSTOMER_PUBKEY in cp.env). Door off again = delete customer.pub and rerun cp-install.sh.
set -u
REPO="${REPO:-/opt/anexomail-web}"; ROOT=/opt/anexomail-customer-relay; SVC=anexomail-customer-relay; ETC=/etc/anexomail-customer-relay; CPETC=/etc/anexomail-controlplane; CPSVC=anexomail-controlplane
LISTEN=127.0.0.1:4420; export CARGO_TARGET_DIR="$ROOT/target"
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
for t in cargo openssl python3 curl ss; do command -v $t >/dev/null 2>&1 || { echo "FAIL: $t not found"; exit 2; }; done
git -C "$REPO" fetch -q origin main || { echo "FAIL: fetch"; exit 2; }
show() { git -C "$REPO" show "origin/main:$1"; }
echo "== CR 1/6 port red line (read-only)"
HOLD="$(ss -ltnp 2>/dev/null | awk '$4 ~ /:4420$/')"; OWN="$(systemctl show -p MainPID --value $SVC 2>/dev/null)"
if [ -n "$HOLD" ] && { [ -z "$OWN" ] || [ "$OWN" = 0 ] || ! echo "$HOLD" | grep -q "pid=$OWN,"; }; then echo "FAIL: TCP 4420 is held by something else, nothing changed:"; echo "$HOLD" | sed 's/^/     /'; exit 2; fi
[ -n "$HOLD" ] && echo "   TCP 4420: held by the relay itself (rerun)" || echo "   TCP 4420: free"
[ -s "$CPETC/cert.pem" ] && [ -s "$CPETC/db-customer.url" ] || { echo "FAIL: the Control Plane certificate or the customer door login is missing: run the SQL command first, then this web command"; exit 4; }
echo "== CR 2/6 source (server/customer-relay + the read-only passkey core from origin/main) + build"
mkdir -p "$ROOT/src/server/customer-relay/src" "$ROOT/src/server/rust"
show server/customer-relay/Cargo.toml >"$ROOT/src/server/customer-relay/Cargo.toml"; show server/customer-relay/Cargo.lock >"$ROOT/src/server/customer-relay/Cargo.lock" 2>/dev/null
rm -f "$ROOT"/src/server/customer-relay/src/*.rs
for f in $(git -C "$REPO" ls-tree --name-only origin/main server/customer-relay/src/ | grep '\.rs$'); do show "$f" >"$ROOT/src/server/customer-relay/src/$(basename "$f")"; done
show server/rust/passkey_core.rs >"$ROOT/src/server/rust/passkey_core.rs"
echo "   rust files: $(ls "$ROOT"/src/server/customer-relay/src/*.rs | wc -l)"
NEW="$ROOT/target/release/anexomail-customer-relay"
RSRC="$(cd "$ROOT/src" && find server/customer-relay/src server/customer-relay/Cargo.toml server/customer-relay/Cargo.lock server/rust/passkey_core.rs -type f 2>/dev/null | LC_ALL=C sort | while IFS= read -r f; do printf '== %s\n' "$f"; cat "$f"; done | sha256sum | cut -d' ' -f1)"
# SPEED (his 28 Dec 2026 10:25 word "YEH MUJHE UNDER 3MINS MAIN COMPILE HO JAYE ... YEH HAMESHA KE LIYE FIX KERO"): the same method as desk-install.sh: the release build runs ONLY when the Rust inputs (every file name and content) differ from the last GOOD build; never skipped when the binary or the stamp is missing
if [ -x "$NEW" ] && [ -f "$ROOT/.last-good-rust" ] && [ "$(cat "$ROOT/.last-good-rust")" = "$RSRC" ]; then echo "   Rust unchanged since the last good build: build skipped (binary kept)"
else T0=$(date +%s); rm -f "$NEW"; (cd "$ROOT/src/server/customer-relay" && nice cargo build --release >"$ROOT/build.log" 2>&1); [ -x "$NEW" ] && { printf %s "$RSRC" >"$ROOT/.last-good-rust"; echo "   build took $(( $(date +%s) - T0 )) s"; }; fi
if [ ! -x "$NEW" ]; then echo "FAIL: build (nothing installed)"; grep -E "^error" -A6 "$ROOT/build.log" | head -20; exit 3; fi
echo "== CR 3/6 user, key, config"
id anexomail-cr >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin anexomail-cr
mkdir -p -m 700 "$ETC"; chown root:root "$ETC"
[ -s "$ETC/seed" ] && echo "   own signing key: kept" || { ( umask 077; head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' >"$ETC/seed" ); echo "   own signing key: created (root-only, never printed)"; }
chmod 600 "$ETC/seed"
envv(){ for f in /opt/anexomail/.env /etc/anexomail/sync.env; do [ -r "$f" ] && grep -m1 -E "^$1=" "$f" | cut -d= -f2- | sed -e "s/^[\"']//" -e "s/[\"']$//"; done | head -1; }
SBURL="$(envv SUPABASE4_URL)"; [ -n "$SBURL" ] || SBURL="$(envv SUPABASE_URL)"; SBKEY="$(envv SUPABASE4_SERVICE_ROLE_KEY)"; [ -n "$SBKEY" ] || SBKEY="$(envv SUPABASE_SERVICE_ROLE_KEY)"
[ -n "$SBURL" ] && [ -n "$SBKEY" ] || { echo "FAIL: SUPABASE4_URL / SUPABASE4_SERVICE_ROLE_KEY not found in /opt/anexomail/.env"; exit 5; }
APPURL="$(envv APP_URL)"; [ -n "$APPURL" ] || APPURL=https://anexomail.com
( umask 077; printf 'RELAY_LISTEN=%s\nSUPABASE4_URL=%s\nSUPABASE4_SERVICE_ROLE_KEY=%s\nAPP_URL=%s\nCP_ADDR=127.0.0.1:4410\nCP_SNI=controlplane.internal\n' "$LISTEN" "${SBURL%/}" "$SBKEY" "$APPURL" >"$ETC/relay.env" ); unset SBKEY; chmod 600 "$ETC/relay.env"
echo "   config written root-only (secrets never printed)"
echo "== CR 4/6 binary + unit"
[ -f "$ROOT/anexomail-customer-relay" ] && cp "$ROOT/anexomail-customer-relay" "$ROOT/anexomail-customer-relay.bak.$(date +%s)"
install -m 755 "$NEW" "$ROOT/anexomail-customer-relay.new" && mv -f "$ROOT/anexomail-customer-relay.new" "$ROOT/anexomail-customer-relay"
cat >/etc/systemd/system/$SVC.service <<U
[Unit]
Description=Anexomail customer relay (own process, loopback TCP 4420; browser -> session + passkey -> Control Plane customer door over HTTP/3)
After=network.target $CPSVC.service
[Service]
User=anexomail-cr
ExecStart=$ROOT/anexomail-customer-relay
EnvironmentFile=$ETC/relay.env
LoadCredential=seed:$ETC/seed
LoadCredential=cp-cert.pem:$CPETC/cert.pem
Environment=RELAY_SEED_FILE=%d/seed
Environment=CP_CERT=%d/cp-cert.pem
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
RPUB="$(RELAY_SEED_FILE=$ETC/seed "$ROOT/anexomail-customer-relay" --print-pub)"; [ ${#RPUB} = 64 ] || { echo "FAIL: relay public key"; exit 5; }
echo "== CR 5/6 start relay + turn the Control Plane customer door ON"
systemctl daemon-reload && systemctl enable $SVC >/dev/null 2>&1; systemctl restart $SVC; sleep 2
if ! systemctl is-active --quiet $SVC; then echo "FAIL: the relay did not start (the customer door stays OFF). Journal:"; journalctl -u $SVC --since '-30s' --no-pager | tail -6 | sed 's/^/     /'; exit 6; fi
( umask 077; printf %s "$RPUB" >"$CPETC/customer.pub" ); chmod 600 "$CPETC/customer.pub"
python3 - "$CPETC" <<'P'
import sys,os
etc=sys.argv[1]; p=etc+"/cp.env"; keep=[l for l in open(p).read().splitlines() if not l.startswith(("CP_CUSTOMER_DB_URL=","CP_CUSTOMER_PUBKEY="))]
keep.append("CP_CUSTOMER_DB_URL="+open(etc+"/db-customer.url").read().strip()); keep.append("CP_CUSTOMER_PUBKEY="+open(etc+"/customer.pub").read().strip())
old=os.umask(0o077); open(p,"w").write("\n".join(keep)+"\n"); os.umask(old); os.chmod(p,0o600)
P
systemctl restart $CPSVC; sleep 2
systemctl is-active --quiet $CPSVC || { echo "FAIL: the Control Plane did not come back after turning the customer door on. Journal:"; journalctl -u $CPSVC --since '-30s' --no-pager | tail -6 | sed 's/^/     /'; exit 6; }
echo "   Control Plane customer door: ON (login + relay public key present)"
echo "== CR 6/6 proof"
R="$(curl -s -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:4420/api/consent/inbox -H 'content-type: application/json' -d '{}')"
if [ "$R" = 401 ]; then echo "OK: relay answers on 127.0.0.1:4420 and refuses a call with no session (401); customer door ON. Caddy route for /api/consent/* is the next step (his ss paste)."; else echo "FAIL: relay proof (expected 401 without a session, got $R)"; journalctl -u $SVC --since '-30s' --no-pager | tail -4 | sed 's/^/     /'; exit 7; fi
