#!/bin/bash
# SANDBOX proof of quic-steer on two network namespaces (never run on the real server).
# srv = the server (founder-like echo on udp 443, Hub-like echo on udp 4400, quic-steer),
# cli = a client sending the first flight of a real QUIC client for a given name.
# Needs root, nft, iproute2, a built quic-steer and the probe test binary.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; B="$HERE/target/release/quic-steer"
PROBE="$1"; W="$(mktemp -d)"
cleanup(){ pkill -f "$W/echo.py" 2>/dev/null; pkill -f "quic-steer run $W" 2>/dev/null; ip netns del qsrv 2>/dev/null; ip netns del qcli 2>/dev/null; }
trap cleanup EXIT; cleanup
ip netns add qsrv; ip netns add qcli
ip link add vs type veth peer name vc; ip link set vs netns qsrv; ip link set vc netns qcli
ip -n qsrv addr add 10.9.0.1/24 dev vs; ip -n qsrv link set vs up; ip -n qsrv link set lo up
ip -n qcli addr add 10.9.0.2/24 dev vc; ip -n qcli link set vc up; ip -n qcli link set lo up
cat > "$W/echo.py" <<'PY'
import socket,sys,time
name,port,out=sys.argv[1],int(sys.argv[2]),sys.argv[3]
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind(("0.0.0.0",port))
f=open(out,"a",buffering=1)
while True:
    d,a=s.recvfrom(4000); f.write("%s got %d bytes from %s:%d\n"%(name,len(d),a[0],a[1])); s.sendto(b"x",a)
PY
ip netns exec qsrv python3 "$W/echo.py" founder 443 "$W/log" & ip netns exec qsrv python3 "$W/echo.py" hub 4400 "$W/log" &
printf 'host admindesk.anexomail.com 0x5e1\n' > "$W/quic-steer.conf"
"$B" keygen "$W" >/dev/null; "$B" sign "$W" >/dev/null
ip netns exec qsrv "$B" run "$W" 2> "$W/steer.log" &
sleep 1
# This sandbox kernel has no nft_queue, but it has the same netlink queue through xt_NFQUEUE:
# the hold step is its iptables-legacy twin (same queue 7, same bypass flag); the redirect
# chain is the production nft file unchanged. On the real server the hold chain of the nft
# file is used as written (checked there first with a dry run).
python3 - "$HERE/quic-steer.nft" > "$W/steer-sandbox.nft" <<'PY'
import sys,re
s=open(sys.argv[1]).read()
s=re.sub(r"\tchain hold \{.*?\n\t\}\n","",s,flags=re.S)
print(s)
PY
ip netns exec qsrv nft -f "$W/steer-sandbox.nft" || { echo "NFT RULES FAILED"; exit 1; }
ip netns exec qsrv iptables-legacy -t mangle -A PREROUTING -p udp --dport 443 -m conntrack --ctstate NEW -j NFQUEUE --queue-num 7 --queue-bypass || { echo "HOLD RULE FAILED"; exit 1; }
send(){ PROBE_ADDR=10.9.0.1:443 PROBE_NAME="$1" ip netns exec qcli "$PROBE" --ignored --nocapture >/dev/null 2>&1; sleep 0.5; }
: > "$W/log"; send admindesk.anexomail.com; echo "--- name admindesk.anexomail.com (Hub):"; sort "$W/log" | uniq -c
: > "$W/log"; send founder.anexomail.com;    echo "--- name founder.anexomail.com (founder):"; sort "$W/log" | uniq -c
: > "$W/log"; ip netns exec qsrv pkill -f "quic-steer run $W"; sleep 0.5; send admindesk.anexomail.com
echo "--- steering program STOPPED, Hub name (must fail open to the founder, never dropped):"; sort "$W/log" | uniq -c
echo "--- steer log:"; cat "$W/steer.log" | head -5
