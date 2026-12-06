#!/usr/bin/env bash
case " $* " in *" --back "*) echo "CLOSED (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS FR-8): this script belongs to the time of two Hub names. The old name is ended for ever (AD66 retired it in the database), so running it again would be a mistake. Nothing was changed. (--back would bring the old name back)"; exit 3;; esac   # FR-8 CLOSED
# MIG-23 REMOVAL FINAL PROCESS, FR-5: quic-steer forgets the OLD Hub name (admindesk, mark 0x5e1).
# ONE line for him:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/quic-steer-oldname-off.sh) 2>&1 | tail -30
# WHAT IT DOES: the new list and kernel rule are made from the INSTALLED ones with only the old-name
# lines taken out (new name mark 0x5e2 stays) -> list signed again by Ed25519 AND ML-DSA-65 (Rule 52)
# -> kernel dry run -> backup -> program restarted (must say 1 host) -> kernel rules swapped in ONE
# transaction -> proof with a real QUIC first flight: another name passes, the OLD name is no longer
# steered, the NEW name is steered. Any failure puts the backup back by itself.
# By hand: the same line with --back at the end. Run twice = ALREADY DONE, nothing changed.
# ISOLATION: touches only quic-steer's own folder, unit and nft table. No founder, Hub or awam file, port or key.
set -uo pipefail
BIN="${BIN:-/opt/quic-steer}"; ETC="${ETC:-/etc/quic-steer}"; SRC="${SRC:-/opt/quic-steer-src}"
BK="${BK:-/root/quic-steer-backups}"
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$SRC/target}"
NS=qsproof; VETH=vqs0; ARMED=""; W=""
say(){ echo "quic-steer oldname-off: $*"; }
cleanup(){ ip netns del "$NS" >/dev/null 2>&1; ip link del "$VETH" >/dev/null 2>&1; [ -n "$W" ] && rm -rf "$W"; }
trap cleanup EXIT
[ "$(id -u)" -eq 0 ] || { say "FAIL: root needed"; exit 2; }
nready(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep -c 'quic-steer: ready'; }
lastready(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep 'quic-steer: ready' | tail -1; }
nlines(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep -c 'quic-steer: seen='; }
lastline(){ journalctl -u quic-steer --no-pager -o cat 2>/dev/null | grep 'quic-steer: seen=' | tail -1; }
field(){ echo "$1" | tr ' ' '\n' | sed -n "s/^$2=//p" | head -1; }
perms(){
  chown root:quic-steer "$ETC"/quic-steer.conf "$ETC"/quic-steer.conf.sig "$ETC"/quic-steer.nft 2>/dev/null
  chmod 0640 "$ETC"/quic-steer.conf "$ETC"/quic-steer.conf.sig "$ETC"/quic-steer.nft
}
# program restart, then wait for a NEW ready line; $1 = the number of names it must report
restart_prog(){
  local r0; r0="$(nready)"
  systemctl restart quic-steer >/dev/null 2>&1 || return 1
  for i in $(seq 1 15); do [ "$(nready)" -gt "$r0" ] && break; sleep 1; done
  [ "$(nready)" -gt "$r0" ] || return 1
  lastready | grep -q " $1 host(s)"
}
# kernel rules swapped in ONE transaction (nft -f is atomic: old table out, new table in, no gap)
swap_rules(){
  local f="$1" t; t="$(mktemp --suffix=.quic-steer.reload.nft)"
  { echo "table inet quic_steer"; echo "delete table inet quic_steer"; cat "$f"; } > "$t"
  nft -f "$t"; local rc=$?; rm -f "$t"; return $rc
}
restore(){
  [ -n "$ARMED" ] || return 0
  cp -p "$ARMED/quic-steer.conf" "$ARMED/quic-steer.conf.sig" "$ARMED/quic-steer.nft" "$ETC/" && perms
  local n; n="$(grep -c '^host ' "$ETC/quic-steer.conf")"
  restart_prog "$n"; swap_rules "$ETC/quic-steer.nft"
  say "ROLLED BACK to $ARMED (list, signature and kernel rule as before). Founder and Hub were never touched."
}
die(){ say "FAIL: $*"; restore; exit 1; }

if [ "${1:-}" = "--back" ]; then
  ARMED="$(ls -1d "$BK"/oldname-off.* 2>/dev/null | tail -1)"
  [ -n "$ARMED" ] || { say "FAIL: no backup in $BK"; exit 1; }
  restore; exit 0
fi

# 0. what must be true before anything is touched
[ -x "$BIN/quic-steer" ] || die "quic-steer is not installed"
systemctl is-active --quiet quic-steer || die "quic-steer is not running (nothing changed)"
nft list table inet quic_steer >/dev/null 2>&1 || die "the quic-steer kernel table is not loaded (nothing changed)"
for f in quic-steer.conf quic-steer.conf.sig quic-steer.nft quic-steer.pub quic-steer.ed.seed quic-steer.pq.seed; do
  [ -f "$ETC/$f" ] || die "$ETC/$f is missing (nothing changed)"
done
grep -q "^host $NEW 0x5e2$" "$ETC/quic-steer.conf" || die "the new Hub name is not in the list (nothing changed)"
if ! grep -q "^host $OLD " "$ETC/quic-steer.conf" && ! grep -q 'mark 0x5e1 ' "$ETC/quic-steer.nft"; then
  say "ALREADY DONE: the old name is not in the list or the kernel rule. Nothing changed, no new backup."; exit 0
fi
say "0/8 quic-steer is running; the list holds the old and the new name"

# 1. the proof tool (made by the install; built again from the same source only if it is gone)
PROBE="$(ls -1t "$CARGO_TARGET_DIR"/release/deps/probe-* 2>/dev/null | grep -v '\.d$' | while read -r p; do [ -x "$p" ] && { echo "$p"; break; }; done)"
if [ ! -x "${PROBE:-/nonexistent}" ]; then
  command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
  ( cd "$SRC/resolution-hub" 2>/dev/null && cargo test --release --test probe --no-run >/dev/null 2>&1 )
  PROBE="$(ls -1t "$CARGO_TARGET_DIR"/release/deps/probe-* 2>/dev/null | grep -v '\.d$' | while read -r p; do [ -x "$p" ] && { echo "$p"; break; }; done)"
fi
[ -x "${PROBE:-/nonexistent}" ] || die "the proof tool is missing and could not be built (nothing changed)"
ip -4 route show | grep -q '10.213.77.' && die "10.213.77.0/30 is already used on this server (nothing changed)"
say "1/8 proof tool ready"

# 2. new list and rule = the installed ones without the old-name lines, checked and signed in a private folder first
W="$(mktemp -d)"; chmod 0700 "$W"
grep -v "^host $OLD " "$ETC/quic-steer.conf" > "$W/quic-steer.conf"
grep -v 'udp dport 443 meta mark 0x5e1 redirect' "$ETC/quic-steer.nft" > "$W/quic-steer.nft"
[ "$(grep -c '^host ' "$W/quic-steer.conf")" = 1 ] || die "the new list must hold exactly one name (nothing changed)"
grep -q "^host $NEW 0x5e2$" "$W/quic-steer.conf" || die "the new list lost the new name (nothing changed)"
grep -q 'udp dport 443 meta mark 0x5e2 redirect to :4400' "$W/quic-steer.nft" || die "the new kernel rule lost the new mark (nothing changed)"
grep -q 'queue flags bypass to 7' "$W/quic-steer.nft" || die "the new kernel rule lost the hold rule (nothing changed)"
cp -p "$ETC/quic-steer.ed.seed" "$ETC/quic-steer.pq.seed" "$ETC/quic-steer.pub" "$W/"
"$BIN/quic-steer" sign "$W" >/dev/null || die "the program refused to sign the new list (nothing changed)"
[ -s "$W/quic-steer.conf.sig" ] || die "no signature was made (nothing changed)"
nft -c -f "$W/quic-steer.nft" || die "this kernel does not accept the new rule (nothing changed)"
say "2/8 new list (new name only) signed by both keys (Ed25519 AND ML-DSA-65), kernel dry run OK"

# 3. backup
B="$BK/oldname-off.$(date -u +%Y%m%d-%H%M%S)"; mkdir -p "$B" && chmod 0700 "$BK" "$B"
cp -p "$ETC/quic-steer.conf" "$ETC/quic-steer.conf.sig" "$ETC/quic-steer.nft" "$B/" || die "backup failed (nothing changed)"
say "3/8 backup: $B"
ARMED="$B"

# 4. install the list, restart the program, it must report ONE name
cp "$W/quic-steer.conf" "$W/quic-steer.conf.sig" "$W/quic-steer.nft" "$ETC/" && perms || die "cannot write the new list"
restart_prog 1 || die "the program did not come up with one name: $(journalctl -u quic-steer --no-pager -o cat 2>/dev/null | tail -2 | tr '\n' ' ')"
say "4/8 program running: $(lastready)"

# 5. kernel rule swapped in one transaction
swap_rules "$ETC/quic-steer.nft" || die "the kernel refused the new rule"
T="$(nft list table inet quic_steer 2>/dev/null)"
echo "$T" | grep -q 'queue flags bypass to 7' || die "hold rule missing in the kernel"
echo "$T" | grep -qi '5e2' || die "the kernel rule does not carry the new mark"
echo "$T" | grep -qi '5e1' && die "the kernel rule still carries the old mark"
[ "$(echo "$T" | grep -c 'redirect to :4400')" = 1 ] || die "the kernel must hold exactly one redirect rule"
for s in anexomail-founder anexomail-desk; do systemctl is-active --quiet "$s" || die "$s is not active"; done
say "5/8 kernel rule loaded (only mark 0x5e2 to the Hub port); founder and Hub services active"

# 6. PROOF: real QUIC first flight from a temporary namespace
SIP="$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1)"
[ -n "$SIP" ] || SIP="$(ip -4 -o addr show scope global | awk '{print $4}' | head -1 | cut -d/ -f1)"
[ -n "$SIP" ] || die "server address not found"
ip netns del "$NS" >/dev/null 2>&1; ip link del "$VETH" >/dev/null 2>&1
ip netns add "$NS" && ip link add "$VETH" type veth peer name vqc0 && ip link set vqc0 netns "$NS" || die "cannot make the proof namespace"
ip addr add 10.213.77.1/30 dev "$VETH" && ip link set "$VETH" up
ip -n "$NS" addr add 10.213.77.2/30 dev vqc0 && ip -n "$NS" link set vqc0 up && ip -n "$NS" link set lo up
ip -n "$NS" route add "$SIP/32" via 10.213.77.1 || die "proof route failed"
probe(){ PROBE_ADDR="$SIP:443" PROBE_NAME="$1" ip netns exec "$NS" "$PROBE" --ignored --nocapture >/dev/null 2>&1; }
waitline(){ local n0="$1"; for i in $(seq 1 80); do [ "$(nlines)" -gt "$n0" ] && return 0; sleep 1; done; return 1; }
n0="$(nlines)"; probe probe.anexomail.com
waitline "$n0" || die "no counter line from quic-steer within 80 s"
A="$(lastline)"; S0="$(field "$A" steered)"; P0="$(field "$A" passed)"
[ "${P0:-0}" -ge 1 ] || die "the other-name flow was not seen as passed ($A)"
say "6/8 another name passes untouched: $A"
n1="$(nlines)"; probe "$OLD"
waitline "$n1" || die "no counter line after the old-name probe"
C="$(lastline)"; S1="$(field "$C" steered)"; P1="$(field "$C" passed)"
[ "${S1:-0}" = "${S0:-0}" ] || die "the OLD name is still steered ($C)"
[ "${P1:-0}" -gt "${P0:-0}" ] || die "the old-name flow was not seen as passed ($C)"
say "7/8 the OLD name is no longer steered (it passes like any other name): $C"
n2="$(nlines)"; probe "$NEW"
waitline "$n2" || die "no counter line after the new-name probe"
D="$(lastline)"; S2="$(field "$D" steered)"
[ "${S2:-0}" -gt "${S1:-0}" ] || die "the NEW Hub name was NOT steered ($D)"
say "8/8 new Hub name steered to the Hub port: $D"
say "DONE 8/8: quic-steer steers only $NEW; the old name is gone from the list and the kernel rule; the list is signed by both keys. Founder and Hub untouched. Rollback: the same line with --back. Send this output to Claude."
