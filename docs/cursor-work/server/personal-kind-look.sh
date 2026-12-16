#!/usr/bin/env bash
# ANEXOMAIL AWAM — READ-ONLY look (16 Dec 2026, BL-AWAM-BPS-22, his 05:08 word: Basic first, personal-kind Basic and Pro follow the Business way).
# Answers: how many accounts are stored as PERSONAL kind today, on which plan, and do they own a company and a domain.
# Changes NOTHING (only SELECT). Real customers are shown as COUNTS only; names are printed only for his own registered
# test, family and founder accounts (E76 class test / family / founder), never a real customer's address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/personal-kind-look.sh) 2>&1 | tail -40
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq -c "$1" 2>&1 | head -"${2:-14}"; }
# the stored kind (never the guess from the plan): account_profiles.preferences.workspace_kind
K="coalesce(nullif(lower(trim(ap.preferences->>'workspace_kind')),''),'none')"
BASE="from auth.users u left join public.account_profiles ap on ap.user_id=u.id left join public.trial_accounts t on t.user_id=u.id and t.status<>'released' where u.deleted_at is null"
echo "== 1 every sign-in account by class | plan | stored kind (counts)"
P "select public.account_class(u.email)||' | '||coalesce(t.plan,'no plan')||' | kind '||$K||' = '||count(*) $BASE group by public.account_class(u.email), coalesce(t.plan,'no plan'), $K order by 1" 40
echo "== 2 REAL customers on Basic or Pro stored as personal (count) -- these see no Domains page today"
P "select count(*) $BASE and public.account_class(u.email)='real' and t.plan in ('basic','pro') and $K='personal'"
echo "== 3 REAL customers on Basic or Pro with NO stored kind (count) -- the new BPS-21 rule sends them the company way"
P "select count(*) $BASE and public.account_class(u.email)='real' and t.plan in ('basic','pro') and $K='none'"
echo "== 4 his own test, family and founder accounts stored as personal (address | class | plan | owns a company | domain rows)"
P "select lower(u.email)||' | '||public.account_class(u.email)||' | '||coalesce(t.plan,'no plan')||' | company '||(exists(select 1 from public.organisations o where o.owner_id=u.id and o.slug not like 'personal-%'))::text||' | domains '||(select count(*) from public.org_domains d join public.organisations o on o.id=d.org_id where o.owner_id=u.id) $BASE and public.account_class(u.email)<>'real' and $K='personal' order by 1" 30
echo "== 5 personal-kind accounts (any class) that own a non-personal company anyway (count) -- half converted"
P "select count(*) $BASE and $K='personal' and exists(select 1 from public.organisations o where o.owner_id=u.id and o.slug not like 'personal-%')"
echo "== 6 business-kind accounts (any class) that own NO company (count) -- would see an empty Domains page"
P "select count(*) $BASE and $K='business' and not exists(select 1 from public.organisations o where o.owner_id=u.id)"
echo "DONE: read only, nothing was changed"
