#!/usr/bin/env bash
echo "CLOSED (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS FR-8): this script belongs to the time of two Hub names. The old name is ended for ever (AD66 retired it in the database), so running it again would be a mistake. Nothing was changed."; exit 3   # FR-8 CLOSED
# ITEM A STEP 2 (5 Dec 2026, SIDE: ADMIN DESK (RESOLUTION HUB)): tell browsers the Hub host speaks HTTP/3 on udp 443 (quic-steer carries it to the Hub).
# Changes ONE header line inside the admindesk block of the Caddyfile (h3=":4400" -> h3=":443"). Backup, validate, reload, proof, auto-rollback.
# Founder, Hub program and awam are NOT touched. Rollback by hand: bash <this script> --back
set -u
CF="${CF:-/etc/caddy/Caddyfile}"; BK="${BK:-/root/caddy-backups}"; H="${H:-admindesk.anexomail.com}"
say(){ echo "hub-altsvc: $*"; }
rb(){ cp -a "$1" "$CF" && systemctl reload caddy; say "ROLLED BACK to $1"; exit 1; }
[ -f "$CF" ] || { say "STOP: $CF not found"; exit 1; }
if [ "${1:-}" = "--back" ]; then
  L="$(ls -1t "$BK"/Caddyfile.altsvc443.* 2>/dev/null | head -1)"; [ -n "$L" ] || { say "no backup found"; exit 1; }
  cp -a "$L" "$CF" && caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 && systemctl reload caddy && say "restored $L" && exit 0; say "restore failed"; exit 1
fi
ST="$(systemctl is-active quic-steer 2>/dev/null)"; [ "$ST" = active ] || { say "STOP: quic-steer is not active ($ST), nothing changed"; exit 1; }
if awk '/^admindesk\.anexomail\.com[[:space:]]*\{/{i=1} i&&/Alt-Svc.*h3=":443"/{f=1} i&&/^\}/{i=0} END{exit !f}' "$CF"; then say "already h3=:443 in the admindesk block, nothing changed"; exit 0; fi
awk '/^admindesk\.anexomail\.com[[:space:]]*\{/{i=1} i&&/Alt-Svc.*h3=":4400"/{f=1} i&&/^\}/{i=0} END{exit !f}' "$CF" || { say "STOP: no Alt-Svc h3=:4400 line in the admindesk block, nothing changed"; exit 1; }
mkdir -p "$BK"; B="$BK/Caddyfile.altsvc443.$(date +%Y%m%d-%H%M%S)"; cp -a "$CF" "$B"; say "1/4 backup: $B"
awk '/^admindesk\.anexomail\.com[[:space:]]*\{/{i=1} i&&/Alt-Svc/{sub(/h3=":4400"/,"h3=\":443\"")} i&&/^\}/{i=0} {print}' "$B" >"$CF.new" && cp "$CF.new" "$CF" && rm -f "$CF.new"
caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 || { say "FAIL: caddy validate"; rb "$B"; }
say "2/4 caddy validate OK"
systemctl reload caddy || { say "FAIL: reload"; rb "$B"; }
sleep 2
AS="$(curl -sI --max-time 10 "https://$H/" | grep -i '^alt-svc' | tr -d '\r')"; say "3/4 alt-svc now: $AS"
case "$AS" in *':443"'*) ;; *) say "FAIL: header not as expected"; rb "$B";; esac
for u in anexomail-founder anexomail-desk quic-steer; do [ "$(systemctl is-active $u 2>/dev/null)" = active ] || { say "FAIL: $u not active"; rb "$B"; }; done
say "4/4 DONE. Browsers are told h3 on udp 443 for the Hub host. Founder and Hub untouched. Rollback: bash $0 --back"
