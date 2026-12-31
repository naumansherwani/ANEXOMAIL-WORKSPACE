#!/usr/bin/env bash
# AW-CLOSED-COUNTRIES, THE WALL IN THE KERNEL UNDER ATTACK. SANDBOX ONLY, never his server: the real engine signs, the real country_wall.py checks, the real kernel drops,
# in two network rooms of their own (a server and a stranger). Usage: wall.sh <engine program> <scratch database with E294> <openssl 3.5 or newer>
set -u
ENG="$1"; BASE="$2"; export OPENSSL="$3"; HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../../../.." && pwd)"; W=/var/tmp/wallatk; DB=wallatk_$$; cd "$ROOT"
FILES="server/rust/wallx_core.rs server/rust/wallx_glue.rs docs/cursor-work/sql/E296_closed_countries_wall.sql docs/cursor-work/server/country_wall.py docs/cursor-work/server/closed-attack/wall.sh docs/cursor-work/server/closed-attack/wall_hack.py"
for f in $FILES; do case "$f" in *.rs) [ "$f" -nt "$ENG" ] && { echo "FAIL | the engine program is older than $f"; exit 2; };; esac; done
for p in 3200 54388 54325; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null && { echo "FAIL | port $p is in use"; exit 2; }; done
rm -rf $W; mkdir -p $W/{wall,keys,wimse,units,lib,reg}; chmod 755 $W; chmod 700 $W/wall; P="runuser -u postgres --"; $P createdb -T "$BASE" $DB || exit 2
S=; E=; trap 'kill $S $E 2>/dev/null; ip netns pids cwA 2>/dev/null | xargs -r kill 2>/dev/null; ip netns pids cwB 2>/dev/null | xargs -r kill 2>/dev/null; ip netns del cwA 2>/dev/null; ip netns del cwB 2>/dev/null; $P dropdb --if-exists --force $DB 2>/dev/null' EXIT
cp docs/cursor-work/sql/E295_signup_flow.sql docs/cursor-work/sql/E296_closed_countries_wall.sql $W/; chmod a+r $W/*.sql
for f in E295_signup_flow E296_closed_countries_wall; do $P psql -X -q -v ON_ERROR_STOP=1 -d $DB -f $W/$f.sql >$W/install.log 2>&1 || { tail -3 $W/install.log; exit 1; }; done
export STANDIN_DOORS='^closed_[a-z_]+296$'
python3 "$HERE/../deal-attack/standin.py" $DB 54388 54325 $W/standin.log $W/box.jsonl >$W/standin.err 2>&1 & S=$!
( cd $W && COUNTRY_WALL_DIR=$W/wall SUPABASE4_URL=http://127.0.0.1:54388 SUPABASE4_SERVICE_ROLE_KEY=test ANEXO_ANSWER_KEY_DIR=$W/keys FOUNDER_EMAILS=f@founder.test WIMSE_DIR=$W/wimse MAIL_SMTP_PORT=54325 WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off TRUST_WRITER=off SSHWATCH=off exec "$ENG" >$W/engine.log 2>&1 ) & E=$!
for i in $(seq 40); do (exec 3<>/dev/tcp/127.0.0.1/3200) 2>/dev/null && break; sleep 1; done
curl -s http://127.0.0.1:3200/rpc/answer-keys > $W/answer-keys.json
ip netns add cwA && ip netns add cwB && ip link add va netns cwA type veth peer name vb netns cwB || exit 2
A="ip netns exec cwA"; B="ip netns exec cwB"
[ -e /proc/net/if_inet6 ] && V6=1 || V6=
$A ip link set lo up; $B ip link set lo up; $A ip link set va up; $B ip link set vb up
$A ip addr add 62.238.98.98/32 dev va; [ $V6 ] && $A ip -6 addr add 2a01:4f9:c014:5df6::1/128 dev va nodad; $A ip route add default dev va; [ $V6 ] && $A ip -6 route add default dev va
for a in 5.0.0.5 2.52.0.5 175.45.176.5 149.54.0.5 9.9.9.9 82.102.224.5 182.178.5.5; do $B ip addr add $a/32 dev vb; done
[ $V6 ] && $B ip -6 addr add 2a00:a040::5/128 dev vb nodad; [ $V6 ] && $B ip -6 addr add 2606:4700::5/128 dev vb nodad; $B ip route add default dev vb; [ $V6 ] && $B ip -6 route add default dev vb
python3 "$HERE/wall_hack.py" $DB $W | tee $W/run.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' $W/run.log; sha256sum $FILES; } > docs/claude/state/CLOSED-WALL-RECEIPT.txt
exit "$RC"
