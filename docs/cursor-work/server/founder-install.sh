#!/usr/bin/env bash
# ANEXOMAIL FOUNDER — anexomail-founder (Rust, Rule 61/62/63) SAFE install: alag Linux user + alag systemd service, localhost-only :3210.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/founder-install.sh)
# Kya karta hai (anexomail-rust :3200, Brain, web, Caddy, .env ko HAATH NAHI):
#   1. origin/main se server/founder (+ server/rust/jwt_core.rs) ko /opt/anexomail-founder/src mein; cargo test (fail => ruk jao).
#   2. cargo build --release; purani binary ka backup; naya binary; 
#   3. user `anexomail-founder` (no shell); /etc/anexomail/founder.env (mode 600): SUPABASE4_* anexomail-rust ki .env se, FOUNDER_HMAC_KEY pehli baar random (dobara nahi badalta).
#   4. systemd unit (ProtectSystem=strict, NoNewPrivileges, PrivateTmp, seccomp-lite) -> start -> /healthz + /founder/v1/me bina token = 401 saboot.
#   Fail => purani binary wapas. Caddy/host ABHI nahi (F1a mein alag, pehle saboot).
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; ROOT=/opt/anexomail-founder; export CARGO_TARGET_DIR="$ROOT/target"; RUST_ENV="${RUST_ENV:-/opt/anexomail-rust/.env}"
SVC=anexomail-founder; ENVF=/etc/anexomail/founder.env; STAMP="$(date +%s)"
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo nahi mila"; exit 2; }
[ "$(id -u)" -eq 0 ] || { echo "FAIL: root chahiye"; exit 2; }
show() { git -C "$REPO" show "origin/main:$1"; }
mkdir -p "$ROOT/src/src" "$ROOT/web" /etc/anexomail
# har src/*.rs repo se khud (nayi file chhoot nahi sakti: ftoken.rs wali galti dobara nahi)
FILES="Cargo.toml Cargo.lock build.rs $(git -C "$REPO" ls-tree --name-only origin/main server/founder/src/ | sed "s#^server/founder/##" | grep -E "\.rs$" | tr "\n" " ")"
for f in $FILES; do show "server/founder/$f" >"$ROOT/src/$f" || { echo "FAIL: repo mein server/founder/$f nahi"; exit 2; }; done
# jwt_core ko main.rs `../../rust/jwt_core.rs` se leta hai
mkdir -p "$ROOT/rust" && show server/rust/jwt_core.rs >"$ROOT/rust/jwt_core.rs" || { echo "FAIL: jwt_core.rs nahi"; exit 2; }
# merkle_core.rs (ledger.rs `../../rust/merkle_core.rs`): wahi ek file jo browser kernel bhi leta hai (step 5)
show server/rust/merkle_core.rs >"$ROOT/rust/merkle_core.rs" || { echo "FAIL: merkle_core.rs nahi"; exit 2; }
# G5a: ledger.rs test include_str!("../../rust/consistency_vectors.json") (820 Python-reference cases)
show server/rust/consistency_vectors.json >"$ROOT/rust/consistency_vectors.json" || { echo "FAIL: consistency_vectors.json nahi"; exit 2; }
show server/rust/checkpoint_core.rs >"$ROOT/rust/checkpoint_core.rs" || { echo "FAIL: checkpoint_core.rs nahi"; exit 2; }
show server/rust/g5b_vectors.json >"$ROOT/rust/g5b_vectors.json" || { echo "FAIL: g5b_vectors.json nahi"; exit 2; }
show server/rust/anchor_core.rs >"$ROOT/rust/anchor_core.rs" || { echo "FAIL: anchor_core.rs nahi"; exit 2; }
# J3: passkey.rs reads the shared, read-only WebAuthn byte rules (CBOR, COSE, authData) through `#[path]`
show server/rust/passkey_core.rs >"$ROOT/rust/passkey_core.rs" || { echo "FAIL: passkey_core.rs nahi"; exit 2; }
show server/rust/g5c_tsa_vectors.json >"$ROOT/rust/g5c_tsa_vectors.json" || { echo "FAIL: g5c_tsa_vectors.json nahi"; exit 2; }
# G5d part 2: portable.rs test include_str!("../../rust/g5d_bundle_vector.json") (a bundle made by the production SQL)
show server/rust/g5d_bundle_vector.json >"$ROOT/rust/g5d_bundle_vector.json" || { echo "FAIL: g5d_bundle_vector.json nahi"; exit 2; }
# QLIVE-c: stream_tier.rs test include_str!("../../rust/e187_tier_rows.sql") (the 7 package rows of E187; a repo-side test keeps it equal to the SQL)
show server/rust/e187_tier_rows.sql >"$ROOT/rust/e187_tier_rows.sql" || { echo "FAIL: e187_tier_rows.sql nahi"; exit 2; }
# main.rs ka path src/ se ../../rust/jwt_core.rs = $ROOT/rust/jwt_core.rs (src/src -> ../../ = src/..)
# SPEED (his 1 Dec 2026 01:5x word: the install got slow): the Rust tests + release build run ONLY when the Rust inputs differ from the last GOOD build (hash of every .rs/.toml/.lock/.json/.sql input); a screen-only change skips both and goes straight to the SPA. Never skipped when the binary or the stamp is missing.
RSRC="$(cd "$ROOT" && find src rust -type f \( -name '*.rs' -o -name 'Cargo.*' -o -name '*.json' -o -name '*.sql' \) -not -path '*/target/*' 2>/dev/null | sort | xargs cat 2>/dev/null | sha256sum | cut -d' ' -f1)"
NEW="$ROOT/target/release/anexomail-founder"
if [ -x "$NEW" ] && [ -f "$ROOT/.last-good-rust" ] && [ "$(cat "$ROOT/.last-good-rust")" = "$RSRC" ]; then
  echo "== 1/4 + 2/4 Rust unchanged since the last good build: tests and build skipped (binary $(basename "$NEW") kept, its build id stays that of the last Rust build)"
else
echo "== 1/4 tests"; TOK=0; for TRY in 1 2 3; do (cd "$ROOT/src" && cargo test --profile itest >/tmp/founder-test.$$ 2>&1); RC=$?; grep -E "test result|FAILED|^error|panicked" /tmp/founder-test.$$ | head -8; if [ $RC -eq 0 ]; then TOK=1; break; fi; echo "tests try $TRY failed (exit $RC), dobara"; sleep 2; done; [ $TOK -eq 1 ] || { echo "FAIL: tests 3 baar — kuch nahi badla"; exit 3; }; rm -f /tmp/founder-test.$$
echo "== 2/4 build"; export ANX_BUILD="$(git -C "$REPO" rev-parse --short origin/main)" ANX_BUILD_TIME="$(date -u +%Y-%m-%dT%H:%M:%SZ)"; (cd "$ROOT/src" && nice cargo build --release 2>&1 | tail -3) ; NEW="$ROOT/target/release/anexomail-founder"; [ -x "$NEW" ] || { echo "FAIL: build"; exit 3; }
  echo "$RSRC" >"$ROOT/.last-good-rust"
fi
[ -x "$ROOT/anexomail-founder" ] && cp "$ROOT/anexomail-founder" "$ROOT/anexomail-founder.bak.$STAMP"
echo "== 2b/4 SPA (founder-web/dist, sandbox mein bana; server par npm/Node NAHI)"
NEWWEB="$ROOT/web.new.$STAMP"; mkdir -p "$NEWWEB"
for f in $(git -C "$REPO" ls-tree -r --name-only origin/main founder-web/dist); do rel="${f#founder-web/dist/}"; mkdir -p "$NEWWEB/$(dirname "$rel")"; show "$f" >"$NEWWEB/$rel"; done
[ -f "$NEWWEB/index.html" ] || { echo "FAIL: founder-web/dist/index.html repo mein nahi"; exit 3; }
rm -rf "$ROOT/web.old"; [ -d "$ROOT/web" ] && mv "$ROOT/web" "$ROOT/web.old"; mv "$NEWWEB" "$ROOT/web"
echo "== 3/4 user + env"
# Supabase kunjiyan: pehle jo export hon, phir .env files (Rust/Brain/sync), phir chalte anexomail-rust ka pm2 env. Kahin nahi mile => ruk jao (kuch half nahi).
envv() { for n in "$@"; do
  [ -n "${!n:-}" ] && { printf '%s' "${!n}"; return; }
  for f in "$RUST_ENV" /opt/anexomail/.env /etc/anexomail/sync.env /etc/anexomail/*.env; do [ -r "$f" ] && { v="$(grep -m1 -E "^(export )?$n=" "$f" | cut -d= -f2- | sed -e "s/^[\"']//" -e "s/[\"']\$//")"; [ -n "$v" ] && { printf '%s' "$v"; return; }; }; done
  if command -v pm2 >/dev/null 2>&1; then v="$(pm2 env "$(pm2 id anexomail-rust 2>/dev/null | tr -dc '0-9' | head -c 4)" 2>/dev/null | grep -m1 -E "^$n:" | sed -e "s/^$n: *//")"; [ -n "$v" ] && { printf '%s' "$v"; return; }; fi
done; }
if [ ! -f "$ENVF" ]; then
  SBU="$(envv SUPABASE4_URL SUPABASE_URL)"; SBK="$(envv SUPABASE4_SERVICE_ROLE_KEY SUPABASE_SERVICE_ROLE_KEY)"
  if [ -z "$SBU" ] || [ -z "$SBK" ]; then
    echo "FAIL: Supabase URL/service key kahin nahi mili (.env files + pm2 env dekhe). Haath se do aur dobara chalao:"
    echo "   SUPABASE4_URL=https://<ref>.supabase.co SUPABASE4_SERVICE_ROLE_KEY=<service role> bash <(git -C $REPO show origin/main:docs/cursor-work/server/founder-install.sh)"
    exit 3
  fi
  umask 077; { echo "SUPABASE4_URL=$SBU"; echo "SUPABASE4_SERVICE_ROLE_KEY=$SBK"; echo "FOUNDER_HMAC_KEY=$(head -c 48 /dev/urandom | base64 | tr -d '\n=+/' | head -c 48)"; echo "FOUNDER_BIND=127.0.0.1:3210"; echo "FOUNDER_STATIC=$ROOT/web"; } >"$ENVF"
fi
id anexomail-founder >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin anexomail-founder
install -m 755 "$NEW" "$ROOT/anexomail-founder"
# 12 Nov 2026 19:30: key files are created ONCE; when one exists the shell says so itself and does not start the binary (his installs printed "line 70: Permission denied" on an existing key)
genkey() { if [ -e "$2" ]; then echo "   $3: exists"; else "$ROOT/anexomail-founder" "$1" "$2" | sed "s/^/   $3: /"; fi; }
# F1a: founder token signing key (ES256, file 0400, sirf service user padh sakta hai) + env (dobara chalane par maujooda values NAHI badalte)
KEYF=/etc/anexomail/founder-token.p8; mkdir -p /etc/anexomail
genkey --gen-token-key "$KEYF" "token key"; chown anexomail-founder:anexomail-founder "$KEYF"; chmod 400 "$KEYF"
grep -q '^FOUNDER_TOKEN_KEY_FILE=' "$ENVF" || echo "FOUNDER_TOKEN_KEY_FILE=$KEYF" >>"$ENVF"
# F2a: Ed25519 response-signing key (file 0400); public key is served at /founder/v1/keys
SIGNF=/etc/anexomail/founder-sign.p8
genkey --gen-sign-key "$SIGNF" "sign key"; chown anexomail-founder:anexomail-founder "$SIGNF"; chmod 400 "$SIGNF"
AUDLK=/etc/anexomail/founder-auditlog.p8   # G5b: the audit log's OWN signing key (not the response key above); public half is registered in the database by the sealer
genkey --gen-sign-key "$AUDLK" "audit-log key"; chown anexomail-founder:anexomail-founder "$AUDLK"; chmod 400 "$AUDLK"
# J6: Web Push (VAPID, P-256) key for the phone alerts; the private half never leaves this file (0400)
VAPIDF=/etc/anexomail/founder-vapid.p8
genkey --gen-vapid-key "$VAPIDF" "vapid key"; chown anexomail-founder:anexomail-founder "$VAPIDF"; chmod 400 "$VAPIDF"
# J8b2: master secret for the vault key half (file 0400, hex; the database never sees it; losing it locks every vault, so it is created ONCE and never replaced)
VMASTER=/etc/anexomail/founder-vault-master.key
genkey --gen-vault-master "$VMASTER" "vault master"; chown anexomail-founder:anexomail-founder "$VMASTER"; chmod 400 "$VMASTER"
grep -q '^FOUNDER_VAULT_MASTER_FILE=' "$ENVF" || echo "FOUNDER_VAULT_MASTER_FILE=$VMASTER" >>"$ENVF"
# FV9 (1 Dec 2026): the founder KEY LOG signs its head with its OWN two keys, created ONCE (never the token, response or audit key): Ed25519 (0400) and an ML-DSA-65 seed (32 bytes hex, 0400). Lose them and the browser pins a new pair.
KLK=/etc/anexomail/founder-keylog.p8
genkey --gen-sign-key "$KLK" "key log Ed25519 key"; chown anexomail-founder:anexomail-founder "$KLK"; chmod 400 "$KLK"
grep -q '^FOUNDER_KEYLOG_KEY_FILE=' "$ENVF" || echo "FOUNDER_KEYLOG_KEY_FILE=$KLK" >>"$ENVF"
KLQ=/etc/anexomail/founder-keylog-pq.seed
genkey --gen-vault-master "$KLQ" "key log ML-DSA-65 seed"; chown anexomail-founder:anexomail-founder "$KLQ"; chmod 400 "$KLQ"
grep -q '^FOUNDER_MLDSA_SEED_FILE=' "$ENVF" || echo "FOUNDER_MLDSA_SEED_FILE=$KLQ" >>"$ENVF"
# K4.2: the own TLS terminator hands /founderlogin /app /api to Caddy (the old app). Today Caddy answers the host on 127.0.0.1:443; after the K4.5 switch this line moves to the internal port. Only affects the :8443 terminator.
# 10 Nov 2026 02:50 (his site broke after an install): this line used to be RE-ADDED here, which undid the G-MIX 2d legacy cut. Since K4.5 127.0.0.1:443 is the Rust front itself, so the old-path proxy
# forwarded to itself in a loop (500, resets, ERR_INVALID_RESPONSE). The installer now NEVER adds it, and removes a loop line that points at the front. A real old-app upstream is set only by hand.
sed -i '/^FOUNDER_LEGACY_UPSTREAM=127\.0\.0\.1:443$/d' "$ENVF"
grep -q '^FOUNDER_VAPID_KEY_FILE=' "$ENVF" || echo "FOUNDER_VAPID_KEY_FILE=$VAPIDF" >>"$ENVF"
grep -q '^FOUNDER_SIGN_KEY_FILE=' "$ENVF" || echo "FOUNDER_SIGN_KEY_FILE=$SIGNF" >>"$ENVF"
grep -q '^FOUNDER_LEGACY_TOKEN=' "$ENVF" || echo "FOUNDER_LEGACY_TOKEN=1" >>"$ENVF"   # 1 = purana session token abhi bhi chalta (grace); Chrome proof ke baad 0
chown root:anexomail-founder "$ENVF"; chmod 640 "$ENVF"; chown -R root:anexomail-founder "$ROOT/web"; chmod -R g+rX "$ROOT/web"
cat >/etc/systemd/system/$SVC.service <<UNIT
[Unit]
Description=ANEXOMAIL Founder (Rust)
After=network-online.target
[Service]
User=anexomail-founder
EnvironmentFile=$ENVF
ExecStart=$ROOT/anexomail-founder
Restart=on-failure
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectKernelTunables=yes
ProtectControlGroups=yes
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
CapabilityBoundingSet=
ReadOnlyPaths=/var/lib/anexomail
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload && systemctl enable $SVC >/dev/null 2>&1; systemctl restart $SVC; for W in $(seq 1 40); do [ "$(curl -s -o /dev/null -w %{http_code} http://127.0.0.1:3210/healthz)" = 200 ] && break; sleep 1; done; echo "   service listening after ${W}s (up to 40s allowed; a slow start is not a failure, a service that never answers is)"
echo "== 4/4 saboot"
H="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3210/healthz)"; M="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3210/founder/v1/me)"; B="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3210/founder/v1/bridge)"
S="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3210/)"; echo "SPA index=$S (200)"; X="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '{"device_id":"x"}' http://127.0.0.1:3210/founder/v1/exchange)"; echo "exchange bina token=$X (401)"; journalctl -u $SVC -n 20 --no-pager 2>/dev/null | grep -o "founder: token service.*" | tail -1; journalctl -u $SVC -n 30 --no-pager 2>/dev/null | grep -o "founder: Ed25519.*" | sed 's/pub [A-Za-z0-9_-]*/pub (public key)/' | tail -1; K="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3210/founder/v1/keys)"; echo "public key endpoint=$K (200)"; echo "healthz=$H (200 chahiye)  me bina token=$M (401)  bridge bina token=$B (401)"
if [ "$S" = 200 ] && [ "$H" = 200 ] && [ "$M" = 401 ] && [ "$B" = 401 ] && [ "$X" = 401 ]; then echo "OK - founder service zinda, darwaza band. Host: https://founderworkspace.anexomail.com/ (Caddy: founder-host.sh)."; else
  echo "FAIL: rollback"; systemctl stop $SVC; B2="$(ls -t $ROOT/anexomail-founder.bak.* 2>/dev/null | head -1)"; [ -n "$B2" ] && cp "$B2" "$ROOT/anexomail-founder" && systemctl start $SVC; journalctl -u $SVC -n 15 --no-pager; exit 4; fi
