#!/usr/bin/env bash
# ANEXOMAIL AWAM, personal packages ended (his 16 Dec 05:45 word: "PERSONAL BASIC KO ROOT SE DELETE KER DIYA, PERSONAL ACCOUNTS KHATHAM";
# his 17 Dec 05:50 word: "SERVER PE SE PERSONAL ACCOUNT DELETE KI COMMAND DAINA ZARUR").
# TWO STEPS, the second only on his confirmation (permanent deletion):
#   1) LOOK (default, read only): which accounts are personal (stored kind personal, or a personal plan in trial_accounts or entitlement_state),
#      by class and plan; names ONLY for his own test and family accounts, real customers as counts; and for EACH account the E24 door
#      account_purge in DRY RUN (it changes nothing) says ok or which blocker stops it.
#   2) APPLY=1 CONFIRM=<the exact number from step 1>: runs only if the number still matches AND every dry run said ok; then each account is
#      purged with the same E24 door the 2 Nov deletion (E126) used: account_purge(id, false, true, false) = no grace, handle kept reserved.
#      One account per transaction; a failure stops at that account and prints its code. Founder accounts are NEVER in the list.
#   step 1: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/personal-account-delete.sh) 2>&1 | tail -40
#   step 2: git -C /opt/anexomail-web fetch -q origin main && APPLY=1 CONFIRM=N bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/personal-account-delete.sh) 2>&1 | tail -40
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq -F '|' "$@" 2>&1; }
[ "$(P -c "select to_regprocedure('public.account_purge(uuid,boolean,boolean,boolean)') is not null")" = "t" ] || { echo "FAIL: E24 account_purge nahi, kuch nahi badla"; exit 2; }
[ "$(P -c "select to_regprocedure('public.account_class(text)') is not null")" = "t" ] || { echo "FAIL: E76 account_class nahi, kuch nahi badla"; exit 2; }

LIST_SQL="
with k as (
  select u.id, lower(u.email) as email, public.account_class(u.email) as cls,
         coalesce(nullif(lower(trim(ap.preferences->>'workspace_kind')),''),'none') as kind,
         coalesce(t.plan, '') as tplan,
         coalesce((select e.plan from public.entitlement_state e where e.user_id = u.id limit 1), '') as eplan
    from auth.users u
    left join public.account_profiles ap on ap.user_id = u.id
    left join public.trial_accounts t on t.user_id = u.id
   where u.deleted_at is null)
select id, email, cls, kind, tplan, eplan from k
 where cls <> 'founder' and (kind = 'personal' or tplan ilike 'personal%' or eplan ilike 'personal%')
 order by cls, email"

rows="$(P -c "$LIST_SQL")"
n=0; [ -n "$rows" ] && n="$(printf '%s\n' "$rows" | grep -c .)"
echo "== personal accounts found: $n (founder accounts are never included)"
[ "$n" = "0" ] && { echo "DONE: koi personal account nahi, kuch karne ko nahi"; exit 0; }

okc=0; i=0
while IFS='|' read -r id email cls kind tplan eplan; do
  [ -z "$id" ] && continue
  i=$((i+1))
  who="#$i"; [ "$cls" != "real" ] && who="$email"
  dry="$(P -c "select coalesce(r->>'ok','?') || ' ' || coalesce(r->>'error','') || ' ' || coalesce(left(r->>'blockers', 120),'') from (select public.account_purge('$id'::uuid, true, true, false) as r) x" | head -1)"
  case "$dry" in true*) okc=$((okc+1));; esac
  echo "   $who | class $cls | kind $kind | plan ${tplan:-none} / ${eplan:-none} | dry run: $dry"
done <<<"$rows"
echo "== dry run ok: $okc of $n"

if [ "${APPLY:-}" != "1" ]; then
  echo "LOOK ONLY: kuch nahi badla. Delete ke liye step 2 chalayen with CONFIRM=$n (sirf tab jab upar dry run ok $n of $n ho)."
  exit 0
fi
[ "${CONFIRM:-}" = "$n" ] || { echo "FAIL: CONFIRM=${CONFIRM:-} nahi milta (ab $n hain). Kuch nahi badla."; exit 3; }
[ "$okc" = "$n" ] || { echo "FAIL: har account ka dry run ok nahi ($okc of $n). Kuch nahi badla."; exit 3; }
done_n=0
while IFS='|' read -r id email cls _rest; do
  [ -z "$id" ] && continue
  res="$(P -c "select coalesce((r->>'ok'),'?') || ' ' || coalesce(r->>'error','') from (select public.account_purge('$id'::uuid, false, true, false) as r) x" | head -1)"
  case "$res" in true*) done_n=$((done_n+1));; *) echo "FAIL at account $((done_n+1)): $res (baqi chhod diye)"; break;; esac
done <<<"$rows"
echo "== deleted: $done_n of $n"
left="$(P -c "select count(*) from ($LIST_SQL) z")"
echo "== personal accounts left: $left"
