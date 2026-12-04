#!/bin/bash
# ROLLBACK in one step: the Hub page goes back to HTTP/2 exactly as before.
# Removes only quic-steer's own table and stops only quic-steer's own unit.
nft delete table inet quic_steer 2>/dev/null
iptables -t mangle -D PREROUTING -p udp --dport 443 -m conntrack --ctstate NEW -j NFQUEUE --queue-num 7 --queue-bypass 2>/dev/null
systemctl stop quic-steer-rules 2>/dev/null
systemctl stop quic-steer 2>/dev/null
systemctl disable quic-steer-rules quic-steer 2>/dev/null
echo "quic-steer is off: rules removed, unit stopped. Founder and Hub were never touched."
