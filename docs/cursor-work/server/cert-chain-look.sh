#!/usr/bin/env bash
# ANEXOMAIL K11.2 K2-17..K2-24 (his 26 Dec 2026 11:50 and 27 Dec 2026 01:24 words: "YEH SAB SE DUNIYA KA LAST JO SIRF ABHI AYA HAI WOH WALA
# CERTIFICATE ANEXOMAIL KO MILNA HAI"; "her new world main jo bhi naya aye ga seedha security@anexomail.com pe alert aye ga").
# LOOK ONLY. Changes no setting, no file, no record. Never prints a key, a password or a token.
# It gives the facts that the next certificate steps need, so no Caddy line is written by a guess:
#   1. the CAA records of anexomail.com as the world sees them (K2-20) and as this server's resolver sees them
#   2. Caddy's version (ACME profiles such as shortlived need Caddy 2.10 or newer) and how its issuers are set
#   3. Caddy's Let's Encrypt account address (only the account URL, which is public; for the CAA accounturi of RFC 8657, K2-22)
#   4. each served name: issuer, leaf key type and size, days left (K2-17, K2-19)
#   5. the mail server certificate: issuer and key (CAA also binds it)
#   6. any wildcard certificate in Caddy's store (decides issuewild)
#   7. the Let's Encrypt production profiles today (K2-23: shortlived, tlsserver; mtcshortlived = Merkle Tree Certificates)
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/cert-chain-look.sh) 2>&1 | tail -60
set -uo pipefail
D=anexomail.com
NAMES="anexomail.com www.anexomail.com anexochat.anexomail.com commandcenteros.anexomail.com mta-sts.anexomail.com openpgpkey.anexomail.com mail.anexomail.com"

echo "== 1. CAA of $D"
for R in 1.1.1.1 9.9.9.9; do
  printf '   via %s: ' "$R"; dig +short CAA "$D" @"$R" 2>/dev/null | tr '\n' ';' ; echo
done
printf '   via this server: '; dig +short CAA "$D" 2>/dev/null | tr '\n' ';'; echo

echo "== 2. Caddy"
command -v caddy >/dev/null && caddy version 2>/dev/null | head -1 | sed 's/^/   version /'
CF=/etc/caddy/Caddyfile
if [ -r "$CF" ]; then
  echo "   issuer, key_type, profile, on_demand lines in $CF:"
  grep -nE '^\s*(acme_ca|issuer|key_type|profile|on_demand|email|cert_issuer|acme_eab)\b' "$CF" 2>/dev/null | cut -c1-120 | sed 's/^/     /' || true
  grep -qE 'key_type' "$CF" || echo "     (no key_type line: Caddy uses its default, ECDSA P-256)"
fi

echo "== 3. Caddy ACME accounts (account URL only)"
for base in /var/lib/caddy/.local/share/caddy /root/.local/share/caddy /home/caddy/.local/share/caddy; do
  [ -d "$base/acme" ] || continue
  for f in "$base"/acme/*/users/*/*.json; do
    [ -r "$f" ] || continue
    ca="$(echo "$f" | sed -E 's#.*/acme/([^/]+)/users/.*#\1#')"
    loc="$(grep -oE '"location"\s*:\s*"[^"]+"' "$f" | sed -E 's/.*"(https[^"]+)"/\1/')"
    echo "   $ca -> ${loc:-no location}"
  done
done

echo "== 4. served names: issuer | leaf key | days left"
for n in $NAMES; do
  P="$(timeout 8 openssl s_client -connect "$n:443" -servername "$n" </dev/null 2>/dev/null | openssl x509 -noout -issuer -enddate -text 2>/dev/null)"
  if [ -z "$P" ]; then echo "   $n: no answer on 443"; continue; fi
  iss="$(printf '%s\n' "$P" | sed -n 's/^issuer=.*CN *= *//p' | head -1)"
  key="$(printf '%s\n' "$P" | grep -oE 'Public Key Algorithm: [^ ]+|Public-Key: \([0-9]+ bit\)|ASN1 OID: [a-z0-9]+|NIST CURVE: [^ ]+' | tr '\n' ' ')"
  end="$(printf '%s\n' "$P" | sed -n 's/^notAfter=//p')"
  left=$(( ( $(date -d "$end" +%s 2>/dev/null || echo 0) - $(date +%s) ) / 86400 ))
  echo "   $n: $iss | $key| $left days"
done

echo "== 5. mail server certificate"
if command -v postconf >/dev/null; then
  C="$(postconf -h smtpd_tls_cert_file 2>/dev/null)"
  [ -n "$C" ] && [ -r "$C" ] && openssl x509 -in "$C" -noout -issuer -enddate 2>/dev/null | sed 's/^/   /'
  [ -n "$C" ] && [ -r "$C" ] && openssl x509 -in "$C" -noout -text 2>/dev/null | grep -oE 'Public-Key: \([0-9]+ bit\)|NIST CURVE: [^ ]+' | head -2 | sed 's/^/   /'
fi

echo "== 5b. who else asks for certificates (K2-22: the CAA may name only accounts that really issue)"
for t in certbot acme.sh lego dehydrated; do command -v "$t" >/dev/null 2>&1 && echo "   $t is installed"; done
[ -d /etc/letsencrypt/accounts ] && echo "   certbot accounts: $(find /etc/letsencrypt/accounts -name regr.json 2>/dev/null | wc -l); live names: $(ls /etc/letsencrypt/live 2>/dev/null | grep -v README | tr '\n' ' ')" || echo "   no certbot accounts"
if [ -n "${C:-}" ] && [ -r "${C:-/nonexistent}" ]; then
  FP="$(openssl x509 -in "$C" -noout -fingerprint -sha256 2>/dev/null)"; HIT=""
  for f in $(find /var/lib/caddy/.local/share/caddy/certificates /root/.local/share/caddy/certificates -name '*.crt' 2>/dev/null); do
    [ "$(openssl x509 -in "$f" -noout -fingerprint -sha256 2>/dev/null)" = "$FP" ] && HIT="$(basename "$f")"
  done
  echo "   mail server certificate file: $C; the same certificate in Caddy's store: ${HIT:-NO}"
fi
for f in $(find /var/lib/caddy/.local/share/caddy/acme /root/.local/share/caddy/acme -path '*letsencrypt*' -path '*users*' -name '*.json' 2>/dev/null); do
  echo "   Let's Encrypt account $(grep -oE 'acct/[0-9]+' "$f" | head -1): last change $(date -r "$f" +%F), contact $(grep -oE 'mailto:[^"]+' "$f" | head -1 | grep . || echo none)"
done

echo "== 6. wildcard certificates in Caddy's store"
W=0
for base in /var/lib/caddy/.local/share/caddy /root/.local/share/caddy; do
  [ -d "$base/certificates" ] || continue
  W=$(( W + $(find "$base/certificates" -maxdepth 2 -type d -name 'wildcard_*' 2>/dev/null | wc -l) ))
done
echo "   wildcard folders: $W (0 = issuewild \";\" can forbid wildcards safely)"

echo "== 7. Let's Encrypt production profiles today"
timeout 10 curl -fsS https://acme-v02.api.letsencrypt.org/directory 2>/dev/null \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); p=d.get("meta",{}).get("profiles",{}); [print("   "+k+": "+str(v)[:110]) for k,v in p.items()] or print("   no profiles listed")' \
  || echo "   could not read the directory"
echo "== 8. web security headers each name sends (K2-25)"
for n in anexomail.com anexochat.anexomail.com commandcenteros.anexomail.com; do
  H="$(timeout 10 curl -sSI "https://$n/" 2>/dev/null | tr -d '\r')"
  for k in strict-transport-security content-security-policy x-content-type-options referrer-policy permissions-policy cross-origin-opener-policy; do
    v="$(printf '%s\n' "$H" | grep -i "^$k:" | head -1 | cut -d: -f2- | cut -c1-70)"
    echo "   $n $k:${v:- MISSING}"
  done
done
printf '   http to https redirect: '; timeout 8 curl -sS -o /dev/null -w '%{http_code} -> %{redirect_url}\n' "http://$D/" 2>/dev/null || echo "no answer"
printf '   DNSSEC (DS at the parent): '; dig +short DS "$D" 2>/dev/null | head -1 | grep . || echo "none"
echo "== done (nothing changed)"
