#!/usr/bin/env bash
# S0 (17 Dec 2026, his haan "DO COMMAAND"): READ ONLY look.
# For every open billing intent that has a Polar checkout, ask Polar ONE question: was it paid or not.
# Changes NOTHING: no database write, no Polar write (GET only), no account switched on.
# Never prints: the Polar token, checkout ids, intent ids, order ids, amounts, emails or names.
# Each intent is shown only by a short reference = first 8 hex of SHA-256(intent id), its age, kind/plan,
# local state, Polar's checkout status and whether Polar's product equals the intent's product.
# Way to act on a paid row comes later and only on his word (design AWAM-BILLING-AUTO-ACTIVATE-DESIGN-17DEC.md).
set -u
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
command -v curl >/dev/null || { echo "FAIL: curl nahi"; exit 2; }
command -v python3 >/dev/null || { echo "FAIL: python3 nahi"; exit 2; }

# token is READ as text, never executed, never printed, never on a command line
TOK=""
for f in /opt/anexomail/.env /opt/anexomail-rust/.env; do
  [ -r "$f" ] || continue
  v="$(grep -E '^POLAR_ACCESS_TOKEN=' "$f" | tail -1 | cut -d= -f2- | sed -E 's/^["'"'"']//; s/["'"'"']$//')"
  [ -n "$v" ] && { TOK="$v"; break; }
done
[ -n "$TOK" ] || { echo "FAIL: POLAR_ACCESS_TOKEN set nahi (value printed nahi hoti)"; exit 2; }
HF="$(mktemp)"; chmod 600 "$HF"; trap 'rm -f "$HF" "$HF.r"' EXIT
printf 'Authorization: Bearer %s\n' "$TOK" > "$HF"; unset TOK v

ROWS="$(psql "$WORKING_URL" -X -Atq -F '|' -c "
  select i.id, i.polar_checkout_id, coalesce(i.product_id,''), i.state, i.kind, coalesce(i.plan,''),
         (i.user_id is not null), floor(extract(epoch from now()-i.created_at)/86400)::int
    from public.billing_intents i
   where i.state in ('open','paid','stuck') and i.polar_checkout_id is not null
   order by i.created_at" 2>&1)" || { echo "FAIL: database read: $(printf '%s' "$ROWS" | head -1 | cut -c1-160)"; exit 2; }

[ -z "$ROWS" ] && { echo "== koi khula checkout nahi. DONE (read only, nothing changed)"; exit 0; }
echo "== S0: Polar se sirf 'paisa aaya ya nahi' (read only). ref = SHA-256(intent) ke pehle 8"
echo "ref      | age_d | kind/plan            | account | local  | polar_status | product_same"
n=0; declare -A C
while IFS='|' read -r iid ck pid st kind plan acct age; do
  [ -n "$iid" ] || continue
  n=$((n+1))
  ref="$(printf '%s' "$iid" | sha256sum | cut -c1-8)"
  # the checkout id goes only into the URL to Polar; it is never echoed
  code="$(curl -sS -m 20 -o "$HF.r" -w '%{http_code}' -H @"$HF" "https://api.polar.sh/v1/checkouts/$ck" 2>/dev/null || echo 000)"
  if [ "$code" = "200" ]; then
    read -r pst psame < <(python3 -I -c '
import json,sys
d=json.load(open(sys.argv[1])); want=sys.argv[2]
p=str(d.get("product_id") or (d.get("product") or {}).get("id") or "")
print(str(d.get("status") or "unknown")[:12], ("yes" if (p and want and p==want) else ("no" if p and want else "n/a")))
' "$HF.r" "$pid" 2>/dev/null || echo "unreadable n/a")
  else
    pst="http_$code"; psame="n/a"
  fi
  rm -f "$HF.r"
  C[$pst]=$(( ${C[$pst]:-0} + 1 ))
  [ "$acct" = "t" ] && a=yes || a=no
  printf '%-8s | %5s | %-20s | %-7s | %-6s | %-12s | %s\n' "$ref" "$age" "${kind}/${plan}" "$a" "$st" "$pst" "$psame"
  sleep 0.3
done <<< "$ROWS"

echo "== totals (Polar checkout status): checkouts asked $n"
for k in "${!C[@]}"; do printf '   %-14s %s\n' "$k" "${C[$k]}"; done
echo "== meaning: confirmed / succeeded = PAISA AAYA (customer chalu hona chahiye tha); open = pay nahi hua;"
echo "   expired / failed = khatam; product_same=no = product nahi milta (chalu NAHI karna)."
echo "DONE (read only, nothing changed)"
