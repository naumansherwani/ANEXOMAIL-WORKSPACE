#!/usr/bin/env bash
# founder-reach-look.sh  READ ONLY. SIDE: FOUNDER (founderworkspace.anexomail.com). Nothing is changed or restarted.
# His 27 Dec 2026 04:22 word: "founderworkspace=000 ... YEH FOUNDER KO KYA HUWA JO YEH 000 DAI RAHA HAI YEH FIX KERO".
# Fact before this look: from outside (my own Chrome, 27 Dec 04:2x) the founder page answers 200 over HTTP/3 with the sign-in screen,
# so the site is up; only curl run ON the server itself got 000. This prints why, so the fix is written from facts (his 0.1% law).
set -u
N=founderworkspace.anexomail.com
echo "== 1. what the name points to"
for t in A AAAA; do echo "   $t: $(dig +short $t $N | tr '\n' ' ')"; done
echo "   server addresses: $(hostname -I 2>/dev/null)"
echo "== 2. who listens on 443"
ss -tlnp 2>/dev/null | grep -E ':443 ' | sed 's/users:.*pid=\([0-9]*\).*/pid \1/' | sed 's/^/   tcp /'
ss -ulnp 2>/dev/null | grep -E ':443 ' | sed 's/users:.*pid=\([0-9]*\).*/pid \1/' | sed 's/^/   udp /'
echo "== 3. curl from this server, four ways (code and the reason when it fails)"
try() { local label="$1"; shift; local out; out="$(curl -s -m 8 -o /dev/null -w '%{http_code} %{http_version} %{errormsg}' "$@" 2>&1)"; echo "   $label: $out"; }
try "plain (as the Caddy scripts do)" "https://$N/"
try "IPv4 only" -4 "https://$N/"
try "IPv6 only" -6 "https://$N/"
try "to 127.0.0.1" --resolve "$N:443:127.0.0.1" "https://$N/"
curl --help all 2>/dev/null | grep -q -- '--http3' && try "HTTP/3" --http3 "https://$N/"
echo "== 4. the founder service's last lines (refusals only, no secrets)"
journalctl -u anexomail-founder --since '-10 min' --no-pager 2>/dev/null | grep -iE 'refus|deny|block|geo|reject' | tail -5 | cut -c1-200 | sed 's/^/   /' || true
echo "== done (nothing changed on the server)"
