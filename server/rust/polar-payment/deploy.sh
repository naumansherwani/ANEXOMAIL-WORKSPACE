#!/usr/bin/env bash
# ============================================================================
# ANEXOMAIL — POLAR RUST PAYMENT ENGINE deploy (auto-sync, zero manual editing)
#
# Nauman ke liye poora kaam sirf yeh 2 line:
#   cd /opt/anexomail-web && git pull && bash server/rust/polar-payment/deploy.sh
#
# Yeh script:
#   1. repo se engine files /opt/polar-rust-payment mein copy karti hai (backup ke saath)
#   2. .env ko KABHI touch nahi karti; Polar access token se dono endpoint
#      signing secrets engine khud read karti hai
#   3. WAL folders banati hai (pending/done/dead)
#   4. cargo build --release + pm2 start/restart
#   5. polarpayments.anexomail.com ka SECOND Caddy ingress install karti hai
#      (purana anexomail.com endpoint bilkul touch nahi hota)
#   6. /health + /ready + /metrics print karti hai
# ============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENGINE_DIR="${ENGINE_DIR:-/opt/polar-rust-payment}"
PM2_NAME="polar-rust-payment"
STAMP="$(date +%s)"
CADDY_SOURCE="$REPO_DIR/polarpayments.Caddyfile"
CADDY_DIR="/etc/caddy/sites"
CADDY_TARGET="$CADDY_DIR/polarpayments.caddy"
CADDY_MAIN="/etc/caddy/Caddyfile"

echo "==> engine dir: $ENGINE_DIR"
mkdir -p "$ENGINE_DIR/src" "$ENGINE_DIR/wal/pending" "$ENGINE_DIR/wal/done" "$ENGINE_DIR/wal/dead" "$ENGINE_DIR/wal/rejects"

for pair in "Cargo.toml:Cargo.toml" "main.rs:src/main.rs" "pcp.rs:src/pcp.rs"; do
  src="$REPO_DIR/${pair%%:*}"
  dst="$ENGINE_DIR/${pair##*:}"
  if [ -f "$dst" ] && ! cmp -s "$src" "$dst"; then
    cp "$dst" "$dst.bak.$STAMP"
    echo "    backup: $dst.bak.$STAMP"
  fi
  cp "$src" "$dst"
  echo "    synced: $dst"
done
# P8 AW-BILL (20 Dec 2026): the new files of the advance extension (added lines only)
mkdir -p "$ENGINE_DIR/wal/activated" "$ENGINE_DIR/wal/journal"
for f in checks.rs journal.rs activate.rs; do
  if [ -f "$ENGINE_DIR/src/$f" ] && ! cmp -s "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"; then cp "$ENGINE_DIR/src/$f" "$ENGINE_DIR/src/$f.bak.$STAMP"; fi
  cp "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"
  echo "    synced: $ENGINE_DIR/src/$f"
done

# P8 AW-BILL (20 Dec 2026, his word: FIX IT ROOT SE): the engine must OWN what it writes.
# This script runs as root, so the folders it makes are root's; the engine runs as its own
# user (pm2) and then cannot write its payment journal or make its key folder. Added lines only.
#OWN-BEGIN
for f in walguard.rs; do
  if [ -f "$ENGINE_DIR/src/$f" ] && ! cmp -s "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"; then cp "$ENGINE_DIR/src/$f" "$ENGINE_DIR/src/$f.bak.$STAMP"; fi
  cp "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"
  echo "    synced: $ENGINE_DIR/src/$f"
done
# P2 (20 Dec 2026, his word: P2 SHURU KERO): wal/dead tried again daily for 30 days, never deleted
for f in deadretry.rs sweep.rs intentcheckout.rs mailout.rs; do
  if [ -f "$ENGINE_DIR/src/$f" ] && ! cmp -s "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"; then cp "$ENGINE_DIR/src/$f" "$ENGINE_DIR/src/$f.bak.$STAMP"; fi
  cp "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"
  echo "    synced: $ENGINE_DIR/src/$f"
done
# Business Max every 3 or 6 months (22 Dec 2026, SQL E256): the new file, added lines only
for f in maxrhythm.rs; do
  if [ -f "$ENGINE_DIR/src/$f" ] && ! cmp -s "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"; then cp "$ENGINE_DIR/src/$f" "$ENGINE_DIR/src/$f.bak.$STAMP"; fi
  cp "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"
  echo "    synced: $ENGINE_DIR/src/$f"
done
# WIMSE between our own programs (22 Dec 2026): the new file, added lines only
for f in wimse_core.rs merkle_core.rs orghead_core.rs orghead_sig.rs wimse2_core.rs wimse2_http.rs meshcheck.rs; do
  if [ -f "$ENGINE_DIR/src/$f" ] && ! cmp -s "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"; then cp "$ENGINE_DIR/src/$f" "$ENGINE_DIR/src/$f.bak.$STAMP"; fi
  cp "$REPO_DIR/$f" "$ENGINE_DIR/src/$f"
  echo "    synced: $ENGINE_DIR/src/$f"
done
envval() { [ -f "$ENGINE_DIR/.env" ] && grep -E "^$1=" "$ENGINE_DIR/.env" | tail -1 | cut -d= -f2- | tr -d '[:space:]' | tr -d '"' || true; }
WAL_REAL="$(envval WAL_DIR)"; WAL_REAL="${WAL_REAL:-$ENGINE_DIR/wal}"
KEY_REAL="$(envval ACTIVATION_KEY_DIR)"; KEY_REAL="${KEY_REAL:-$(dirname "$WAL_REAL")/keys}"
ENG_UID=""
ENG_PID="$(pm2 pid "$PM2_NAME" 2>/dev/null | tail -1 | tr -d '[:space:]' || true)"
case "$ENG_PID" in ''|0|*[!0-9]*) ENG_PID="" ;; esac
if [ -n "$ENG_PID" ]; then ENG_UID="$(ps -o uid= -p "$ENG_PID" 2>/dev/null | tr -d '[:space:]' || true)"; fi
case "$ENG_UID" in *[!0-9]*) ENG_UID="" ;; esac
OWN_OK=1
if [ -n "$ENG_UID" ] && [ "$ENG_UID" != "0" ]; then
  ENG_GID="$(id -g "$ENG_UID" 2>/dev/null || echo "$ENG_UID")"
  ENG_NAME="$(id -nu "$ENG_UID" 2>/dev/null || echo "$ENG_UID")"
  mkdir -p "$WAL_REAL/pending" "$WAL_REAL/done" "$WAL_REAL/dead" "$WAL_REAL/rejects" "$WAL_REAL/activated" "$WAL_REAL/journal" "$WAL_REAL/spool" "$KEY_REAL"
  mkdir -p "$WAL_REAL/dead_retry"   # P2: the daily tries of each dead message
  mkdir -p "$WAL_REAL/sweep_seen"   # P3: orders the poll has finished with (SHA-256 names only)
  chown -R "$ENG_UID:$ENG_GID" "$WAL_REAL" "$KEY_REAL"
  chmod 700 "$KEY_REAL"
  echo "==> owner: engine runs as $ENG_NAME; its journal folder and key folder now belong to it"
  for d in "$WAL_REAL/pending" "$WAL_REAL/journal" "$WAL_REAL/activated" "$KEY_REAL"; do
    if command -v runuser >/dev/null 2>&1; then
      if runuser -u "$ENG_NAME" -- sh -c 'f="$1/.own.$$"; head -c 8192 /dev/zero > "$f" && sync "$f" && rm -f "$f"' sh "$d" 2>/dev/null; then echo "    can write: $d"; else echo "!!! engine user still CANNOT write: $d (see the disk line below)"; OWN_OK=0; fi
    fi
  done
else
  echo "==> owner: engine user not seen yet or root (nothing to hand over)"
fi
DISK_FREE_KB="$(df -Pk "$WAL_REAL" 2>/dev/null | awk 'NR==2 {print $4}')"
DISK_USE="$(df -Pk "$WAL_REAL" 2>/dev/null | awk 'NR==2 {print $5}')"
echo "==> disk under the journal: used ${DISK_USE:-?}, free ${DISK_FREE_KB:-?} kB"
case "${DISK_FREE_KB:-0}" in ''|*[!0-9]*) DISK_FREE_KB=0 ;; esac
if [ "$DISK_FREE_KB" -lt 204800 ]; then echo "!!! DISK NEARLY FULL: under 200 MB free. A full disk also stops the payment journal; free space is needed (nothing was deleted by this script)."; fi
#OWN-END

if [ ! -f "$ENGINE_DIR/.env" ]; then
  echo "!!! $ENGINE_DIR/.env maujood nahi — secrets ke baghair engine nahi chalegi."
  echo "!!! docs/polar-rust-payment.md ka .env block bharo, phir yeh script dobara chalao."
  exit 1
fi

echo "==> cargo build --release"
cd "$ENGINE_DIR"
cargo build --release

echo "==> pm2"
if pm2 describe "$PM2_NAME" >/dev/null 2>&1; then
  pm2 restart "$PM2_NAME" --update-env
else
  pm2 start "$ENGINE_DIR/target/release/$PM2_NAME" --name "$PM2_NAME" --cwd "$ENGINE_DIR"
fi
pm2 save

echo "==> second Polar ingress: polarpayments.anexomail.com"
if [ -f "$CADDY_MAIN" ] && command -v caddy >/dev/null 2>&1; then
  mkdir -p "$CADDY_DIR" /var/log/caddy
  # Log file pehle se bana do, warna Caddy reload "permission denied" par fail hota hai.
  touch /var/log/caddy/polarpayments.log
  if id caddy >/dev/null 2>&1; then
    chown -R caddy:caddy /var/log/caddy
  fi
  chmod 755 /var/log/caddy
  if [ -f "$CADDY_TARGET" ] && ! cmp -s "$CADDY_SOURCE" "$CADDY_TARGET"; then
    cp "$CADDY_TARGET" "$CADDY_TARGET.bak.$STAMP"
  fi
  cp "$CADDY_SOURCE" "$CADDY_TARGET"

  # Sirf ek import line add hoti hai. Existing anexomail.com block/endpoint untouched.
  if ! grep -Fqx 'import /etc/caddy/sites/*.caddy' "$CADDY_MAIN"; then
    cp "$CADDY_MAIN" "$CADDY_MAIN.bak.$STAMP"
    printf '\n# Repo-managed independent site blocks\nimport /etc/caddy/sites/*.caddy\n' >> "$CADDY_MAIN"
  fi

  if command -v ufw >/dev/null 2>&1; then
    ufw allow 443/tcp >/dev/null
    ufw allow 443/udp >/dev/null
  fi
  caddy fmt --overwrite "$CADDY_TARGET"
  caddy validate --config "$CADDY_MAIN"
  systemctl reload caddy || systemctl restart caddy
  echo "    installed: $CADDY_TARGET (h1 + h2 + h3; UDP/TCP 443 allowed)"
else
  echo "!!! Caddy not found; engine is green but second public ingress was not installed."
fi

echo "==> sehat (5 second baad)"
sleep 5
PORT_LOCAL="$(grep -E '^PORT=' "$ENGINE_DIR/.env" | cut -d= -f2 | tr -d '[:space:]')"
PORT_LOCAL="${PORT_LOCAL:-3400}"
echo -n "  health : "; curl -s "http://127.0.0.1:$PORT_LOCAL/health"  || echo "DOWN"; echo
echo -n "  ready  : "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready"   || echo "DOWN"; echo
echo -n "  metrics: "; curl -s "http://127.0.0.1:$PORT_LOCAL/metrics" || echo "DOWN"; echo
echo -n "  activation: "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready/activation" || echo "DOWN"; echo
echo -n "  wal    : "; WAL_ANS="$(curl -s "http://127.0.0.1:$PORT_LOCAL/ready/wal" || true)"; echo "${WAL_ANS:-DOWN}"
echo -n "  dead   : "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready/dead" || echo DOWN; echo
echo -n "  sweep  : "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready/sweep" || echo DOWN; echo
echo -n "  welcome: "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready/mailout" || echo DOWN; echo
echo -n "  max    : "; curl -s "http://127.0.0.1:$PORT_LOCAL/ready/maxrhythm" || echo DOWN; echo
case "$WAL_ANS" in *'"wal_writable":true'*) echo "  VERDICT: payment journal WRITABLE (a payment message is stored before it is acknowledged)";; *) echo "!!! VERDICT: payment journal NOT writable. Payment messages are refused with 503 (Polar delivers them again); nothing is lost, but fix the owner or the disk.";; esac
echo "==> public second-ingress checks (DNS must already point to 62.238.98.98)"
echo -n "  health : "; curl -fsS --connect-timeout 5 "https://polarpayments.anexomail.com/health" || echo "DNS/TLS NOT READY"; echo
echo -n "  h3 ad  : "; curl -fsSI --connect-timeout 5 "https://polarpayments.anexomail.com/health" | grep -i '^alt-svc:' || echo "Alt-Svc not visible yet"
echo "==> done"
