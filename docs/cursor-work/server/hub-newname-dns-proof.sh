#!/usr/bin/env bash
# BL-R3A0-MIGRATE MIG-21 (SIDE: ADMIN DESK (RESOLUTION HUB)): READ-ONLY proof that the WORLD sees the new Hub name through his own DNS.
# It asks three places and changes nothing: (1) his own DNS on this server, (2) two public resolvers (the outside view), (3) the name servers of the parent domain (referral or own answer).
# Rule 52 EIGHTH entry (APPLY AT ONCE): the RFC 9460 HTTPS record (alpn=h3) must be visible from OUTSIDE, else the first request of a fresh tab is not HTTP/3.
# usage: bash hub-newname-dns-proof.sh      It prints no secret and writes no file.
set -u
NAME="${HUB_NEW_NAME:-commandcenteros.anexomail.com}"; PARENT="${NAME#*.}"; OWN="${HUB_DNS_OWN:-62.238.98.98}"; OUT="${HUB_DNS_OUTSIDE:-9.9.9.9 8.8.8.8}"
say() { echo "dns proof: $*"; }
command -v dig >/dev/null 2>&1 || { say "STOP: dig is not installed (apt install dnsutils); nothing was changed"; exit 2; }
q() { dig +short +time=3 +tries=2 "$@" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//'; }
bad=0
own_a="$(q @"$OWN" +norecurse "$NAME" A)"; own_h="$(q @"$OWN" +norecurse "$NAME" TYPE65)"
say "1/3 his own DNS ($OWN): A = ${own_a:-none} | HTTPS = ${own_h:-none}"
[ -n "$own_a" ] || { say "FAIL: his own DNS gives no address for $NAME"; bad=1; }
echo "$own_h" | grep -q 'alpn="\{0,1\}h3' || { say "FAIL: his own DNS gives no HTTPS record with alpn=h3"; bad=1; }
for r in $OUT; do
  a="$(q @"$r" "$NAME" A)"; h="$(q @"$r" "$NAME" TYPE65)"
  say "2/3 outside view through a public resolver ($r): A = ${a:-none} | HTTPS = ${h:-none}"
  [ "$a" = "$own_a" ] || { say "FAIL: the outside address differs from his own DNS (outside: ${a:-none}, own: ${own_a:-none})"; bad=1; }
  echo "$h" | grep -q 'alpn="\{0,1\}h3' || { say "FAIL: the outside view has no HTTPS record with alpn=h3 (the delegation is not followed, or a record at the registrar hides it)"; bad=1; }
done
pn="$(dig +short +time=3 +tries=2 "$PARENT" NS 2>/dev/null | head -1)"
if [ -n "$pn" ]; then
  fl="$(dig +norecurse +time=3 +tries=2 @"$pn" "$NAME" A 2>/dev/null | grep -E '^;; flags:' | head -1)"
  ns="$(q @"$pn" +norecurse "$NAME" NS)"
  say "3/3 parent name server ($pn): ${fl:-no answer} | NS for the new name: ${ns:-none}"
  echo "$fl" | grep -q ' aa' && say "NOTE: the parent answers the address itself (a record sits next to the two NS records); harmless only while the outside view above still shows alpn=h3"
else say "3/3 parent name servers: not found (skipped)"; fi
[ "$bad" = 0 ] && { say "DONE 3/3: the world sees $NAME through his own DNS, address ${own_a}, HTTPS alpn=h3. Read only, nothing changed. Send this output to Claude."; exit 0; }
say "NOT OK: see the FAIL lines above. Read only, nothing changed. Send this output to Claude."; exit 1
