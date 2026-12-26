#!/usr/bin/env bash
# ANEXOMAIL AWAM, K11.1 ATT-40 (his 25 Dec 2026 21:12 word: "yeh hisa green hai likh do tum tasali kero"; LV-12 "haan hai lekin storage box ka sub account ke liye nahi").
# LOOK ONLY. Changes no setting, no file, no table. Never prints a password, a key, a token or a full database address.
# AD84 v2 (his 25 Dec 21:20 word): the Hub door is STABLE and only reads; asking it never opens an alert and never writes a ledger line.
# Prints:
#   1. the Hub key-copy door AD84: its 18 CHECK rows (the Hub install tail cut this line off) and the state counts the Hub sees
#   2. for LV-12 step (b), Supabase Network Restrictions: this server's own public addresses, and every place on this server
#      that opens a DIRECT database connection (file name + host:port only), so no program is locked out when the restriction is set
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/attach-vault-look.sh) 2>&1 | tail -40
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
REPO="${REPO:-/opt/anexomail-web}"
show(){ git -C "$REPO" show "origin/main:$1"; }

echo "== 1. Hub key-copy door AD84 (CHECK rows, every row must end in t)"
S="$(mktemp)"; show docs/claude/anexomail-command-center/admin-desk/sql/checks/AD84-check.sql >"$S"
OUT="$(psql "$WORKING_URL" -X -Atq -F '|' -f "$S" 2>&1)"; rm -f "$S"
printf '%s\n' "$OUT" | cut -c1-160 | sed 's/^/   /'
T="$(printf '%s\n' "$OUT" | grep -c '|t$')"; F="$(printf '%s\n' "$OUT" | grep -c '|f$')"
if [ "$T" -ge 18 ] && [ "$F" = 0 ]; then echo "   PROOF key copy door (AD84): cp.attach_vault is in the awam database, CHECK $T of $T true"
else echo "   PROOF key copy door (AD84): NOT PROVEN (true $T, false $F)"; fi
echo "   what the Hub sees now (counts and states only):"
psql "$WORKING_URL" -X -Atq -c "select 'outcome=' || (j->>'outcome') || ' copy=' || coalesce(j->'census'->>'copy_current','?') || ' machine=' || coalesce(j->'census'->>'machine_live','?') || ' open_alerts=' || coalesce(j->'census'->>'alerts_open','?') || ' ledger_ok=' || coalesce(j->'census'->>'ledger_ok','?') from (select cp.attach_vault() j) x" 2>&1 | cut -c1-200 | sed 's/^/   /'

echo "   second channel (AD85): compare this number and mark with the key copy card in the Security Vault:"
psql "$WORKING_URL" -X -Atq -c "select cp.key_copy_look85()" 2>&1 | cut -c1-240 | sed 's/^/   /'

echo "== 2. LV-12 step (b) inventory: this server's public addresses"
ip -o -4 addr show scope global 2>/dev/null | awk '{print "   IPv4 " $4 " on " $2}'
ip -o -6 addr show scope global 2>/dev/null | awk '{print "   IPv6 " $4 " on " $2}'
echo "== 2b. places on this server with a direct database address (host:port only, never the password)"
for f in /etc/anexomail/*.env /etc/anexomail*/*.env /etc/anexomail*/db.url /opt/anexomail*/.env /opt/anexomail*/*/.env; do
  [ -r "$f" ] || continue
  grep -oE 'postgres(ql)?://[^[:space:]"'"'"']+' "$f" 2>/dev/null | sed -E 's#^postgres(ql)?://(.*@)?([^/?@]+).*#\3#' | sort -u | while read -r hp; do echo "   $f -> $hp"; done
done | sort -u
echo "== 2c. how the database name answers from here (IPv4 and IPv6 both matter for the restriction)"
H="$(printf '%s' "$WORKING_URL" | sed -E 's#^postgres(ql)?://(.*@)?([^:/?@]+).*#\3#')"
getent ahosts "$H" 2>/dev/null | awk '{print $1}' | sort -u | sed 's/^/   /'
echo "== 3. the key copy notices to security@anexomail.com (his 26 Dec 2026 06:29 word): newest 6, state, tries and the last reason (no mail text)"
psql "$WORKING_URL" -X -Atq -F ' | ' -c "select 'notice ' || alert_id, state, 'tries ' || tries, coalesce(why, '-'), to_char(queued_at at time zone 'Asia/Karachi', 'DD Mon HH24:MI') from public.attach_vault_mail282 order by id desc limit 6" 2>&1 | cut -c1-200 | sed 's/^/   /'
psql "$WORKING_URL" -X -Atq -c "select 'recipients: ' || coalesce(string_agg(address, ', '), 'none') from public.attach_vault_mailto282" 2>&1 | sed 's/^/   /'
echo "   the engine's own lines about the notices (last 6):"
journalctl -u anexomail-rust --since "-3 hours" --no-pager 2>/dev/null | grep -E "key copy notice|attvault\] (direct road|server size|storage size|copy to the next)" | tail -6 | cut -c1-220 | sed 's/^/   /'
echo "   does the mail server know the mailbox security@anexomail.com (read only):"
for m in $(postconf -h virtual_mailbox_maps virtual_alias_maps 2>/dev/null | tr ', ' '\n\n' | grep -E '^[a-z]+:' ); do printf '   %s -> %s\n' "$m" "$(postmap -q security@anexomail.com "$m" 2>/dev/null || echo 'not found')"; done
postconf -h mydestination virtual_mailbox_domains 2>/dev/null | sed 's/^/   postfix: /' | cut -c1-200
echo "== done (nothing changed)"
