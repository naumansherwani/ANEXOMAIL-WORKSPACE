#!/usr/bin/env bash
# BL-R3A0-MIGRATE MIG-16 / MIG-17 (his 5 Dec 2026 word, order step 1): his OWN Rust DNS (founder-dns) learns to serve MANY zones from a zone folder and gets ONE new zone file: commandcenteros.anexomail.com.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/dns-zone-hub.sh) 2>&1 | tail -40
# What it does NOT touch: the founder service, the Hub service, awam, Caddy, the firewall, any port (port 53 is already owned by founder-dns), Namecheap, the zone founderworkspace.anexomail.com (it must answer exactly as before; that is proven below).
# What it does: 1) source from origin/main, cargo test (fail = stop, nothing replaced) 2) build 3) zone folder + ONE zone file (made once, never overwritten) 4) one settings line DNS_ZONE_DIR 5) CHECK the new program with the real settings BEFORE the restart
#   6) restart 7) proof with dig for BOTH zones; any failure = the old program and the old settings come back by themselves.
# Rollback by hand: the same line with  --back  at the end of the script name's arguments (bash <(...) --back).
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; ROOT="${ROOT:-/opt/founder-dns}"; SVC="${SVC:-founder-dns}"; ENVF="${ENVF:-/etc/anexomail/founder-dns.env}"; ZDIR="${ZDIR:-/etc/anexomail/dns-zones}"; PORT="${DNS_TEST_PORT:-53}"
OLDZ=founderworkspace.anexomail.com; NEWZ=commandcenteros.anexomail.com; STAMP="$(date +%Y%m%d-%H%M%S)"
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
[ "$(id -u)" -eq 0 ] || { echo "FAIL: root needed"; exit 2; }
[ -f "$ENVF" ] || { echo "FAIL: $ENVF missing (founder-dns was never installed)"; exit 2; }
systemctl is-active --quiet "$SVC" || { echo "FAIL: $SVC is not running; nothing changed"; exit 2; }
V4="$(grep -E '^DNS_V4=' "$ENVF" | head -1 | cut -d= -f2 | cut -d, -f1)"; V6="$(grep -E '^DNS_V6=' "$ENVF" | head -1 | cut -d= -f2 | cut -d, -f1)"
[ -n "$V4" ] || { echo "FAIL: DNS_V4 not found in the settings"; exit 2; }
AT="${DNS_TEST_AT:-$V4}"   # where the proof asks (the server's own public address; only a sandbox test changes it)
q() { dig +time=3 +tries=1 -p "$PORT" @"$AT" "$@" 2>/dev/null; }
back() {
  echo "== ROLLBACK"
  [ -f "$ENVF.bak.zonedir" ] && { cp -p "$ENVF.bak.zonedir" "$ENVF"; echo "   settings restored"; } || sed -i '/^DNS_ZONE_DIR=/d' "$ENVF"
  [ -x "$ROOT/founder-dns.bak.zones" ] && { install -m 755 "$ROOT/founder-dns.bak.zones" "$ROOT/founder-dns"; echo "   old program restored"; }
  systemctl restart "$SVC"; sleep 2; printf '   service: '; systemctl is-active "$SVC"
  printf '   old zone HTTPS: '; q +short HTTPS "$OLDZ" | tr '\n' ' '; echo
  echo "ROLLED BACK: founder-dns serves only $OLDZ again (the zone file stays in $ZDIR, unused)."
}
if [ "${1:-}" = "--back" ]; then back; exit 0; fi
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo not found"; exit 2; }
command -v dig >/dev/null 2>&1 || { echo "FAIL: dig not found"; exit 2; }
echo "== 0/7 before: the old zone must answer now"
q +short HTTPS "$OLDZ" | grep -q h3 || { echo "FAIL: $OLDZ does not answer HTTPS h3 right now; nothing changed"; exit 2; }
echo "   $OLDZ HTTPS h3: yes"
show() { git -C "$REPO" show "origin/main:$1"; }
mkdir -p "$ROOT/src/src" "$ROOT/src/tests"
for f in Cargo.toml Cargo.lock $(git -C "$REPO" ls-tree --name-only origin/main server/founder-dns/src/ server/founder-dns/tests/ | sed "s#^server/founder-dns/##" | grep -E "\.rs$"); do show "server/founder-dns/$f" >"$ROOT/src/$f" || { echo "FAIL: server/founder-dns/$f is not in the repo"; exit 2; }; done
echo "== 1/7 tests (a failure stops here, nothing is replaced)"
(cd "$ROOT/src" && cargo test --release 2>&1 | grep -E "test result: .* [1-9][0-9]* passed|FAILED|^error|panicked" | head -8); (cd "$ROOT/src" && cargo test --release >/dev/null 2>&1) || { echo "FAIL: tests; nothing changed"; exit 3; }
echo "== 2/7 build"; (cd "$ROOT/src" && nice cargo build --release 2>&1 | tail -1); NEW="$ROOT/src/target/release/founder-dns"; [ -x "$NEW" ] || { echo "FAIL: build; nothing changed"; exit 3; }
echo "== 3/7 zone folder + zone file (made once, never overwritten)"
install -d -m 750 -o root -g "$SVC" "$ZDIR" 2>/dev/null || install -d -m 750 "$ZDIR"
ZF="$ZDIR/$NEWZ.zone"
if [ ! -f "$ZF" ]; then
  umask 027; { echo "# $NEWZ: a name and the addresses of this server, nothing else"; echo "ZONE=$NEWZ."; echo "NS=ns1.anexomail.com.,ns2.anexomail.com."; echo "HOSTMASTER=hostmaster.anexomail.com."; echo "SERIAL=$(date +%Y%m%d)01"; echo "V4=$V4"; [ -n "$V6" ] && echo "V6=$V6"; echo "ALPN=h3"; echo "CAA=letsencrypt.org"; echo "CAA_NOWILD=yes"; echo "TTL=300"; } >"$ZF"
  chown root:"$SVC" "$ZF" 2>/dev/null; chmod 640 "$ZF"; echo "   written: $ZF"
else echo "   kept as it is: $ZF"; fi
sed 's/^/   /' "$ZF"
echo "== 4/7 CHECK the new program with the real settings before anything is replaced"
( set -a; . "$ENVF"; set +a; DNS_ZONE_DIR="$ZDIR" "$NEW" check ) || { echo "FAIL: the new program refuses these settings; nothing changed"; exit 3; }
echo "== 5/7 settings line + program"
[ -f "$ENVF.bak.zonedir" ] || cp -p "$ENVF" "$ENVF.bak.zonedir"
grep -q '^DNS_ZONE_DIR=' "$ENVF" || echo "DNS_ZONE_DIR=$ZDIR" >>"$ENVF"
[ -x "$ROOT/founder-dns.bak.zones" ] || cp -p "$ROOT/founder-dns" "$ROOT/founder-dns.bak.zones"
install -m 755 "$NEW" "$ROOT/founder-dns"
echo "== 6/7 restart"; systemctl restart "$SVC"; sleep 2
systemctl is-active --quiet "$SVC" || { echo "FAIL: the service did not start"; back; exit 4; }
journalctl -u "$SVC" -n 4 --no-pager 2>/dev/null | cut -c1-170 | sed 's/^/   /'
echo "== 7/7 proof from this server"
OK=1
for z in "$OLDZ" "$NEWZ"; do for t in HTTPS A AAAA SOA NS CAA; do printf '   %-32s %-6s ' "$z" "$t"; q +short "$t" "$z" | tr '\n' ' '; echo; done; q +short HTTPS "$z" | grep -q h3 || OK=0; q +short A "$z" | grep -q "^$V4$" || OK=0; done
printf '   other name (must be REFUSED): '; R="$(q A google.com | grep -o 'status: [A-Z]*')"; echo "$R"; [ "$R" = "status: REFUSED" ] || OK=0
printf '   old Hub name (must be REFUSED): '; R="$(q A admindesk.anexomail.com | grep -o 'status: [A-Z]*')"; echo "$R"; [ "$R" = "status: REFUSED" ] || OK=0
printf '   unknown name under the new zone (must be NXDOMAIN): '; R="$(q A nope.$NEWZ | grep -o 'status: [A-Z]*')"; echo "$R"; [ "$R" = "status: NXDOMAIN" ] || OK=0
printf '   over TCP: '; dig +tcp +short +time=3 +tries=1 -p "$PORT" @"$AT" HTTPS "$NEWZ" 2>/dev/null | tr '\n' ' '; echo
if [ "$OK" = 1 ]; then echo "DONE 7/7: founder-dns serves $OLDZ (as before) and $NEWZ (HTTPS alpn=h3). Rollback: the same line with --back. Send this output to Claude."; else echo "FAIL: a proof line is wrong"; back; exit 4; fi
