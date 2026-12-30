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
q(){ for t in 1 2 3 4; do o="$(PGCONNECT_TIMEOUT=10 psql "$WORKING_URL" -X -Atq -F ' | ' -c "$1" 2>&1)" && { printf '%s\n' "$o"; return 0; }; sleep 3; done; printf '%s\n' "$o" | head -1 | sed -E 's#at "[^"]*" \([^)]*\)#at <host>#g'; }
q "select 'notice ' || alert_id, state, 'tries ' || tries, coalesce(why, '-'), to_char(queued_at at time zone 'Asia/Karachi', 'DD Mon HH24:MI') from public.attach_vault_mail282 order by id desc limit 6" | cut -c1-200 | sed 's/^/   /'
q "select 'recipients: ' || coalesce(string_agg(address, ', '), 'none') from public.attach_vault_mailto282" | sed 's/^/   /'
q "select 'the Hub address row: ' || coalesce((select local_part || ' kind ' || kind || ' visibility ' || visibility from desk.fadm_address where local_part = 'security'), 'none')" | sed 's/^/   /'
q "select 'direct road: good hellos 24h ' || (j->>'good_24h') || ', direct only ' || (j->>'direct_only') || ', HTTPS road still has the lock doors ' || (j->>'service_road_has_lock_doors') from (select public.attach_vault_direct_state283() j) x" | sed 's/^/   /'
# his 26 Dec 2026 10:18 Supabase Network Restrictions (62.238.98.98/32 and 2a01:4f9:c014:5df6::/64): the newest hellos with their time in PKT,
# so a good hello AFTER the save proves the direct road (IPv6) still reaches the database through the restriction
q "select 'direct road hello at ' || to_char(at at time zone 'Asia/Karachi', 'DD Mon HH24:MI') || ' PKT: ' || outcome from public.attach_vault_direct283 order by at desc limit 3" | sed 's/^/   /'
echo "   the services of this server named anexomail (to find the engine's log):"
systemctl list-units --type=service --no-legend 2>/dev/null | awk '{print $1}' | grep -i anexomail | tr '\n' ' ' | sed 's/^/   /'; echo
echo "   the engine's own key copy lines (last 8, any anexomail service):"
{ for u in $(systemctl list-units --type=service --no-legend 2>/dev/null | awk '{print $1}' | grep -i anexomail); do journalctl -u "$u" --since "-4 hours" --no-pager 2>/dev/null | grep -F "[attvault]"; done
  # the Rust engine runs under pm2 (anexomail-rust): its own log files
  for f in /root/.pm2/logs/anexomail-rust-error.log /root/.pm2/logs/anexomail-rust-out.log; do [ -r "$f" ] && tail -n 4000 "$f" | grep -F "[attvault]"; done; } | tail -8 | cut -c1-220 | sed 's/^/   /'
echo "   does the mail server know the mailbox security@anexomail.com (read only):"
for m in $(postconf -h virtual_mailbox_maps virtual_alias_maps transport_maps 2>/dev/null | tr ', ' '\n\n' | grep -E '^[a-z]+:' ); do printf '   %s -> %s\n' "$m" "$(postmap -q security@anexomail.com "$m" 2>/dev/null || echo 'not found')"; done
echo "   the mail log about security@anexomail.com (last 8, with the time; a mail that waited and was then taken shows status=sent later):"
grep -h "security@anexomail.com" /var/log/mail.log /var/log/maillog 2>/dev/null | grep -E "NOQUEUE|status=" | sed -E 's/^([A-Z][a-z]{2} +[0-9]+ [0-9:]{5}|[0-9-]{10}T[0-9:]{5}).*(NOQUEUE: [a-z]+: RCPT from [^:]*: |status=)/\1 \2/' | tail -8 | cut -c1-200 | sed 's/^/   /'
echo "   mails still waiting for security@ in the mail server: $(postqueue -p 2>/dev/null | grep -c 'security@anexomail.com')"
echo "== done (nothing changed)"
