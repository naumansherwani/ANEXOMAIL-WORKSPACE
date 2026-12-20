#!/usr/bin/env bash
# ANEXOMAIL AWAM, rows 10 and 11 order 2 (line 33 Move-In), his 21 Dec 2026 01:00 word "NEXT SHURU KERO".
# READ ONLY. Changes nothing. Prints counts only: never an id, email, company, amount of one customer or checkout id.
# Question it answers: when a customer pays a Move-In product himself, does a Move-In deal open, get a slot and its payment marked paid?
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/movein-paid-look.sh) 2>&1 | tail -40
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq -F ' | ' "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-200; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -1 | cut -c1-200; }
have(){ [ "$(P -c "select to_regclass('public.$1') is not null")" = "t" ]; }

echo "== 1. Move-In billing intents per state (counts)"
have billing_intents && P -c "select coalesce(state,'(none)'), count(*) from public.billing_intents where kind='movein' group by 1 order by 2 desc"
echo "== 2. accounts whose entitlement carries a Move-In band (counts per band)"
have entitlement_state && P -c "select coalesce(movein_band,'(none)'), count(*) from public.entitlement_state where movein_band is not null group by 1 order by 1"
echo "== 3. Move-In deals per state, and how many are tied to an account"
if have movein_deals; then
  P -c "select state::text, count(*), count(user_id) as with_account, count(deposit_intent_id) as with_deposit_intent from public.movein_deals group by 1 order by 1"
else echo "   movein_deals table nahi"; fi
echo "== 4. paid Move-In intents that have NO deal of the same account (the gap this phase closes)"
if have movein_deals; then
  P -c "select count(*) from public.billing_intents i where i.kind='movein' and i.state in ('paid','entitled')
          and not exists (select 1 from public.movein_deals d where d.user_id = i.user_id)"
fi
echo "== 5. price of a band: Move-In ladder (movein_price_for) against the sold product (billing_price_book)"
for b in 1-5 6-15 16-29 30plus; do
  lad="$(P -c "select public.movein_price_for('$b')" 2>/dev/null)"
  book="$(P -c "select amount_gbp from public.billing_price_book where kind='movein' and band='$b' limit 1" 2>/dev/null)"
  echo "   $b : ladder ${lad:-?} | product ${book:-?}"
done
echo "== 6. capacity months ahead (counts)"
have movein_capacity_state && P -c "select to_char(month,'YYYY-MM'), slots_total, slots_booked, slots_free from public.movein_capacity_state where month >= date_trunc('month', now())::date order by month limit 4"
echo "== 7. functions that exist (names only)"
P -c "select proname from pg_proc where pronamespace='public'::regnamespace and proname in ('movein_open_deal','movein_book_slot','movein_sync_payments','movein_attach_intent','movein_customer_view','billing_intent_confirm') order by 1"
echo "DONE (read only, nothing changed)"
