#!/bin/bash
# P6 AW-R52-C READ-ONLY LOOK (his order 11 Dec 2026: read-only look first). Changes NOTHING, prints no key, token or password.
# Question it answers: what does the awam site (anexomail.com) really speak today? Who owns the front ports (80, 443, 8443, 3200, 18443),
# which Caddy, which TLS settings Caddy has for the awam name, which TLS version, cipher and key exchange a client really gets,
# is AES-128 refused, is TLS 1.2 refused, is the post-quantum group X25519MLKEM768 negotiated, does HTTP/3 answer, which port the alt-svc advert names,
# what the DNS HTTPS record says, firewall UDP 443. The VERDICT lines come LAST (his commands read the tail); the whole output stays under about 90 lines, so use tail -90.
# The answers decide the P6 plan (Caddy cannot pin TLS 1.3 to AES-256 only: the Go library fixes those suites; the repo plan for that is K5b, the Rust terminator).
H="${HOST:-anexomail.com}"; PORT="${TLS_PORT:-443}"; T=7
say() { printf '%s\n' "$*"; }
OSSL="$(openssl version 2>/dev/null | head -1)"
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
exec 3>&1; exec >"$TMP"
say "== 1/9 who owns the front ports (tcp and udp: 80, 443, 8443, 3200, 18443)"
ss -tulnp 2>/dev/null | grep -E ':(80|443|8443|3200|18443)\b' | awk '{print $1, $5, $7}' | head -12 || true
say "== 2/9 caddy"
(caddy version 2>/dev/null | head -1) || say "caddy: version not readable"
systemctl is-active caddy 2>/dev/null | sed 's/^/caddy service: /' || true
say "== 3/9 NAT or redirect rules that touch 80, 443, 8443, 3200 (names of rules only)"
(iptables -t nat -S 2>/dev/null | grep -E '443|3200|8443|dport 80' | head -8; nft list ruleset 2>/dev/null | grep -E 'redirect|dnat' | head -8) || true
say "== 3b/9 quic-steer (the Hub program that sends udp 443 QUIC flows to another local port by server name): state and names only, never a key"
(systemctl is-active quic-steer 2>/dev/null | sed 's/^/quic-steer service: /') || true
(nft list tables 2>/dev/null | grep -i steer | sed 's/^/nft table: /') || true
(nft list table inet quic_steer 2>/dev/null | grep -E 'redirect|queue|mark' | head -6) || true
(grep -E '^(host|queue|hold_ms|max_flows)' /etc/quic-steer/quic-steer.conf 2>/dev/null | head -8 | sed 's/^/steer list: /') || true
(ss -ulpn 2>/dev/null | grep -E ':18443\b' | awk '{print "udp 18443 owner:", $5, $7}' | head -3) || true
(ufw status 2>/dev/null | grep -E '18443' | head -3 | sed 's/^/ufw 18443: /') || true
say "== 4/9 Caddyfile lines about TLS and protocols (names and settings only)"
CF=/etc/caddy/Caddyfile
if [ -r "$CF" ]; then
  grep -nE '^[a-zA-Z0-9.*,: -]+\{|protocols|ciphers|curves|tls_|servers|strict_sni|experimental_http3|h3|bind|https_port|http_port|default_bind|alt_svc|Alt-Svc' "$CF" 2>/dev/null | grep -viE 'key|token|secret|password|api' | head -24
else
  say "Caddyfile not readable here ($CF)"
fi
say "== 4b/9 who ends TLS for $H and does Caddy serve it (names and counts only)"
(timeout $T curl -sI -m $T "https://$H/" 2>/dev/null | grep -iE '^(server|via|x-powered-by):' | head -3 | tr -d '\r' | sed 's/^/h2 header: /') || true
(ss -tn state established 2>/dev/null | grep -E ':(18443|8444|8445)\b' | wc -l | sed 's/^/established tcp connections to Caddy ports: /') || true
(P="$(pgrep -x anexomail-found | head -1)"; [ -n "$P" ] && tr '\0' '\n' < /proc/$P/environ 2>/dev/null | grep -E '^(FOUNDER_FRONT|FRONT|SNI|CADDY|UPSTREAM)[A-Z_]*=' | sed -E 's/=.*(token|key|secret).*/=<hidden>/I' | head -8 | sed 's/^/founder front env: /') || true
(journalctl -u caddy --since '-10min' --no-pager 2>/dev/null | grep -oE '"proto":"HTTP/[0-9.]+"' | sort | uniq -c | sed 's/^ */caddy 10 min proto: /') || true
(journalctl -u anexomail-awam-edge --since '-10min' --no-pager 2>/dev/null | tail -2 | cut -c1-200 | sed 's/^/awam edge journal: /') || true
(systemctl is-active anexomail-awam-edge 2>/dev/null | sed 's/^/awam edge service: /'; ss -tlnH 2>/dev/null | awk '{print $4}' | grep -E ':18081$' | sed 's/^/awam edge listens on: /') || true
say "== 5/9 what a client really gets (openssl: $OSSL)"
probe() { # $1 = label, rest = openssl flags; returns 0 when a real cipher was negotiated
  local label="$1"; shift
  local out; out="$(echo | timeout $T openssl s_client -connect "$H:$PORT" -servername "$H" "$@" 2>&1)"
  if echo "$out" | grep -qE 'Cipher is [A-Z]|Cipher    : [A-Z]' && ! echo "$out" | grep -qE 'Cipher is \(NONE\)|Cipher    : 0000'; then
    say "$label: ACCEPTED -> $(echo "$out" | grep -E '^ *Protocol|Cipher is|Cipher    :|Negotiated TLS1.3 group|Server Temp Key|Peer Temp Key|Negotiated group' | tr -s ' ' | tr '\n' ';' | cut -c1-230)"
    LASTOUT="$out"; return 0
  fi
  WHY="$(echo "$out" | grep -v 'Connecting to' | grep -iE 'alert|handshake failure|no ciphers|unsupported|wrong version|unknown|timed out|errno|error' | head -1 | tr -s ' ' | cut -c1-110)"
  say "$label: refused or no answer (${WHY:-no reason line, maybe a time out})"; LASTOUT=""; return 1
}
probe "default client      " -tls1_3 && D=1 || D=0
probe "TLS 1.3 AES-128 only" -tls1_3 -ciphersuites TLS_AES_128_GCM_SHA256 && A128=1 || A128=0
probe "TLS 1.3 AES-256 only" -tls1_3 -ciphersuites TLS_AES_256_GCM_SHA384 && A256=1 || A256=0
probe "TLS 1.2             " -tls1_2 && T12=1 || T12=0
probe "post-quantum group only          " -tls1_3 -groups X25519MLKEM768 && PQ=1 || PQ=0
probe "post-quantum group, X25519 spare " -tls1_3 -groups X25519MLKEM768:X25519 && PQ2=1 || PQ2=0
GRP="$(echo "$LASTOUT" | grep -oE '(Negotiated TLS1.3 group|Negotiated group|Server Temp Key|Peer Temp Key): *[A-Za-z0-9_-]+' | head -1 | sed 's/.*: *//')"
say "== 6/9 HTTP/3 and the alt-svc advert"
H3=0
if curl --version 2>/dev/null | grep -qi http3; then
  timeout $T curl -sI --http3-only -m $T "https://$H/" 2>&1 | head -3 | sed 's/^/h3: /'
  timeout $T curl -sI --http3-only -m $T "https://$H/" 2>/dev/null | grep -q '^HTTP/3' && H3=1
else
  say "h3: this curl has no HTTP/3 (not a server fault)"
fi
ALT="$(timeout $T curl -sI -m $T "https://$H/" 2>/dev/null | grep -i '^alt-svc' | head -1 | tr -d '\r')"
timeout $T curl -sI -m $T "https://$H/" 2>&1 | grep -iE '^HTTP/|^alt-svc' | head -3 | sed 's/^/h2: /'
say "== 7/9 DNS HTTPS record (RFC 9460) for $H"
R="$( (dig +short HTTPS "$H" 2>/dev/null || host -t type65 "$H" 2>/dev/null) | head -3)"; say "${R:-<none>}"
say "== 8/9 firewall for UDP 443"
(ufw status 2>/dev/null | grep -E '443' | head -4; iptables -S 2>/dev/null | grep -E 'udp.*443' | head -3) || true
say "== 9/9 rule for his footer promise P2 (HTTP/3, TLS 1.3 AES-256-GCM, X25519MLKEM768)"
say "P2 is DELIVERED only if: HTTP/3 answers AND AES-128 is refused AND TLS 1.2 is refused AND the post-quantum group is negotiated."
exec >&3 3>&-
cat "$TMP"
say "== VERDICT (the answer in short; the numbered sections are above)"
say "VERDICT TLS 1.3 default client       : $([ $D = 1 ] && echo yes || echo no)"
say "VERDICT AES-128 refused               : $([ $A128 = 0 ] && echo yes || echo NO)"
say "VERDICT AES-256 accepted              : $([ $A256 = 1 ] && echo yes || echo NO)"
say "VERDICT TLS 1.2 refused               : $([ $T12 = 0 ] && echo yes || echo NO)"
say "VERDICT post-quantum group negotiated : $( [ "$PQ2" = 1 ] && echo "$GRP" | grep -qi mlkem && echo "yes ($GRP)" || echo "NO (negotiated: ${GRP:-none})")"
say "VERDICT HTTP/3 answered by curl       : $([ $H3 = 1 ] && echo yes || echo "not shown (curl without h3, or no answer)")"
say "VERDICT alt-svc advert                : ${ALT:-none}"
say "VERDICT P2 on awam                    : NOT DELIVERED unless every line above says yes and the browser proof (nextHopProtocol h3) agrees"
say "DONE: read only, nothing was changed"
