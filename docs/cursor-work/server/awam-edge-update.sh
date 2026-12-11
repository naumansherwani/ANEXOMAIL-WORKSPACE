#!/usr/bin/env bash
# P6 AW-R52-C (11 Dec 2026, his word: AWAM KA VAADA PURA KERNA HAI, ONE WEB LINE FOR EVERYTHING): UPDATE-ONLY installer for the awam edge (K5a program, server/awam-edge).
# It does NOT install the service (awam-edge-install.sh does that once), does NOT touch the env file, the unit, the certificates, the cron job, any port or Caddy.
# It: (1) copies server/awam-edge from origin/main, runs cargo test (a failure stops everything, the running binary is untouched), (2) builds, (3) keeps the old binary as .bak,
# (4) installs the new binary and restarts the service ONCE, (5) proves it on the PUBLIC path (127.0.0.1:443 with the awam server name): AES-256 ok, AES-128 refused, TLS 1.2 refused,
# and which key-exchange group was negotiated (the post-quantum hybrid X25519MLKEM768 when the client offers it), (6) if the service is not active or the AES-256 handshake fails it puts the old binary back.
# Same port (127.0.0.1:18081), same program, same user: only the bytes change. Prints only host names and protocol facts, never a key. Exit 0 = ok or nothing to do, non-zero = failed (rolled back).
# pull.sh runs it from origin/main only when the awam-edge tree or this script changed (marker /var/lib/anexomail/awam-edge-installed.tree); SKIP_AWAM_EDGE=1 skips it there.
set -u
REPO="${REPO:-/opt/anexomail-web}"; ROOT="${AWAM_EDGE_ROOT:-/opt/anexomail-awam-edge}"; SVC=anexomail-awam-edge; HOSTN="${AWAM_PROOF_HOST:-anexomail.com}"; FRONT="${AWAM_PROOF_ADDR:-127.0.0.1:443}"
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo nahi mila"; exit 2; }
[ -f /etc/systemd/system/$SVC.service ] || { echo "SKIP: $SVC is not installed on this server (awam-edge-install.sh is the one-time install); nothing changed"; exit 0; }
git -C "$REPO" cat-file -e origin/main:server/awam-edge/Cargo.toml 2>/dev/null || { echo "FAIL: server/awam-edge origin/main par nahi"; exit 2; }
mkdir -p "$ROOT/src/src"
# every Rust source file of the crate (main.rs AND the modules next to it, e.g. h3front.rs), not a fixed list: a new module can never be left behind again
FILES="Cargo.toml Cargo.lock $(git -C "$REPO" ls-tree -r --name-only origin/main server/awam-edge/src 2>/dev/null | grep -E '\.rs$' | sed 's#^server/awam-edge/##')"
echo "$FILES" | grep -q "src/main.rs" || { echo "FAIL: src/main.rs not found in origin/main"; exit 2; }
for f in $FILES; do git -C "$REPO" show "origin/main:server/awam-edge/$f" >"$ROOT/src/$f.new" 2>/dev/null && [ -s "$ROOT/src/$f.new" ] || { echo "FAIL: $f"; rm -f "$ROOT"/src/*.new "$ROOT"/src/src/*.new; exit 2; }; done
for f in $FILES; do mv -f "$ROOT/src/$f.new" "$ROOT/src/$f"; done
echo "== awam edge 1/3: tests + build (the running service is not touched yet)"
(cd "$ROOT/src" && cargo test --release 2>&1 | grep -E "test result|FAILED|^error" | head -6)
(cd "$ROOT/src" && cargo test --release >/dev/null 2>&1) || { echo "FAIL: tests (nothing installed, the running binary is untouched)"; exit 3; }
(cd "$ROOT/src" && nice cargo build --release 2>&1 | tail -1); NEW="$ROOT/src/target/release/anexomail-awam-edge"; [ -x "$NEW" ] || { echo "FAIL: build (nothing installed)"; exit 3; }
CUR="$ROOT/$SVC"
if [ -x "$CUR" ] && cmp -s "$NEW" "$CUR"; then echo "== awam edge: the installed binary already equals this build, no restart"; PROVE_ONLY=1; else PROVE_ONLY=0; fi
BAK=""
if [ "$PROVE_ONLY" = 0 ]; then
  echo "== awam edge 2/3: install + ONE restart"
  if [ -x "$CUR" ]; then BAK="$CUR.bak.$(date +%s)"; cp -p "$CUR" "$BAK"; fi
  install -m 0755 "$NEW" "$CUR.new" && mv -f "$CUR.new" "$CUR"
  systemctl restart $SVC; sleep 3
fi
rollback() { [ -n "$BAK" ] && [ -x "$BAK" ] && { install -m 0755 "$BAK" "$CUR.new" && mv -f "$CUR.new" "$CUR"; systemctl restart $SVC; sleep 2; echo "   rolled back to the old binary ($(basename "$BAK"))"; }; }
echo "== awam edge 3/3: proof on the public path ($HOSTN via $FRONT)"
systemctl is-active $SVC >/dev/null 2>&1 || { echo "FAIL: service not active"; journalctl -u $SVC -n 8 --no-pager 2>/dev/null | cut -c1-200; rollback; exit 4; }
D="$(openssl s_client -connect "$FRONT" -servername "$HOSTN" -tls1_3 </dev/null 2>&1)"
echo "$D" | grep -qE "Cipher is TLS_AES_256_GCM_SHA384|Cipher +: TLS_AES_256_GCM_SHA384" || { echo "FAIL: the default TLS 1.3 handshake is not AES-256 (or failed)"; echo "$D" | grep -iE "alert|error|Cipher" | head -3 | cut -c1-200; rollback; exit 4; }
echo "   AES-256 default handshake: ok"
openssl s_client -connect "$FRONT" -servername "$HOSTN" -tls1_3 -ciphersuites TLS_AES_128_GCM_SHA256 </dev/null 2>&1 | grep -qiE "alert|handshake failure|no ciphers" && echo "   AES-128 only: refused (good)" || echo "   AES-128 only: NOT refused (look at this)"
openssl s_client -connect "$FRONT" -servername "$HOSTN" -tls1_2 </dev/null 2>&1 | grep -qiE "alert|protocol version|no protocols" && echo "   TLS 1.2: refused (good)" || echo "   TLS 1.2: NOT refused (look at this)"
if openssl s_client -help 2>&1 | grep -q -- "-groups"; then
  G="$(openssl s_client -connect "$FRONT" -servername "$HOSTN" -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 | grep -iE "Negotiated TLS1.3 group|Negotiated group|Server Temp Key|Peer Temp Key" | head -1 | sed 's/^ *//' | cut -c1-80)"
  echo "   key exchange when the client offers the post-quantum group: ${G:-not shown}"
  echo "$G" | grep -qi "MLKEM" && echo "   PROOF post-quantum: X25519MLKEM768 negotiated on $HOSTN (the TLS line of promise P2 is true on the wire)" || echo "   PROOF post-quantum: NOT negotiated (send this paste to Claude; this OpenSSL may be older than 3.5, or the old binary still runs)"
else echo "   (this OpenSSL has no -groups option: the group could not be read here)"; fi
J="$(journalctl -u $SVC --since '-3min' --no-pager 2>/dev/null | grep -E "HTTP/3 front" | tail -1 | sed 's/^.*awam-edge: //' | cut -c1-170)"
echo "   HTTP/3 front: ${J:-no line in the journal yet}"
echo "$J" | grep -q "OFF" && echo "   (default: no UDP socket is open; the UDP port waits for your word and a fresh ss list)"
echo "awam edge: done. Rollback (if ever needed): the previous binary is kept as ${BAK:-none (first install)}"
exit 0
