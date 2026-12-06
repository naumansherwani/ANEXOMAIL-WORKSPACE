#!/usr/bin/env bash
# FR-7 READ ONLY: what the world still answers for the old Hub name. Changes nothing, prints no secret.
set -u
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com; PARENT=anexomail.com
command -v dig >/dev/null 2>&1 || { echo "STOP dig is not installed"; exit 2; }
left=0; wild=0
q() { dig +short +time=3 +tries=1 "$2" "$3" @"$1" 2>/dev/null | tr '\n' ' '; }
echo "== 1 old name at the parent name servers (this is what Namecheap holds)"
for ns in $(dig +short NS "$PARENT" @1.1.1.1 2>/dev/null | head -4); do
  for t in A AAAA CNAME NS; do
    v="$(q "$ns" "$t" "$OLD")"
    w="$(q "$ns" "$t" "fr7-probe-$RANDOM$RANDOM.$PARENT")"
    if [ -z "$v" ]; then echo "   $ns  $t  none"
    elif [ "$v" = "$w" ]; then echo "   $ns  $t  answered by the wildcard row (no own row of the old name): $v"; wild=$((wild+1))
    else echo "   $ns  $t  STILL THERE (own row): $v"; left=$((left+1)); fi
  done
done
echo "== 2 old name at two public resolvers (may lag up to 30 minutes after a delete)"
for r in 1.1.1.1 8.8.8.8; do
  for t in A AAAA; do v="$(q "$r" "$t" "$OLD")"; echo "   $r  $t  ${v:-none}"; done
done
echo "== 3 new name must still answer"
for t in A AAAA HTTPS; do v="$(q 1.1.1.1 "$t" "$NEW")"; echo "   $t  ${v:-MISSING}"; done
if [ "$left" -eq 0 ]; then echo "RESULT: the old name has NO own row at the parent name servers. FR-7 DONE. (wildcard answers seen: $wild, left in place on purpose, shared with other names)"
else echo "RESULT: $left record answer(s) of the old name are still there. Delete the rows with Host admindesk at Namecheap."; fi
echo "DONE read only"
