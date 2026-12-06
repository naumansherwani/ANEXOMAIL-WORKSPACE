#!/usr/bin/env bash
# QUIC-STEER INSTALL (item A, Resolution Hub). ONE line for him:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/quic-steer-install.sh) 2>&1 | tail -30
# ISOLATION: touches NO founder, Hub or awam file, key, unit, table or port. Own user, own folders, own nft table.
# ORDER: build + tests -> install files -> program started FIRST -> kernel rules loaded SECOND -> proof from a
# temporary network namespace (real QUIC first flight, name = Hub and name = another) -> any failure = quic-steer-off.sh by itself.
# ROLLBACK by hand: bash /opt/quic-steer/quic-steer-off.sh
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; REF="${REF:-origin/main}"
BIN="${BIN:-/opt/quic-steer}"; ETC="${ETC:-/etc/quic-steer}"; UNITS="${UNITS:-/etc/systemd/system}"
SRC="${SRC:-/opt/quic-steer-src}"; HOST=commandcenteros.anexomail.com
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo not found"; exit 2; }
[ "$(id -u)" -eq 0 ] || { echo "FAIL: root needed"; exit 2; }
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$SRC/target}"
NS=qsproof; VETH=vqs0; ARMED=0
say(){ echo "quic-steer install: $*"; }
rollback(){ [ "$ARMED" = 1 ] && { bash "$BIN/quic-steer-off.sh" >/dev/null 2>&1; say "ROLLED BACK (rules removed, program stopped). Founder and Hub were never touched."; }; }
cleanup(){ ip netns del "$NS" >/dev/null 2>&1; ip link del "$VETH" >/dev/null 2>&1; }
die(){ say "FAIL: $*"; rollback; cleanup; exit 1; }
trap cleanup EXIT
nlines(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep -c 'quic-steer: seen='; }
lastline(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep 'quic-steer: seen=' | tail -1; }
field(){ echo "$1" | tr ' ' '\n' | sed -n "s/^$2=//p" | head -1; }

# 0. PORT RED LINE: no new port. udp 443 must be the founder's, udp 4400 the Hub's, today.
ss -H -ulpn 2>/dev/null | grep -E '[:.]443 ' | grep -q 'anexomail-found' || die "udp 443 is not owned by the founder service; stopping (PORT RED LINE)"
ss -H -ulpn 2>/dev/null | grep -E '[:.]4400 ' | grep -q 'anexomail-desk' || die "udp 4400 is not owned by the Hub service; stopping (PORT RED LINE)"
say "0/9 ports as expected: udp 443 founder, udp 4400 Hub (nothing new opened)"

# 1. source from origin/main (own folder), tests, build. Nothing is installed yet, so a failure here changes nothing.
[ -x "$BIN/quic-steer-off.sh" ] && bash "$BIN/quic-steer-off.sh" >/dev/null 2>&1   # a re-run starts from off
mkdir -p "$SRC"; rm -rf "$SRC/resolution-hub"
git -C "$REPO" archive "$REF" resolution-hub | tar -x -C "$SRC" || die "cannot read resolution-hub from $REF"
cd "$SRC/resolution-hub" || die "no source folder"
cargo test --release >"$SRC/test.log" 2>&1 || { tail -15 "$SRC/test.log"; die "cargo tests failed (nothing installed)"; }
say "1/9 tests pass: $(grep -h 'test result' "$SRC/test.log" | awk '{p+=$4} END{print p}') passed"
cargo build --release >"$SRC/build.log" 2>&1 || { tail -15 "$SRC/build.log"; die "build failed (nothing installed)"; }
PROBE="$(cargo test --release --test probe --no-run --message-format=json 2>/dev/null | python3 -c 'import sys,json
for l in sys.stdin:
    try: j=json.loads(l)
    except Exception: continue
    if j.get("executable") and j.get("target",{}).get("name")=="probe": print(j["executable"])' | tail -1)"
[ -x "$PROBE" ] || die "probe test binary not found"
say "2/9 built"

# 2. own user, own folders, own keys (Rule 52: Ed25519 AND ML-DSA-65), signed host list
id quic-steer >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin quic-steer || die "cannot make user quic-steer"
mkdir -p "$BIN" "$ETC"
install -m 0755 "$CARGO_TARGET_DIR/release/quic-steer" "$BIN/quic-steer"
install -m 0755 quic-steer-off.sh "$BIN/quic-steer-off.sh"
install -m 0644 quic-steer.service "$UNITS/quic-steer.service"
install -m 0644 quic-steer-rules.service "$UNITS/quic-steer-rules.service"
install -m 0644 quic-steer.nft "$ETC/quic-steer.nft"
[ -f "$ETC/quic-steer.ed.seed" ] || "$BIN/quic-steer" keygen "$ETC" >/dev/null || die "keygen failed"
install -m 0644 quic-steer.conf.example "$ETC/quic-steer.conf"
"$BIN/quic-steer" sign "$ETC" >/dev/null || die "signing the host list failed"
chown root:quic-steer "$ETC"; chmod 0750 "$ETC"
chown root:quic-steer "$ETC"/quic-steer.conf "$ETC"/quic-steer.conf.sig "$ETC"/quic-steer.pub "$ETC"/quic-steer.nft
chmod 0640 "$ETC"/quic-steer.conf "$ETC"/quic-steer.conf.sig "$ETC"/quic-steer.pub "$ETC"/quic-steer.nft
chown root:root "$ETC"/*.seed; chmod 0400 "$ETC"/*.seed
nft -c -f "$ETC/quic-steer.nft" || die "this kernel does not accept the quic-steer rules (nothing was loaded)"
say "3/9 files installed, host list signed by both keys, kernel dry run OK"

# 3. program FIRST
ARMED=1
systemctl daemon-reload
systemctl enable --now quic-steer >/dev/null 2>&1 || die "quic-steer did not start: $(journalctl -u quic-steer --no-pager -o cat 2>/dev/null | tail -3)"
ok=0; for i in 1 2 3 4 5 6 7 8 9 10; do journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep -q 'quic-steer: ready' && { ok=1; break; }; sleep 1; done
[ "$ok" = 1 ] || die "quic-steer is not ready: $(journalctl -u quic-steer --no-pager -o cat 2>/dev/null | tail -3)"
say "4/9 program running: $(journalctl -u quic-steer --no-pager -o cat | grep 'quic-steer: ready' | tail -1)"

# 4. kernel rules SECOND
systemctl enable --now quic-steer-rules >/dev/null 2>&1 || die "kernel rules did not load"
T="$(nft list table inet quic_steer 2>/dev/null)"
echo "$T" | grep -q 'queue flags bypass to 7' || die "hold rule missing in the kernel"
echo "$T" | grep -q 'redirect to :4400' || die "redirect rule missing in the kernel"
for s in anexomail-founder anexomail-desk; do systemctl is-active --quiet "$s" || die "$s is not active"; done
say "5/9 kernel rules loaded; founder and Hub services still active"

# 5. PROOF: temporary namespace, real QUIC first flight. Other name must pass, Hub name must be steered.
ip -4 route show | grep -q '10.213.77.' && die "10.213.77.0/30 is already used on this server; proof skipped, rolled back"
SIP="$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1)"
[ -n "$SIP" ] || SIP="$(ip -4 -o addr show scope global | awk '{print $4}' | head -1 | cut -d/ -f1)"
[ -n "$SIP" ] || die "server address not found"
cleanup
ip netns add "$NS" && ip link add "$VETH" type veth peer name vqc0 && ip link set vqc0 netns "$NS" || die "cannot make the proof namespace"
ip addr add 10.213.77.1/30 dev "$VETH" && ip link set "$VETH" up
ip -n "$NS" addr add 10.213.77.2/30 dev vqc0 && ip -n "$NS" link set vqc0 up && ip -n "$NS" link set lo up
ip -n "$NS" route add "$SIP/32" via 10.213.77.1 || die "proof route failed"
probe(){ PROBE_ADDR="$SIP:443" PROBE_NAME="$1" ip netns exec "$NS" "$PROBE" --ignored --nocapture >/dev/null 2>&1; }
waitline(){ n0="$1"; for i in $(seq 1 80); do [ "$(nlines)" -gt "$n0" ] && return 0; sleep 1; done; return 1; }
n0="$(nlines)"; probe probe.anexomail.com
waitline "$n0" || die "no counter line from quic-steer within 80 s"
A="$(lastline)"; S0="$(field "$A" steered)"; P0="$(field "$A" passed)"
[ "${P0:-0}" -ge 1 ] || die "the other-name flow was not seen as passed ($A)"
say "6/9 other name passes untouched: $A"
n1="$(nlines)"; probe "$HOST"
waitline "$n1" || die "no counter line after the Hub-name probe"
B="$(lastline)"; S1="$(field "$B" steered)"
[ "${S1:-0}" -gt "${S0:-0}" ] || die "the Hub-name flow was NOT steered ($B)"
say "7/9 Hub name steered to udp 4400: $B"
cleanup
say "8/9 proof namespace removed"
say "9/9 DONE. quic-steer is ON (own unit, own table). Founder and Hub untouched. Hub page is still h2 until the Alt-Svc step. Rollback: bash $BIN/quic-steer-off.sh"
