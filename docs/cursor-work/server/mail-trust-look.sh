#!/usr/bin/env bash
# ANEXOMAIL — READ ONLY proof of the footer promises "Mail trust: MTA-STS · DMARC (RFC 9989)" (DANE parked by his 24 Dec 2026 09:30 word) and "PostgreSQL 16" (his 24 Dec 2026 07:39 word: SABIT KERO).
# Changes NOTHING. Prints: the PostgreSQL version of the live database, the E273 package matrix, what anexomail.com publishes in DNS (MTA-STS TXT, TLS-RPT TXT,
# DMARC, MX), whether its answers are DNSSEC-validated (AD flag), the TLSA record of the mail server and whether it equals the key the mail server really uses,
# and the policy file as a sending server would fetch it. Never a key, token or password.
set -uo pipefail
# the same way sql-run.sh reads it (the file is sourced; a grep missed an export line on 24 Dec 2026)
[ -r /etc/anexomail/sync.env ] && { set +u; . /etc/anexomail/sync.env 2>/dev/null; set -u; } || true
D="${DOMAIN:-anexomail.com}"; MX="${MXHOST:-mail.anexomail.com}"
echo "== 1) database"
if [ -n "${WORKING_URL:-}" ] && command -v psql >/dev/null; then
  psql "$WORKING_URL" -X -Atq -c "select 'PostgreSQL ' || current_setting('server_version') || '  (server_version_num ' || current_setting('server_version_num') || ', footer promise 16: ' || case when current_setting('server_version_num')::int >= 160000 then 'KEPT' else 'NOT KEPT' end || ')'" 2>&1 | cut -c1-200
  psql "$WORKING_URL" -X -Atq -F ' | ' -c "select plan, 'MTA-STS ' || case when mta_sts then 'yes' else 'no' end, 'TLS reports ' || case when tls_rpt then 'yes' else 'no' end, 'DANE ' || dane, 'lock ' || case when pqc_lock then 'yes' else 'no' end from public.mail_trust_packages273 order by rank" 2>&1 | sed 's/^/   /' | cut -c1-200
else echo "   (WORKING_URL ya psql nahi mila)"; fi
echo "== 2) DNS of $D (the server's own resolver)"
for q in "_mta-sts.$D TXT" "_smtp._tls.$D TXT" "_dmarc.$D TXT" "$D MX" "mta-sts.$D A"; do set -- $q; printf '   %-28s %s\n' "$1 $2" "$(dig +short "$1" "$2" 2>/dev/null | tr '\n' ' ' | cut -c1-150)"; done
ad="$(dig +dnssec "$D" MX 2>/dev/null | grep -E '^;; flags:' | grep -c ' ad')"; echo "   DNSSEC validated (AD flag on the MX answer): $( [ "$ad" -ge 1 ] && echo yes || echo no )"
echo "== 3) DANE of $MX (PARKED by his 24 Dec 2026 09:30 word until his own Swiss server; shown for the record only)"
TL="$(dig +short "_25._tcp.$MX" TLSA 2>/dev/null | tr 'A-F' 'a-f' | tr -d ' ' )"; echo "   TLSA published: ${TL:-none}"
CERT="$(postconf -h smtpd_tls_cert_file 2>/dev/null)"
if [ -n "$CERT" ] && [ -r "$CERT" ]; then
  K="$(openssl x509 -in "$CERT" -pubkey -noout 2>/dev/null | openssl pkey -pubin -outform der 2>/dev/null | sha256sum | cut -c1-64)"
  echo "   the mail server's key now: 3 1 1 $K"
  case "$TL" in *"311$K"*) echo "   => the published TLSA matches the live key";; "") echo "   => no TLSA yet (DANE is parked; nothing to do)";; *) echo "   !! the published TLSA does NOT match the live key";; esac
else echo "   (postfix certificate not readable here)"; fi
echo "== 4) the policy file, as a sending server fetches it (no redirect)"
code="$(curl -s -m 10 -o /tmp/mtasts.$$ -w '%{http_code} %{content_type}' --max-redirs 0 "https://mta-sts.$D/.well-known/mta-sts.txt" 2>/dev/null)"; echo "   https://mta-sts.$D/.well-known/mta-sts.txt => ${code:-000}"
[ -s /tmp/mtasts.$$ ] && sed 's/\r$//; s/^/     /' /tmp/mtasts.$$ | head -8; rm -f /tmp/mtasts.$$
lc="$(curl -s -m 10 -o /dev/null -w '%{http_code}' -H "Host: mta-sts.$D" http://127.0.0.1:3200/.well-known/mta-sts.txt 2>/dev/null)"; echo "   engine (local) => ${lc:-000}"
# why a 404: our own door answers 404 with "cache-control: no-store"; a 404 WITHOUT it means the route is not in the installed engine
cc="$(curl -s -m 10 -D - -o /dev/null -H "Host: mta-sts.$D" http://127.0.0.1:3200/.well-known/mta-sts.txt 2>/dev/null | tr -d '\r' | grep -i '^cache-control:' | head -1)"
echo "   engine route: $( [ -n "$cc" ] && echo "present ($cc)" || echo "NOT in the installed engine (no cache-control on the 404)")"
grep -qs 'mtasts_glue::serve' /opt/anexomail-rust/src/main.rs && echo "   installed main.rs carries the mta-sts route: yes" || echo "   installed main.rs carries the mta-sts route: NO"
if [ -n "${WORKING_URL:-}" ] && command -v psql >/dev/null; then
  echo "   database answer for $D: $(psql "$WORKING_URL" -X -Atq -c "select (public.mail_trust_policy_for273('$D')) - 'text' - 'sha512'" 2>&1 | cut -c1-200)"
fi
command -v pm2 >/dev/null && { echo "   engine log lines (mtasts):"; pm2 logs anexomail-rust --nostream --lines 400 2>/dev/null | grep -a '\[mtasts\]' | tail -5 | cut -c1-200 | sed 's/^/     /'; }
echo "DONE (read only, nothing changed)"
