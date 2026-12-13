#!/usr/bin/env bash
# ANEXOMAIL AWAM, BL-AWAM-BASE step BASE-31 (14 Dec 2026): his 01:38 word: THE COUNT IS PEOPLE UNDER THE PACKAGE THE BUYER BOUGHT, NOT COMPANIES.
# READ ONLY look BEFORE the SQL line installs E238: for every buyer (account holder who owns companies) it prints, counts only,
#   how many companies he owns, how many distinct people are active, how many open invitations, which package was found
#   (entitlement_state, sold plan, subscription: the largest valid one, exactly the E238 rule) and its seat cap,
#   and a flag: OVER (more people than the package allows) or NO PACKAGE (people beyond the holder while no package is found).
# Never a name, an email, a person id, a token or a key. Buyers are numbered #1, #2 ... in this output only.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/seat-look.sh) 2>&1 | tail -40
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq -F ' | ' "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-200; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -1 | cut -c1-200; }
for t in organisations org_members package_seat_cap; do
  [ "$(P -c "select to_regclass('public.$t') is not null")" = "t" ] || { echo "FAIL: public.$t nahi"; exit 2; }
done
echo "== E238 installed already? $(P -c "select exists(select 1 from pg_proc where proname='package_seat_cap238')")"
echo "== buyers: # | companies | active people | open invitations | package (source) | seat cap | flag"
P <<'SQL'
with o as (select id, owner_id from public.organisations where owner_id is not null),
ppl as (
  select o.owner_id, count(distinct o.id) as companies,
         count(distinct m.user_id) filter (where coalesce(m.status,'active') = 'active') as active
    from o left join public.org_members m on m.org_id = o.id group by o.owner_id),
inv as (
  select o.owner_id, count(distinct i.email) as pending
    from o join public.org_invitations i on i.org_id = o.id
   where to_regclass('public.org_invitations') is not null and i.status = 'pending' and i.expires_at > now()
   group by o.owner_id),
cand as (
  select e.user_id as owner_id, e.plan, 'entitlement' as src from public.entitlement_state e where e.active_until is null or e.active_until > now()
  union all select t.user_id, t.plan, 'account' from public.trial_accounts t),
best as (
  select distinct on (c.owner_id) c.owner_id, c.plan, c.src, k.seat_cap
    from cand c join public.package_seat_cap k on k.plan = c.plan order by c.owner_id, k.seat_cap desc)
select row_number() over (order by p.active desc), p.companies, p.active, coalesce(v.pending,0),
       coalesce(b.plan || ' (' || b.src || ')', 'none found'), coalesce(b.seat_cap::text, '-'),
       case when b.plan is null and p.active + coalesce(v.pending,0) > 1 then 'NO PACKAGE'
            when b.seat_cap is not null and p.active + coalesce(v.pending,0) > b.seat_cap then 'OVER'
            else 'ok' end
  from ppl p left join inv v on v.owner_id = p.owner_id left join best b on b.owner_id = p.owner_id
 order by p.active desc limit 40;
SQL
echo "== note: the E201 subscription witness is read by E238 itself; this look reads entitlement_state and the sold plan only"
echo "DONE: read only, nothing was changed"
