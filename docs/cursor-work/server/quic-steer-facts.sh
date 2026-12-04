#!/bin/bash
# READ ONLY. Item A, step 1: the facts of his server before quic-steer is installed (PORT RED LINE).
# Changes nothing: no rule, no file, no service, no port. Prints no secret, no address of a visitor.
# The nft check below is a DRY RUN (nft -c): the kernel checks the rules and throws them away.
REPO=${REPO:-/opt/anexomail-web}
echo "== 1 listeners now (udp and tcp, with the program name)"
ss -tulpn 2>/dev/null | awk 'NR==1 || /:(80|443|4400|18443|3200|3443|3501)[[:space:]]/' | cut -c1-150
echo "== 2 kernel pieces quic-steer needs (queue, conntrack, redirect)"
for m in nfnetlink_queue nf_conntrack nft_redir nft_nat nft_queue xt_NFQUEUE; do
  if grep -q "^$m " /proc/modules 2>/dev/null; then echo "loaded     $m"
  elif [ -d "/sys/module/$m" ]; then echo "built-in   $m"
  else echo "not loaded $m"; fi
done
ls /proc/net/netfilter 2>/dev/null | tr '\n' ' '; echo
echo "== 3 existing firewall tables (names only)"
nft list tables 2>&1 | head -20
iptables --version 2>&1 | head -1
echo "== 4 DRY RUN of the quic-steer kernel rules (nothing is applied)"
T=$(mktemp); trap 'rm -f "$T"' EXIT
if git -C "$REPO" show origin/main:resolution-hub/quic-steer.nft > "$T" 2>/dev/null; then
  if nft -c -f "$T" 2>&1 | head -5 | grep -q .; then echo "DRY RUN FAILED:"; nft -c -f "$T" 2>&1 | head -5
  else echo "DRY RUN OK: the kernel accepts the quic-steer rules"; fi
else echo "could not read resolution-hub/quic-steer.nft from $REPO (run git fetch first)"; fi
echo "== 5 firewall: udp 443 and udp 4400 allowed?"
ufw status 2>&1 | grep -E "^(Status|443|4400)" | head -6
echo "== 6 services and users"
for s in anexomail-founder anexomail-desk caddy; do printf "%s: " "$s"; systemctl is-active "$s" 2>&1 | head -1; done
id quic-steer 2>&1 | head -1
ls -d /opt/quic-steer /etc/quic-steer 2>&1 | head -2
echo "== 7 build tools for the install"
cargo --version 2>&1 | head -1
echo "== 8 does udp 443 reach the founder only (no redirect rule of ours yet)"
nft list ruleset 2>/dev/null | grep -c quic_steer | sed 's/^/quic_steer tables found: /'
echo "DONE read-only"
