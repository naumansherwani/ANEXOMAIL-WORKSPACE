#!/usr/bin/env bash
# ANEXOMAIL AWAM, P7-AUTH AW-SIGNIN S5 TWO-ID live try (15 Dec 2026, his 05:18 word: AXONETIS HAI PHIR PASS JAYE GA, IS KO TRY KERO).
# READ ONLY: dig and SELECT only, nothing is changed. Shows what axonetis.com has in DNS TODAY and whether any company
# already carries it. Never prints a verify token, key, password or another person's address (only counts and yes/no).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/axonetis-try-look.sh) 2>&1 | tail -40
set -uo pipefail
D="${DOMAIN:-axonetis.com}"
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1 | cut -c1-200; }
Q(){ dig +short +time=3 +tries=2 "$@" 2>/dev/null | cut -c1-160; }
command -v dig >/dev/null || echo "note: dig missing (apt install dnsutils)"
echo "== 1 DNS of $D today (public answers)"
echo "   NS:";    Q NS "$D"   | sed 's/^/     /'
echo "   MX:";    Q MX "$D"   | sed 's/^/     /'
echo "   SPF (TXT v=spf1):"; Q TXT "$D" | grep -i 'v=spf1' | sed 's/^/     /'
echo "   _anexomail-verify TXT present: $( [ -n "$(Q TXT _anexomail-verify.$D)" ] && echo yes || echo no )"
echo "   anexo1._domainkey TXT present: $( [ -n "$(Q TXT anexo1._domainkey.$D)" ] && echo yes || echo no )"
echo "   _dmarc:"; Q TXT "_dmarc.$D" | sed 's/^/     /'
echo "   A:";      Q A "$D"    | sed 's/^/     /'
echo "== 2 companies that carry $D (org_domains, five ticks; no token)"
P -c "select left(d.org_id::text,8)||' | '||d.status||' | txt '||d.txt_ok||' mx '||d.mx_ok||' spf '||d.spf_ok||' dkim '||d.dkim_ok||' dmarc '||d.dmarc_ok||' | owner '||coalesce(split_part(u.email,'@',1),'?') from public.org_domains d left join public.organisations o on o.id=d.org_id left join auth.users u on u.id=o.owner_id where d.domain='$D' order by d.created_at" | sed 's/^/   /'
echo "   (none above = no company has added $D yet)"
echo "== 3 mailboxes on $D (count) and sign-in names on it (count)"
P -c "select 'org_addresses: '||count(*) from public.org_addresses where lower(address) like '%@$D'" | sed 's/^/   /'
P -c "select 'sign_in_names242: '||count(*) from public.sign_in_names242 where lower(address) like '%@$D'" 2>/dev/null | sed 's/^/   /'
echo "== 4 the Business Max test company (where the try would run)"
P -c "select left(o.id::text,8)||' | '||coalesce(o.domain,'none')||' | owner business.max.test' from public.organisations o join auth.users u on u.id=o.owner_id where lower(u.email)='business.max.test@anexomail.com'" | sed 's/^/   /'
echo "== 5 why the Account page refuses the company address as a sign-in name (15 Dec 07:3x, read only; reason codes only)"
A5="${ADDR:-s5try@axonetis.com}"; U5="${USERMAIL:-business.test@anexomail.com}"
P -c "select 'check reason: '||public.sign_in_name_check242(u.id,'$A5') from auth.users u where lower(u.email)='$U5'" | sed 's/^/   /'
P -c "select 'mailbox owner is that account: '||(o.owner_user_id=u.id)||' | kind '||o.kind||' | active '||o.active from public.org_addresses o, auth.users u where lower(o.address)='$A5' and lower(u.email)='$U5'" | sed 's/^/   /'
P -c "select 'address is itself a sign-in account: '||exists(select 1 from auth.users where lower(email)='$A5')" | sed 's/^/   /'
P -c "select 'class of the address (E76): '||coalesce(public.account_class('$A5'),'?')||' | class of the account: '||coalesce(public.class_of_user240(u.id,null),'?') from auth.users u where lower(u.email)='$U5'" | sed 's/^/   /'
P -c "select 'sign-in names of that account (active): '||count(*) from public.sign_in_names242 n join auth.users u on u.id=n.user_id where lower(u.email)='$U5' and n.state='active'" | sed 's/^/   /'
echo "== 6 why a sign-in with the company address fails (16 Dec 01:4x, read only; codes and counts only, no password)"
P -c "select 'active name check (with its own id): '||public.sign_in_name_check242(n.user_id,n.address,n.id)||' | state '||n.state from public.sign_in_names242 n where n.address='$A5' order by n.created_at desc limit 1" | sed 's/^/   /'
P -c "select 'name rows for the address: '||count(*)||' | off reasons: '||coalesce(string_agg(distinct n.off_reason,','),'none') from public.sign_in_names242 n where n.address='$A5'" | sed 's/^/   /'
BIN=/opt/anexomail-rust/target/release/anexomail-rust; [ -x "$BIN" ] || BIN=$(ls -1 /opt/anexomail-rust/anexomail-rust* 2>/dev/null | head -1)
echo "   engine file: ${BIN:-not found} | knows the company resolve door: $( [ -n "$BIN" ] && grep -c sign_in_name_resolve242 "$BIN" 2>/dev/null || echo ?)"
echo "   engine log lines about the resolve door (last 400 lines):"
(pm2 logs anexomail-rust --nostream --lines 400 2>/dev/null || journalctl -u anexomail-rust -n 400 --no-pager 2>/dev/null) | grep -E "sign_in_name_resolve242|loginx" | tail -5 | cut -c1-160 | sed 's/^/     /'
P -c "select 'E233 lines of that account in the last 2 hours: '||coalesce(string_agg(kind||'='||c,', '),'none') from (select e.kind, count(*) c from public.signin_events233 e join auth.users u on u.id=e.user_id where lower(u.email)='$U5' and e.at > now()-interval '2 hours' group by e.kind) s" | sed 's/^/   /'
P -c "select 'auth last sign-in of that account: '||coalesce(to_char(u.last_sign_in_at at time zone 'Asia/Karachi','DD Mon HH24:MI'),'never')||' PKT' from auth.users u where lower(u.email)='$U5'" | sed 's/^/   /'
echo "DONE: read only, nothing was changed"
