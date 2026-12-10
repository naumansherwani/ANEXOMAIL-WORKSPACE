#!/bin/bash
# P6 AW-R52-C READ-ONLY LOOK (his order 11 Dec 2026: two read-only commands first). Changes NOTHING, prints no key, token or password.
# Question it answers: what does the awam site (anexomail.com) really speak today? Who owns port 443 (TCP and UDP), which Caddy,
# which TLS settings Caddy has for the awam name, which TLS version, cipher and key exchange a client really gets, is AES-128 refused,
# is TLS 1.2 refused, is the post-quantum group X25519MLKEM768 accepted, does HTTP/3 answer, what the DNS HTTPS record says, firewall UDP 443.
# The answers decide the P6 plan (Caddy cannot pin TLS 1.3 to AES-256 only: the Go library fixes those suites; the repo plan for that is K5b, the Rust terminator).
H="${HOST:-anexomail.com}"; PORT="${TLS_PORT:-443}"; T=7
say() { printf '%s\n' "$*"; }
OSSL="$(openssl version 2>/dev/null | head -1)"
say "== 1/8 who owns 443 (tcp and udp)"
ss -tulnp 2>/dev/null | grep -E ':443\b' | awk '{print $1, $5, $7}' | head -8 || true
say "== 2/8 caddy"
(caddy version 2>/dev/null | head -1) || say "caddy: version not readable"
systemctl is-active caddy 2>/dev/null | sed 's/^/caddy service: /' || true
say "== 3/8 Caddyfile lines about TLS and protocols (names and settings only)"
CF=/etc/caddy/Caddyfile
if [ -r "$CF" ]; then
  grep -nE '^[a-zA-Z0-9.*,: -]+\{|protocols|ciphers|curves|tls_|servers|strict_sni|experimental_http3|h3' "$CF" 2>/dev/null | grep -viE 'key|token|secret|password|api' | head -40
else
  say "Caddyfile not readable here ($CF)"
fi
say "== 4/8 what a client really gets (openssl: $OSSL)"
probe() { # $1 = label, rest = openssl flags
  local label="$1"; shift
  local out; out="$(echo | timeout $T openssl s_client -connect "$H:$PORT" -servername "$H" "$@" 2>&1)"
  if echo "$out" | grep -qE 'Cipher is [A-Z]|Cipher    : [A-Z]' && ! echo "$out" | grep -qE 'Cipher is \(NONE\)|Cipher    : 0000'; then
    say "$label: ACCEPTED -> $(echo "$out" | grep -E '^ *Protocol|Cipher is|Cipher    :|Negotiated TLS1.3 group|Server Temp Key' | tr -s ' ' | tr '\n' ';' | cut -c1-230)"
  else
    say "$label: refused or no answer"
  fi
}
probe "default client      " -tls1_3
probe "TLS 1.3 AES-128 only" -tls1_3 -ciphersuites TLS_AES_128_GCM_SHA256
probe "TLS 1.3 AES-256 only" -tls1_3 -ciphersuites TLS_AES_256_GCM_SHA384
probe "TLS 1.2             " -tls1_2
probe "post-quantum group  " -tls1_3 -groups X25519MLKEM768
say "== 5/8 HTTP/3 and the alt-svc advert"
if curl --version 2>/dev/null | grep -qi http3; then
  timeout $T curl -sI --http3-only -m $T "https://$H/" 2>&1 | head -3 | sed 's/^/h3: /'
else
  say "h3: this curl has no HTTP/3 (not a server fault)"
fi
timeout $T curl -sI -m $T "https://$H/" 2>&1 | grep -iE '^HTTP/|^alt-svc' | head -3 | sed 's/^/h2: /'
say "== 6/8 DNS HTTPS record (RFC 9460) for $H"
R="$( (dig +short HTTPS "$H" 2>/dev/null || host -t type65 "$H" 2>/dev/null) | head -3)"; say "${R:-<none>}"
say "== 7/8 firewall for UDP 443"
(ufw status 2>/dev/null | grep -E '443' | head -4; iptables -S 2>/dev/null | grep -E 'udp.*443' | head -3) || true
say "== 8/8 what this means for his footer promise P2 (HTTP/3, TLS 1.3 AES-256-GCM, X25519MLKEM768)"
say "Promise P2 is DELIVERED only if: HTTP/3 answers AND AES-128 is refused AND TLS 1.2 is refused AND the post-quantum group is accepted. Read the lines above."
say "DONE: read only, nothing was changed"
