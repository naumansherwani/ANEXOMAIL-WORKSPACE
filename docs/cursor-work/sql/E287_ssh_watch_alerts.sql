
-- E287 SIGN-IN WATCH: EVERY ATTACK ON THE SERVER'S SIGN-IN DOOR IS KEPT, AND security@anexomail.com GETS A SIGNED ALERT WITH THE ADDRESS, COUNTRY AND NETWORK (whole server, K11.2 ROOT-15, 28 Dec 2026)
--   His words 28 Dec 2026 04:32 PKT: "YEH DUNIYA KA SAB SE ZEDIA SECURITY LAGA DO YEH secuirty@anexomail.com main server ek second main email ker dai ga alert send ker dai ga ip
--   ke saath aur countries sab kuch likha hoga ek sql banao server ke rules do jo ke bhut strict ho jaye ... MAILBOX BAN JAYE SECURITY@ANEXOMAIL.COM PHIR SERVER ISI KE SAATH
--   CONNECT HOGA PHIR YEH IS TARAH KE JO BHI ATTACKS AYE GAY SERVER HOGH ALERT EMAIL SARI DETAIL KE SAATH AUTO SEND KARAY GA"; 04:17 PKT: "JITNI BHI IPS KA IN KO BLOCKED KER DO.
--   TECHNOLOGY LEKE AAO, HACKERS CONTROL KERNE KE LIYE".
-- WHAT IT IS (one file, one technology step):
--   1) ssh_watch_policy287: the rules AS DATA, one row: how many failed tries ban an address (floor), how many new connections a minute (rate), how long a ban lasts, his own
--      networks and countries (PTCL and PTCLBB-PK in PK, his whois paste 28 Dec 04:32), the hour of the daily summary, the ban storm level, the mailbox. The rules only get
--      STRICTER through their door (dry run first, an E225 ledger line); a looser value is refused.
--   2) ssh_watch_ips287: every address that knocked: first and last time, failed and good sign-ins, names it tried, country, network, organisation and abuse contact (read by
--      the engine with whois from the regional registries), its state watch / banned / trusted. Written only through the doors.
--   3) ssh_watch_events287: one SHA-256 AND SHA-512 chained line for every batch fact (failed tries, a good sign-in, a ban, the guard on or off), checked by the database when
--      written, append-only for ever.
--   4) ssh_watch_alerts287: the alert text is made HERE (one source), hashed SHA-256 AND SHA-512 by the database; the engine signs it with Ed25519 AND ML-DSA-65 and mails it to
--      security@anexomail.com; states only go forward (queued -> sent or failed); the text never changes after it is written.
--   5) The sign-in rule (one pure function, a property proof over every case): a GOOD root sign-in from his own network AND his own country = an info alert at once; from any
--      other network or country, or when the country is not known yet = a CRITICAL alert at once. The guard switched off = critical. Many new bans in one hour = a ban storm
--      (high). Every day one summary with the top addresses, their countries and networks.
--   5b) A good sign-in right after 5 or more failed tries from the same address in one hour = a guessed password (critical, never trusted); a change of the
--      root keys file, /etc/ld.so.preload or a second root account = critical (MITRE ATT&CK T1098.004, T1574.006, T1136; the first reading is the base).
--   5c) A PASSWORD SPRAY (one user name tried by many addresses in one hour, MITRE ATT&CK T1110.003) is its own high alert; an alert FLOOD brake keeps one
--      alert per kind and address in ten minutes (critical alerts always pass); every critical alert OPENS an incident (NIST SP 800-61r3: detect, analyse,
--      contain, recover) that only the close door with a written reason can close; every PKT day of the record gets a HEAD: the RFC 9162 Merkle root of
--      that day's lines (E265 attach_mth265, the same tree as E249 and E273), chained head to head with SHA-256 AND SHA-512, and any line can be PROVEN
--      to be inside its day's head (attach_path265 + attach_incl_ok265).
--   5d) Review 28 Dec 05:0x (every loophole closed at the root): a network owner can name his network anything, so trust also needs the address range;
--      a mail server that is down never loses an alert (backoff, a critical alert is tried for ever); a daily head is made 15 minutes after midnight
--      under the rounds' lock; sign-in, sudo, PAM and cron settings are watched with the keys.
--   6) FIVE LAYERS (his 04:36 word "5 LAYER SECURITY"): L1 the kernel rate guard (nftables dynamic set, ROOT-12); L2 address bans DECIDED HERE and put into the
--      kernel by the engine, the ban grows for a returning attacker (30 days, then x6 each time, at most 10 years; the CrowdSec duration_expr idea); L3 network bans: when
--      enough banned addresses share one /24 (IPv4) the whole network is banned, an IPv6 attacker is banned as its /64; never a network that holds one of his good
--      addresses; L4 the sign-in door itself (password brake ROOT-10, key only ROOT-7), reported by the engine; L5 the watch: tamper-evident record, signed alerts, daily
--      summary. ssh_watch_layers287 answers the state of all five in one call. A ban is never lifted by hand; it ends by its own time.
--   7) Walls: forced row level security with a RESTRICTIVE deny, ENABLE ALWAYS append-only walls, truncate refused, a DDL guard, a drift census, a property proof, a self-audit
--      that joins the E225 ledger, rights through the catalog race helper, an install line on the E225 ledger.
-- RULE 52: S = the doors are reached only by the engine (service role) on its own machine; the alert is signed with the answer keys (Ed25519 AND ML-DSA-65) and mailed through
--   the local mail server to the restricted Hub mailbox security@anexomail.com (AD05); M = N/A; L = this file. Road of the site: WebTransport primary, HTTP/3 fallback.
-- E-SERIES-READ: E225 (org_ledger_append225 and org_system_ledger225: install and policy lines with SHA-256 AND SHA-512), E269 (the signed alert row of the recovery vault:, E265
--   text hashed by the database, signature and mail stamp set once by the engine), E282 (the C2SP shape of an idempotent door with an advisory lock), E284 (forced RLS +
--   RESTRICTIVE deny + ENABLE ALWAYS walls + DDL guard + catalog race helper + one-statement install), E286 (the ladder that only climbs, refusals as lines).
-- SCHEMA-FIRST: org_system_ledger225 (kind, subject, payload); nothing else of the older files is read or changed.
-- ADVANCE-RESEARCH: [K11.2] Elastic prebuilt rules "Potential Successful SSH Brute Force Attack" and "Potential Password Spraying Attack via SSH"; journald trusted
--   fields (_COMM, _EXE, _UID can not be set by the client, SYSLOG_IDENTIFIER can: the engine believes only the trusted ones); fail2ban CVE-2026-109786 (a
--   crafted user name moved the banned address; the engine reads the address from the end of the line); CrowdSec profiles duration_expr (a ban that grows with each earlier decision for the same address); nftables sets with flags interval,timeout
--   (a /24 with its own timeout; an address inside a banned prefix overlaps, so address bans and network bans live in different sets, proven in the kernel of the test
--   machine 28 Dec 2026); fail2ban recidive jail (the repeat offender gets the long ban); OpenSSH 10 PerSourcePenalties (the brake, ROOT-10); nftables dynamic sets with timeout (the guard, ROOT-12); RFC 3912 whois and the RIR whois servers (country,
--   netname, abuse contact); NIST SP 800-61r3 (incident handling: detect, record, notify); NIST SP 800-92 (log management: one record, tamper evident); RFC 3834 (Auto-Submitted
--   on machine mail).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E287.sql
-- IDEMPOTENT: run twice changes nothing; every write door is idempotent by its batch id or key and takes pg_advisory_xact_lock.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e287$
begin
  execute $s0001$select set_config('anexo.e287_install', 'on', false)
$s0001$;
  execute $s0002$select set_config('check_function_bodies', 'off', false)
$s0002$;
  execute $s0003$   -- the doors name each other in either order; every body is proven by the selftest below

-- 0) CATALOG RACE HELPER (E275 stopped on his server on "tuple concurrently updated")
create or replace function pg_temp.e287_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then perform pg_sleep(0.2 + random() * 0.3); else raise; end if;
    end;
  end loop;
end
$f$
$s0003$;
  execute $s0004$-- 0b) PRE-CHECK: the older file this one stands on (nothing is changed when it is missing)
do $pre$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E287: run E225 first (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.attach_mth265(text[])') is null or to_regprocedure('public.attach_incl_ok265(text,bigint,bigint,text,text[])') is null then
    raise exception 'E287: run E265 first (attach_mth265, attach_incl_ok265); nothing was changed';
  end if;
end
$pre$
$s0004$;
  execute $s0005$-- 1) TABLES ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.ssh_watch_policy287 (
  id int primary key default 1,
  floor int not null default 20,
  rate int not null default 6,
  ban_days int not null default 30,
  storm_bans int not null default 25,
  digest_hour_pkt int not null default 8,
  net_min int not null default 3,
  escalate int not null default 6,
  max_ban_days int not null default 3650,
  trusted_nets text[] not null default array['PTCL', 'PTCLBB-PK'],
  trusted_countries text[] not null default array['PK'],
  trusted_prefixes cidr[] not null default array['182.178.0.0/16', '182.185.0.0/16', '39.37.0.0/16', '119.155.0.0/16']::cidr[],
  mailbox text not null default 'security@anexomail.com',
  updated_at timestamptz not null default now(),
  constraint ssh_watch_policy287_one check (id = 1),
  constraint ssh_watch_policy287_floor check (floor between 3 and 200),
  constraint ssh_watch_policy287_rate check (rate between 1 and 60),
  constraint ssh_watch_policy287_days check (ban_days between 1 and 3650),
  constraint ssh_watch_policy287_storm check (storm_bans between 1 and 10000),
  constraint ssh_watch_policy287_hour check (digest_hour_pkt between 0 and 23),
  constraint ssh_watch_policy287_net check (net_min between 2 and 50),
  constraint ssh_watch_policy287_escalate check (escalate between 2 and 20),
  constraint ssh_watch_policy287_max check (max_ban_days between 30 and 3650),
  constraint ssh_watch_policy287_mailbox check (mailbox = 'security@anexomail.com'),
  constraint ssh_watch_policy287_lists check (cardinality(trusted_nets) between 1 and 20 and cardinality(trusted_countries) between 1 and 5)
)
$s0005$;
  execute $s0006$create table if not exists public.ssh_watch_ips287 (
  ip inet primary key,
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  failed bigint not null default 0,
  good bigint not null default 0,
  names text[] not null default '{}',
  country text,
  netname text,
  org_name text,
  abuse text,
  looked_up_at timestamptz,
  state text not null default 'watch',
  banned_at timestamptz,
  constraint ssh_watch_ips287_state check (state in ('watch', 'banned', 'trusted')),
  constraint ssh_watch_ips287_country check (country is null or country ~ '^[A-Z]{2}$'),
  constraint ssh_watch_ips287_counts check (failed >= 0 and good >= 0),
  constraint ssh_watch_ips287_text check (coalesce(netname, '') !~ '[[:cntrl:]]' and coalesce(org_name, '') !~ '[[:cntrl:]]' and coalesce(abuse, '') !~ '[[:cntrl:]]'
                                          and length(coalesce(netname, '')) <= 120 and length(coalesce(org_name, '')) <= 120 and length(coalesce(abuse, '')) <= 120),
  constraint ssh_watch_ips287_names check (cardinality(names) <= 20)
)
$s0006$;
  execute $s0007$create index if not exists ssh_watch_ips287_lookup on public.ssh_watch_ips287 (failed desc) where country is null
$s0007$;
  execute $s0008$create table if not exists public.ssh_watch_events287 (
  seq bigint primary key,
  at timestamptz not null default now(),
  kind text not null,
  ip inet,
  n bigint not null default 1,
  batch text not null,
  detail jsonb not null default '{}'::jsonb,
  prev256 text not null,
  prev512 text not null,
  line256 text not null,
  line512 text not null,
  constraint ssh_watch_events287_kind check (kind in ('failed', 'good', 'ban', 'guard_on', 'guard_off', 'decide', 'netban', 'sshd', 'integrity')),
  constraint ssh_watch_events287_hash check (line256 ~ '^[0-9a-f]{64}$' and line512 ~ '^[0-9a-f]{128}$' and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'),
  constraint ssh_watch_events287_n check (n between 1 and 100000000)
)
$s0008$;
  execute $s0009$create index if not exists ssh_watch_events287_at on public.ssh_watch_events287 (at)
$s0009$;
  execute $s0010$create index if not exists ssh_watch_events287_failed_ip on public.ssh_watch_events287 (ip, at) where kind = 'failed'
$s0010$;
  execute $s0011$create table if not exists public.ssh_watch_batches287 (
  batch text primary key,
  at timestamptz not null default now(),
  body256 text not null,
  constraint ssh_watch_batches287_shape check (batch ~ '^[0-9a-f]{64}$' and body256 ~ '^[0-9a-f]{64}$')
)
$s0011$;
  execute $s0012$-- L2 + L3: every ban DECIDED by the database; the engine puts it into the kernel and stamps applied_at once; a ban ends by its own time, never by hand
create table if not exists public.ssh_watch_bans287 (
  id bigserial primary key,
  decided_at timestamptz not null default now(),
  target cidr not null,
  kind text not null,
  reason text not null,
  days int not null,
  until timestamptz not null,
  step int not null default 1,
  score int not null default 0,
  applied_at timestamptz,
  constraint ssh_watch_bans287_kind check (kind in ('address', 'network')),
  constraint ssh_watch_bans287_reason check (reason in ('failed_floor', 'returning', 'network_neighbours', 'ipv6_host')),
  constraint ssh_watch_bans287_days check (days between 1 and 3650),
  constraint ssh_watch_bans287_until check (until > decided_at),
  constraint ssh_watch_bans287_shape check ((kind = 'address' and masklen(target) = case when family(target) = 4 then 32 else 128 end)
                                            or (kind = 'network' and ((family(target) = 4 and masklen(target) = 24) or (family(target) = 6 and masklen(target) = 64)))),
  constraint ssh_watch_bans287_step check (step between 1 and 20),
  constraint ssh_watch_bans287_score check (score between 0 and 100)
)
$s0012$;
  execute $s0013$create index if not exists ssh_watch_bans287_active on public.ssh_watch_bans287 (until)
$s0013$;
  execute $s0014$create index if not exists ssh_watch_bans287_target on public.ssh_watch_bans287 using gist (target inet_ops)
$s0014$;
  execute $s0015$create table if not exists public.ssh_watch_alerts287 (
  id bigserial primary key,
  at timestamptz not null default now(),
  kind text not null,
  level text not null,
  ip inet,
  day_pkt date,
  text text not null,
  text256 text not null,
  text512 text not null,
  state text not null default 'queued',
  tries int not null default 0,
  last_reason text,
  next_try_at timestamptz not null default now(),
  sent_at timestamptz,
  constraint ssh_watch_alerts287_kind check (kind in ('signin_known', 'signin_new_place', 'guard_off', 'ban_storm', 'digest', 'brute_success', 'integrity_change', 'spray')),
  constraint ssh_watch_alerts287_level check (level in ('critical', 'high', 'info')),
  constraint ssh_watch_alerts287_state check (state in ('queued', 'sent', 'failed')),
  constraint ssh_watch_alerts287_hash check (text256 ~ '^[0-9a-f]{64}$' and text512 ~ '^[0-9a-f]{128}$'),
  constraint ssh_watch_alerts287_text check (length(text) between 20 and 20000),
  constraint ssh_watch_alerts287_tries check (tries between 0 and 12),
  constraint ssh_watch_alerts287_sent check ((state = 'sent') = (sent_at is not null))
)
$s0015$;
  execute $s0016$create unique index if not exists ssh_watch_alerts287_digest on public.ssh_watch_alerts287 (day_pkt) where kind = 'digest'
$s0016$;
  execute $s0017$create index if not exists ssh_watch_alerts287_kind_ip on public.ssh_watch_alerts287 (kind, ip, at)
$s0017$;
  execute $s0018$-- incidents (NIST SP 800-61r3): one per critical alert; states only forward (open -> contained -> closed); a close needs a written reason
create table if not exists public.ssh_watch_incidents287 (
  id bigserial primary key,
  opened_at timestamptz not null default now(),
  alert_id bigint not null unique references public.ssh_watch_alerts287 (id),
  kind text not null,
  ip inet,
  state text not null default 'open',
  contained_at timestamptz,
  closed_at timestamptz,
  close_reason text,
  reason256 text,
  constraint ssh_watch_incidents287_state check (state in ('open', 'contained', 'closed')),
  constraint ssh_watch_incidents287_times check ((state = 'open' and contained_at is null and closed_at is null)
                                                 or (state = 'contained' and contained_at is not null and closed_at is null)
                                                 or (state = 'closed' and closed_at is not null and close_reason is not null and reason256 ~ '^[0-9a-f]{64}$')),
  constraint ssh_watch_incidents287_reason check (close_reason is null or length(close_reason) between 10 and 2000)
)
$s0018$;
  execute $s0019$create index if not exists ssh_watch_incidents287_open on public.ssh_watch_incidents287 (id) where state <> 'closed'
$s0019$;
  execute $s0020$-- daily heads of the record: RFC 9162 Merkle root of one PKT day's lines, chained head to head (SHA-256 AND SHA-512); append only
create table if not exists public.ssh_watch_heads287 (
  day_pkt date primary key,
  made_at timestamptz not null default now(),
  first_seq bigint not null,
  last_seq bigint not null,
  size int not null,
  root256 text not null,
  prev256 text not null,
  prev512 text not null,
  head256 text not null,
  head512 text not null,
  constraint ssh_watch_heads287_size check (size between 1 and 5000000 and last_seq >= first_seq),
  constraint ssh_watch_heads287_hash check (root256 ~ '^[0-9a-f]{64}$' and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'
                                            and head256 ~ '^[0-9a-f]{64}$' and head512 ~ '^[0-9a-f]{128}$')
)
$s0020$;
  execute $s0021$create index if not exists ssh_watch_alerts287_due on public.ssh_watch_alerts287 (id) where state = 'queued'
$s0021$;
  execute $s0022$insert into public.ssh_watch_policy287 (id) values (1) on conflict (id) do nothing
$s0022$;
  execute $s0023$-- 2) PURE RULES ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_h256_287(t text) returns text language sql immutable strict set search_path = pg_catalog as
$f$ select encode(sha256(convert_to(t, 'UTF8')), 'hex') $f$
$s0023$;
  execute $s0024$create or replace function public.ssh_watch_h512_287(t text) returns text language sql immutable strict set search_path = pg_catalog as
$f$ select encode(sha512(convert_to(t, 'UTF8')), 'hex') $f$
$s0024$;
  execute $s0025$-- the one sign-in rule: his own network AND his own country = info; anything else, or not known yet = critical
-- info only when country AND network name AND the address range are all his; his network name in a range never seen = high (look at it); anything
-- else = critical. The range matters because a network owner can write any name and country into his own registry record, but can not move his
-- addresses into another network's routed range.
create or replace function public.ssh_watch_signin_level287(p_country text, p_net text, p_countries text[], p_nets text[], p_ip inet, p_prefixes cidr[]) returns text
language sql immutable set search_path = pg_catalog as
$f$ select case when p_country is null or p_net is null or not (p_country = any(p_countries) and upper(p_net) = any(p_nets)) then 'critical'
                when p_ip is not null and exists (select 1 from unnest(p_prefixes) x where p_ip <<= x) then 'info' else 'high' end $f$
$s0025$;
  execute $s0026$-- a stricter policy only: a lower floor and rate, a longer ban, a lower storm level; the lists and the mailbox never widen
create or replace function public.ssh_watch_stricter287(o public.ssh_watch_policy287, n public.ssh_watch_policy287) returns boolean language sql immutable set search_path = pg_catalog, public as
$f$ select n.floor <= o.floor and n.rate <= o.rate and n.ban_days >= o.ban_days and n.storm_bans <= o.storm_bans and n.net_min <= o.net_min and n.escalate >= o.escalate
           and n.max_ban_days >= o.max_ban_days and n.mailbox = o.mailbox
           and n.trusted_nets <@ o.trusted_nets and n.trusted_countries <@ o.trusted_countries $f$
$s0026$;
  execute $s0027$-- clean text from whois or a log: printable only, at most 120 letters
create or replace function public.ssh_watch_clean287(t text) returns text language sql immutable set search_path = pg_catalog as
$f$ select nullif(left(btrim(regexp_replace(coalesce(t, ''), '[^[:print:]]', '', 'g')), 120), '') $f$
$s0027$;
  execute $s0028$create or replace function public.ssh_watch_pkt287(t timestamptz) returns text language sql stable set search_path = pg_catalog as
$f$ select to_char(t at time zone 'UTC', 'YYYY-MM-DD HH24:MI:SS') || ' UTC (' || to_char(t at time zone 'Asia/Karachi', 'DD Mon YYYY HH24:MI') || ' PKT)' $f$
$s0028$;
  execute $s0029$-- the place of one address in plain words for an alert
create or replace function public.ssh_watch_place287(r public.ssh_watch_ips287) returns text language sql stable set search_path = pg_catalog, public as
$f$ select 'Address: ' || host(r.ip) || E'\n'
        || 'Country: ' || coalesce(r.country, 'not known yet') || E'\n'
        || 'Network: ' || coalesce(r.netname, 'not known yet') || E'\n'
        || 'Organisation: ' || coalesce(r.org_name, 'not known yet') || E'\n'
        || 'Abuse contact: ' || coalesce(r.abuse, 'not known yet') || E'\n'
        || 'Failed tries from this address: ' || r.failed || E'\n'
        || 'Good sign-ins from this address: ' || r.good || E'\n'
        || 'Names it tried: ' || coalesce(nullif(array_to_string(r.names, ', '), ''), 'none') || E'\n'
        || 'First seen: ' || public.ssh_watch_pkt287(r.first_seen) || E'\n'
        || 'State: ' || r.state $f$
$s0029$;
  execute $s0030$-- 3) CHAIN ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_event_add287(p_kind text, p_ip inet, p_n bigint, p_batch text, p_detail jsonb) returns bigint language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare v_prev text := coalesce(current_setting('anexo.e287_door', true), ''); last public.ssh_watch_events287; s bigint; p256 text; p512 text; line text;
begin
  select * into last from public.ssh_watch_events287 order by seq desc limit 1 for update;
  if not found then s := 1; p256 := repeat('0', 64); p512 := repeat('0', 128);
  else s := last.seq + 1; p256 := last.line256; p512 := last.line512; end if;
  line := s || '|' || p_kind || '|' || coalesce(host(p_ip), '-') || '|' || p_n || '|' || p_batch || '|' || coalesce(p_detail, '{}'::jsonb)::text || '|' || p256 || '|' || p512;
  perform set_config('anexo.e287_door', 'on', true);
  insert into public.ssh_watch_events287 (seq, kind, ip, n, batch, detail, prev256, prev512, line256, line512)
  values (s, p_kind, p_ip, p_n, p_batch, coalesce(p_detail, '{}'::jsonb), p256, p512, public.ssh_watch_h256_287(line), public.ssh_watch_h512_287(line));
  perform set_config('anexo.e287_door', v_prev, true);
  return s;
end
$f$
$s0030$;
  execute $s0031$create or replace function public.ssh_watch_verify287() returns jsonb language plpgsql stable set search_path = pg_catalog, public as $f$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1; line text;
begin
  for r in select * from public.ssh_watch_events287 order by seq loop
    line := r.seq || '|' || r.kind || '|' || coalesce(host(r.ip), '-') || '|' || r.n || '|' || r.batch || '|' || r.detail::text || '|' || r.prev256 || '|' || r.prev512;
    if r.seq <> want or r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order'); end if;
    if public.ssh_watch_h256_287(line) <> r.line256 then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if public.ssh_watch_h512_287(line) <> r.line512 then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512'); end if;
    p256 := r.line256; p512 := r.line512; want := want + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', want - 1, 'head256', p256, 'head512', p512);
end
$f$
$s0031$;
  execute $s0032$-- 4) ALERTS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_alert_add287(p_kind text, p_level text, p_ip inet, p_day date, p_text text) returns bigint language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare v_prev text := coalesce(current_setting('anexo.e287_door', true), ''); v_id bigint;
begin
  -- FLOOD BRAKE: one alert per kind and address in ten minutes; a critical alert always passes (the inbox of security@ must stay readable)
  if p_level <> 'critical' and p_kind <> 'digest'
     and exists (select 1 from public.ssh_watch_alerts287 a where a.kind = p_kind and a.ip is not distinct from p_ip and a.at > now() - interval '10 minutes') then
    return null;
  end if;
  perform set_config('anexo.e287_door', 'on', true);
  insert into public.ssh_watch_alerts287 (kind, level, ip, day_pkt, text, text256, text512)
  values (p_kind, p_level, p_ip, p_day, p_text, public.ssh_watch_h256_287(p_text), public.ssh_watch_h512_287(p_text))
  on conflict (day_pkt) where kind = 'digest' do nothing
  returning ssh_watch_alerts287.id into v_id;
  -- every critical alert opens an incident (NIST SP 800-61r3), closed only by the close door with a written reason
  if v_id is not null and p_level = 'critical' then
    insert into public.ssh_watch_incidents287 (alert_id, kind, ip) values (v_id, p_kind, p_ip) on conflict (alert_id) do nothing;
  end if;
  perform set_config('anexo.e287_door', v_prev, true);
  return v_id;
end
$f$
$s0032$;
  execute $s0033$-- the alerts the engine must mail now (oldest first, at most p_limit)
create or replace function public.ssh_watch_due287(p_limit int default 20) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'kind', a.kind, 'level', a.level, 'ip', host(a.ip), 'text', a.text, 'text256', a.text256) order by (a.level = 'critical') desc, a.id), '[]'::jsonb)
    from (select * from public.ssh_watch_alerts287 where state = 'queued' and next_try_at <= now()
           order by (level = 'critical') desc, id limit greatest(1, least(coalesce(p_limit, 20), 100))) a $f$
$s0033$;
  execute $s0034$-- the engine reports one send; the text hash must match; states only go forward; 12 failed tries = failed for ever (the Hub census shows it)
create or replace function public.ssh_watch_mailed287(p_id bigint, p_text256 text, p_ok boolean, p_reason text default null) returns jsonb language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare a public.ssh_watch_alerts287;
begin
  perform pg_advisory_xact_lock(hashtext('ssh_watch_mailed287'), (p_id % 2147483647)::int);
  select * into a from public.ssh_watch_alerts287 where id = p_id for update;
  if not found then return jsonb_build_object('ok', false, 'why', 'no_such_alert'); end if;
  if a.state <> 'queued' then return jsonb_build_object('ok', a.state = 'sent' and p_ok, 'why', 'already_' || a.state); end if;
  if p_text256 is distinct from a.text256 then return jsonb_build_object('ok', false, 'why', 'text_differs'); end if;
  perform set_config('anexo.e287_door', 'on', true);
  if p_ok then
    update public.ssh_watch_alerts287 set state = 'sent', sent_at = now(), tries = least(tries + 1, 12), last_reason = null where id = p_id;
  else
    update public.ssh_watch_alerts287 set tries = least(tries + 1, 12), last_reason = public.ssh_watch_clean287(p_reason),
           -- a mail server down for an hour never loses an alert: wait 1, 2, 4 ... at most 60 minutes; a critical alert is tried for ever
           next_try_at = now() + make_interval(mins => least(60, (2 ^ least(tries, 6))::int)),
           state = case when tries + 1 >= 12 and level <> 'critical' then 'failed' else 'queued' end where id = p_id;
  end if;
  perform set_config('anexo.e287_door', '', true);
  return jsonb_build_object('ok', true);
end
$f$
$s0034$;
  execute $s0035$-- 4b) LAYERS 2 AND 3: THE BAN BRAIN --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the ban grows for a returning attacker: base days, then x escalate for every earlier ban of the same address (or its network), never above the cap
create or replace function public.ssh_watch_ban_days287(p_before int, p_base int, p_escalate int, p_cap int) returns int language sql immutable set search_path = pg_catalog as
$f$ select least(greatest(p_cap, 1)::numeric, greatest(1::numeric, greatest(p_base, 1)::numeric * power(greatest(p_escalate, 2)::numeric, least(greatest(coalesce(p_before, 0), 0), 12))))::int $f$
$s0035$;
  execute $s0036$-- risk score 0..100 of one address from facts only: tries, how many names it guessed, banned neighbours in its /24, a country that is not his, no good sign-in ever
create or replace function public.ssh_watch_score287(p_failed bigint, p_names int, p_neighbours int, p_foreign boolean, p_good bigint) returns int language sql immutable set search_path = pg_catalog as
$f$ select case when coalesce(p_good, 0) > 0 then 0 else least(100,
            least(40, (ln(greatest(coalesce(p_failed, 0), 0) + 1) * 8)::int)
          + least(20, greatest(coalesce(p_names, 0) - 1, 0) * 4)
          + least(20, greatest(coalesce(p_neighbours, 0), 0) * 5)
          + case when coalesce(p_foreign, true) then 20 else 0 end) end $f$
$s0036$;
  execute $s0037$-- the network of one address: /24 for IPv4, /64 for IPv6
create or replace function public.ssh_watch_net287(p_ip inet) returns cidr language sql immutable strict set search_path = pg_catalog as
$f$ select set_masklen(network(set_masklen(p_ip, case when family(p_ip) = 4 then 24 else 64 end)), case when family(p_ip) = 4 then 24 else 64 end)::cidr $f$
$s0037$;
  execute $s0038$-- may this target ever be banned? never when it holds a trusted address (his own network and country) or a good sign-in that raised no critical alert;
-- an address that guessed the password (brute_success) or signed in from a foreign place is NOT protected, so it can still be banned
create or replace function public.ssh_watch_may_ban287(p_target cidr) returns boolean language sql stable set search_path = pg_catalog, public as
$f$ select not exists (select 1 from public.ssh_watch_ips287 i where i.ip <<= p_target
                         and (i.state = 'trusted' or (i.good > 0 and not exists (select 1 from public.ssh_watch_alerts287 a where a.ip = i.ip and a.level = 'critical')))) $f$
$s0038$;
  execute $s0039$-- one decision for one address after its counts changed (called by the note door, inside its lock)
create or replace function public.ssh_watch_decide287(p_ip inet, p_batch text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v_prev text := coalesce(current_setting('anexo.e287_door', true), ''); pol public.ssh_watch_policy287; r public.ssh_watch_ips287; before int; d int; sc int; neigh int; net cidr; tgt cidr; kind text; why text; nb int; made int := 0;
begin
  select * into pol from public.ssh_watch_policy287 where id = 1;
  select * into r from public.ssh_watch_ips287 where ip = p_ip;
  if not found then return jsonb_build_object('ok', true, 'made', 0, 'why', 'never_seen'); end if;
  if not public.ssh_watch_may_ban287(set_masklen(p_ip, case when family(p_ip) = 4 then 32 else 128 end)::cidr) then return jsonb_build_object('ok', true, 'made', 0, 'why', 'never_his_own'); end if;
  if r.failed < pol.floor then return jsonb_build_object('ok', true, 'made', 0, 'why', 'below_floor'); end if;
  net := public.ssh_watch_net287(p_ip);
  tgt := case when family(p_ip) = 6 then net else set_masklen(p_ip, 32)::cidr end;
  kind := case when family(p_ip) = 6 then 'network' else 'address' end;
  if exists (select 1 from public.ssh_watch_bans287 b where b.until > now() and (b.target >>= tgt)) then return jsonb_build_object('ok', true, 'made', 0, 'why', 'already_banned'); end if;
  if not public.ssh_watch_may_ban287(tgt) then return jsonb_build_object('ok', true, 'made', 0, 'why', 'holds_his_address'); end if;
  select count(*) into before from public.ssh_watch_bans287 b where b.target >>= tgt or b.target <<= tgt;
  select count(distinct b.target) into neigh from public.ssh_watch_bans287 b where b.kind = 'address' and b.target <<= net and b.until > now();
  sc := public.ssh_watch_score287(r.failed, cardinality(r.names), neigh, not (coalesce(r.country, '') = any(pol.trusted_countries)), 0);
  d := public.ssh_watch_ban_days287(before, pol.ban_days, pol.escalate, pol.max_ban_days);
  why := case when family(p_ip) = 6 then 'ipv6_host' when before > 0 then 'returning' else 'failed_floor' end;
  perform set_config('anexo.e287_door', 'on', true);
  insert into public.ssh_watch_bans287 (target, kind, reason, days, until, step, score) values (tgt, kind, why, d, now() + make_interval(days => d), least(before + 1, 20), sc);
  update public.ssh_watch_ips287 set state = 'banned', banned_at = coalesce(banned_at, now()) where ip = p_ip and state <> 'banned';
  perform set_config('anexo.e287_door', v_prev, true);
  perform public.ssh_watch_event_add287('decide', p_ip, 1, p_batch, jsonb_build_object('target', tgt::text, 'days', d, 'step', least(before + 1, 20), 'score', sc, 'why', why));
  made := 1;
  -- L3: enough banned neighbours in one IPv4 /24 = the whole network, unless it holds one of his addresses
  if family(p_ip) = 4 then
    select count(distinct b.target) into nb from public.ssh_watch_bans287 b where b.kind = 'address' and b.target <<= net and b.until > now();
    if nb >= pol.net_min and public.ssh_watch_may_ban287(net)
       and not exists (select 1 from public.ssh_watch_bans287 b where b.kind = 'network' and b.target = net and b.until > now()) then
      select count(*) into before from public.ssh_watch_bans287 b where b.kind = 'network' and b.target = net;
      d := public.ssh_watch_ban_days287(before, pol.ban_days, pol.escalate, pol.max_ban_days);
      perform set_config('anexo.e287_door', 'on', true);
      insert into public.ssh_watch_bans287 (target, kind, reason, days, until, step, score) values (net, 'network', 'network_neighbours', d, now() + make_interval(days => d), least(before + 1, 20), least(100, nb * 20));
      perform set_config('anexo.e287_door', v_prev, true);
      perform public.ssh_watch_event_add287('netban', null, nb, p_batch, jsonb_build_object('target', net::text, 'days', d, 'addresses', nb));
      made := made + 1;
    end if;
  end if;
  return jsonb_build_object('ok', true, 'made', made, 'days', d, 'score', sc);
end
$f$
$s0039$;
  execute $s0040$-- the bans the engine must put into the kernel now (decided, not yet applied, still running), with the seconds left
create or replace function public.ssh_watch_bans_due287(p_limit int default 500) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'target', b.target::text, 'kind', b.kind, 'family', family(b.target),
                                                'seconds', greatest(60, floor(extract(epoch from (b.until - now())))::bigint)) order by b.id), '[]'::jsonb)
    from (select * from public.ssh_watch_bans287 where applied_at is null and until > now() order by id limit greatest(1, least(coalesce(p_limit, 500), 5000))) b $f$
$s0040$;
  execute $s0041$-- every running ban (for the engine after a restart or a reboot: the kernel forgets, the database does not)
create or replace function public.ssh_watch_bans_active287(p_after bigint default 0, p_limit int default 2000) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'target', b.target::text, 'kind', b.kind, 'family', family(b.target),
                                                'seconds', greatest(60, floor(extract(epoch from (b.until - now())))::bigint)) order by b.id), '[]'::jsonb)
    from (select * from public.ssh_watch_bans287 where until > now() and id > coalesce(p_after, 0) order by id limit greatest(1, least(coalesce(p_limit, 2000), 5000))) b $f$
$s0041$;
  execute $s0042$-- the engine stamps a ban as put into the kernel, once
create or replace function public.ssh_watch_ban_applied287(p_id bigint) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare n int; v_prev text := coalesce(current_setting('anexo.e287_door', true), '');
begin
  perform set_config('anexo.e287_door', 'on', true);
  update public.ssh_watch_bans287 set applied_at = now() where id = p_id and applied_at is null;
  get diagnostics n = row_count;
  perform set_config('anexo.e287_door', v_prev, true);
  return jsonb_build_object('ok', true, 'stamped', n = 1);
end
$f$
$s0042$;
  execute $s0043$-- the five layers in one answer (numbers and states only)
create or replace function public.ssh_watch_layers287() returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ with g as (select kind from public.ssh_watch_events287 where kind in ('guard_on', 'guard_off') order by seq desc limit 1),
         sd as (select detail from public.ssh_watch_events287 where kind = 'sshd' order by seq desc limit 1)
    select jsonb_build_array(
      jsonb_build_object('layer', 1, 'name', 'Kernel rate guard', 'on', coalesce((select kind = 'guard_on' from g), false)),
      jsonb_build_object('layer', 2, 'name', 'Address bans', 'on', true,
                         'running', (select count(*) from public.ssh_watch_bans287 where kind = 'address' and until > now()),
                         'waiting', (select count(*) from public.ssh_watch_bans287 where kind = 'address' and until > now() and applied_at is null)),
      jsonb_build_object('layer', 3, 'name', 'Network bans', 'on', true,
                         'running', (select count(*) from public.ssh_watch_bans287 where kind = 'network' and until > now()),
                         'waiting', (select count(*) from public.ssh_watch_bans287 where kind = 'network' and until > now() and applied_at is null)),
      jsonb_build_object('layer', 4, 'name', 'Sign-in door', 'on', coalesce((select (detail ->> 'brake')::boolean from sd), false),
                         'brake', coalesce((select (detail ->> 'brake')::boolean from sd), false), 'key_only', coalesce((select (detail ->> 'key_only')::boolean from sd), false)),
      jsonb_build_object('layer', 5, 'name', 'Watch and alerts', 'on', coalesce((public.ssh_watch_verify287() ->> 'ok')::boolean, false),
                         'sent_24h', (select count(*) from public.ssh_watch_alerts287 where state = 'sent' and sent_at > now() - interval '24 hours'),
                         'queued', (select count(*) from public.ssh_watch_alerts287 where state = 'queued'))) $f$
$s0043$;
  execute $s0044$-- 5) THE NOTE DOOR: one batch of the engine (idempotent by its batch id) ----------------------------------------------------------------------------------------------------------------------
--   p_items: [{"ip":"1.2.3.4","failed":3,"good":0,"names":["root"],"good_user":"root","good_method":"password",
--              "country":"PK","netname":"PTCL","org":"...","abuse":"..."}]   (the place only for a good sign-in, looked up before)
--   p_guard: {"seen":true,"on":true,"new_bans":["1.2.3.4"]}
create or replace function public.ssh_watch_note287(p_batch text, p_items jsonb, p_guard jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare pol public.ssh_watch_policy287; it jsonb; v_ip inet; r public.ssh_watch_ips287; nf bigint; ng bigint; lv text; nm text[]; b text; nb int := 0; alerts int := 0;
        v_body256 text; last_guard text; storm_n bigint; decided int := 0; sd jsonb; brute boolean := false; ig jsonb; last_ig jsonb;
begin
  if p_batch !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'why', 'batch_shape'); end if;
  if jsonb_typeof(coalesce(p_items, '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_items, '[]'::jsonb)) > 5000 then return jsonb_build_object('ok', false, 'why', 'items_shape'); end if;
  v_body256 := public.ssh_watch_h256_287(coalesce(p_items, '[]'::jsonb)::text || '|' || coalesce(p_guard, '{}'::jsonb)::text);
  perform pg_advisory_xact_lock(hashtext('ssh_watch_note287'));
  if exists (select 1 from public.ssh_watch_batches287 where batch = p_batch) then
    return jsonb_build_object('ok', true, 'already', true, 'same', (select v_body256 = x.body256 from public.ssh_watch_batches287 x where x.batch = p_batch));
  end if;
  select * into pol from public.ssh_watch_policy287 where id = 1;
  perform set_config('anexo.e287_door', 'on', true);
  insert into public.ssh_watch_batches287 (batch, body256) values (p_batch, v_body256);
  for it in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    begin v_ip := (it ->> 'ip')::inet; exception when others then continue; end;
    if masklen(v_ip) <> (case when family(v_ip) = 4 then 32 else 128 end) then continue; end if;
    nf := greatest(0, least(coalesce((it ->> 'failed')::bigint, 0), 100000000));
    ng := greatest(0, least(coalesce((it ->> 'good')::bigint, 0), 100000));
    if nf = 0 and ng = 0 then continue; end if;
    select coalesce(array_agg(distinct public.ssh_watch_clean287(x)) filter (where public.ssh_watch_clean287(x) is not null), '{}') into nm
      from jsonb_array_elements_text(coalesce(it -> 'names', '[]'::jsonb)) x;
    insert into public.ssh_watch_ips287 as t (ip, failed, good, names) values (v_ip, nf, ng, nm[1:20])
    on conflict (ip) do update set last_seen = now(), failed = t.failed + nf, good = t.good + ng,
                                   names = (select coalesce(array_agg(distinct y), '{}') from unnest(t.names || nm) y)[1:20];
    if ng > 0 and it ? 'country' then
      update public.ssh_watch_ips287 set country = case when upper(coalesce(it ->> 'country', '')) ~ '^[A-Z]{2}$' then upper(it ->> 'country') end,
             netname = public.ssh_watch_clean287(it ->> 'netname'), org_name = public.ssh_watch_clean287(it ->> 'org'), abuse = public.ssh_watch_clean287(it ->> 'abuse'),
             looked_up_at = now() where ssh_watch_ips287.ip = v_ip;
    end if;
    if nf > 0 then perform public.ssh_watch_event_add287('failed', v_ip, nf, p_batch, jsonb_build_object('names', nm[1:20])); end if;
    if nf > 0 then decided := decided + coalesce((public.ssh_watch_decide287(v_ip, p_batch) ->> 'made')::int, 0); end if;
    if ng > 0 then
      select * into r from public.ssh_watch_ips287 where ssh_watch_ips287.ip = v_ip;
      lv := public.ssh_watch_signin_level287(r.country, r.netname, pol.trusted_countries, pol.trusted_nets, v_ip, pol.trusted_prefixes);
      -- a good sign-in right after many failed tries from the same address = a password that was guessed (critical, even from his own network)
      brute := coalesce((select sum(e.n) from public.ssh_watch_events287 e where e.kind = 'failed' and e.ip = v_ip and e.at > now() - interval '1 hour'), 0) >= 5;
      if brute then lv := 'critical'; end if;
      if lv = 'info' and not brute and r.state <> 'trusted' then update public.ssh_watch_ips287 set state = 'trusted' where ssh_watch_ips287.ip = v_ip; r.state := 'trusted'; end if;
      perform public.ssh_watch_event_add287('good', v_ip, ng, p_batch, jsonb_build_object('user', public.ssh_watch_clean287(it ->> 'good_user'), 'method', public.ssh_watch_clean287(it ->> 'good_method'), 'level', lv));
      perform public.ssh_watch_alert_add287(case when brute then 'brute_success' when lv = 'info' then 'signin_known' else 'signin_new_place' end, lv, v_ip, null,
        case when brute then 'CRITICAL: a good sign-in right after 5 or more failed tries from the same address in the last hour. A password may have been guessed. If this was not you, change the root password now and tell Claude.'
             when lv = 'info' then 'A good sign-in to the server, from your own network and country.'
             when lv = 'high' then 'HIGH: a good sign-in from your network name and country, but from an address range never seen for you before. If this was you, nothing to do; if not, change the root password now and tell Claude.' else 'CRITICAL: a good sign-in to the server from a network or country that is NOT yours (or not known yet). If this was not you, change the root password and tell Claude at once.' end
        || E'\n\n' || 'Server: mail.anexomail.com' || E'\n' || 'User: ' || coalesce(public.ssh_watch_clean287(it ->> 'good_user'), 'unknown') || E'\n'
        || 'Way: ' || coalesce(public.ssh_watch_clean287(it ->> 'good_method'), 'unknown') || E'\n' || 'When: ' || public.ssh_watch_pkt287(now()) || E'\n' || public.ssh_watch_place287(r));
      alerts := alerts + 1;
    end if;
  end loop;
  -- the guard of the kernel firewall (ROOT-12)
  if coalesce((p_guard ->> 'seen')::boolean, false) then
    select kind into last_guard from public.ssh_watch_events287 where kind in ('guard_on', 'guard_off') order by seq desc limit 1;
    if coalesce((p_guard ->> 'on')::boolean, false) then
      if last_guard is distinct from 'guard_on' then perform public.ssh_watch_event_add287('guard_on', null, 1, p_batch, '{}'::jsonb); end if;
    elsif last_guard is distinct from 'guard_off' then
      perform public.ssh_watch_event_add287('guard_off', null, 1, p_batch, '{}'::jsonb);
      perform public.ssh_watch_alert_add287('guard_off', 'critical', null, null,
        'CRITICAL: the sign-in guard of the server firewall is OFF. Attackers reach the sign-in door again. Run the sign-in guard line again (Claude gives it).'
        || E'\n\n' || 'Server: mail.anexomail.com' || E'\n' || 'When: ' || public.ssh_watch_pkt287(now()));
      alerts := alerts + 1;
    end if;
    -- after a break-in: the root keys file, /etc/ld.so.preload or a second root account changed (MITRE ATT&CK T1098.004, T1574.006, T1136); the first reading is the base, no alert
    if p_guard ? 'integrity' and jsonb_typeof(p_guard -> 'integrity') = 'object' then
      ig := jsonb_build_object('keys256', left(coalesce(p_guard -> 'integrity' ->> 'keys256', ''), 64), 'preload256', left(coalesce(p_guard -> 'integrity' ->> 'preload256', ''), 64),
                               'conf256', left(coalesce(p_guard -> 'integrity' ->> 'conf256', ''), 64),
                               'uid0', greatest(0, least(coalesce((p_guard -> 'integrity' ->> 'uid0')::int, 0), 1000)));
      select detail into last_ig from public.ssh_watch_events287 where kind = 'integrity' order by seq desc limit 1;
      if last_ig is distinct from ig then
        perform public.ssh_watch_event_add287('integrity', null, 1, p_batch, ig);
        if last_ig is not null or (ig ->> 'uid0')::int > 1 or ig ->> 'preload256' <> 'none' then
          perform public.ssh_watch_alert_add287('integrity_change', 'critical', null, null,
            'CRITICAL: a file that controls who can get into the server changed. If you did not change it yourself, tell Claude at once.' || E'\n\n'
            || 'Server: mail.anexomail.com' || E'\n' || 'When: ' || public.ssh_watch_pkt287(now()) || E'\n'
            || 'Root sign-in keys file: ' || case when last_ig is null then 'first reading' when last_ig ->> 'keys256' = ig ->> 'keys256' then 'unchanged' else 'CHANGED' end || E'\n'
            || 'Server settings (sign-in, sudo, PAM, cron): ' || case when last_ig is null then 'first reading' when last_ig ->> 'conf256' = ig ->> 'conf256' then 'unchanged' else 'CHANGED' end || E'\n'
            || 'Preload library file (/etc/ld.so.preload): ' || case when ig ->> 'preload256' = 'none' then 'absent (right)' else 'PRESENT' end || E'\n'
            || 'Accounts with root power: ' || (ig ->> 'uid0') || case when (ig ->> 'uid0')::int > 1 then ' (MORE THAN ONE)' else ' (right)' end);
          alerts := alerts + 1;
        end if;
      end if;
    end if;
    if p_guard ? 'sshd' and jsonb_typeof(p_guard -> 'sshd') = 'object' then
      sd := jsonb_build_object('brake', coalesce((p_guard -> 'sshd' ->> 'brake')::boolean, false), 'key_only', coalesce((p_guard -> 'sshd' ->> 'key_only')::boolean, false));
      if (select detail from public.ssh_watch_events287 where kind = 'sshd' order by seq desc limit 1) is distinct from sd then
        perform public.ssh_watch_event_add287('sshd', null, 1, p_batch, sd);
      end if;
    end if;
    for b in select * from jsonb_array_elements_text(coalesce(p_guard -> 'new_bans', '[]'::jsonb)) limit 5000 loop
      begin v_ip := b::inet; exception when others then continue; end;
      insert into public.ssh_watch_ips287 as t (ip, state, banned_at) values (v_ip, 'banned', now())
      on conflict (ip) do update set state = case when t.state = 'trusted' then t.state else 'banned' end, banned_at = coalesce(t.banned_at, now())
      where t.state <> 'banned';
      if found then perform public.ssh_watch_event_add287('ban', v_ip, 1, p_batch, '{}'::jsonb); nb := nb + 1; end if;
    end loop;
    select count(*) into storm_n from public.ssh_watch_events287 where kind = 'ban' and at > now() - interval '1 hour';
    if nb > 0 and storm_n >= pol.storm_bans and not coalesce((p_guard ->> 'initial')::boolean, false)
       and not exists (select 1 from public.ssh_watch_alerts287 where kind = 'ban_storm' and at > now() - interval '1 hour') then
      perform public.ssh_watch_alert_add287('ban_storm', 'high', null, null,
        'HIGH: a storm of attacks on the sign-in door. ' || storm_n || ' new addresses were banned by the firewall in the last hour. Nothing to do: they are dropped; this is for your record.'
        || E'\n\n' || 'Server: mail.anexomail.com' || E'\n' || 'When: ' || public.ssh_watch_pkt287(now()) || E'\n' || 'Banned addresses in total: '
        || (select count(*) from public.ssh_watch_ips287 where state = 'banned'));
      alerts := alerts + 1;
    end if;
  end if;
  alerts := alerts + public.ssh_watch_spray287();
  perform set_config('anexo.e287_door', '', true);
  return jsonb_build_object('ok', true, 'already', false, 'alerts', alerts, 'new_bans', nb, 'decided', decided);
end
$f$
$s0044$;
  execute $s0045$-- 6) WHOIS LOOKUPS: which addresses still need a country, and the door that keeps what the engine read --------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_lookup_due287(p_limit int default 5) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(host(i.ip) order by i.failed desc), '[]'::jsonb)
    from (select ip, failed from public.ssh_watch_ips287 where country is null and (looked_up_at is null or looked_up_at < now() - interval '1 day')
          order by failed desc limit greatest(1, least(coalesce(p_limit, 5), 50))) i $f$
$s0045$;
  execute $s0046$create or replace function public.ssh_watch_lookup_put287(p_ip text, p_country text, p_netname text, p_org text, p_abuse text) returns jsonb language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare v_ip inet; n int;
begin
  begin v_ip := p_ip::inet; exception when others then return jsonb_build_object('ok', false, 'why', 'ip_shape'); end;
  if p_country is not null and upper(p_country) !~ '^[A-Z]{2}$' then return jsonb_build_object('ok', false, 'why', 'country_shape'); end if;
  perform set_config('anexo.e287_door', 'on', true);
  update public.ssh_watch_ips287 set country = upper(p_country), netname = public.ssh_watch_clean287(p_netname), org_name = public.ssh_watch_clean287(p_org),
         abuse = public.ssh_watch_clean287(p_abuse), looked_up_at = now() where ssh_watch_ips287.ip = v_ip;
  get diagnostics n = row_count;
  perform set_config('anexo.e287_door', '', true);
  return jsonb_build_object('ok', n = 1);
end
$f$
$s0046$;
  execute $s0047$-- 7) THE DAILY SUMMARY (once a day after the digest hour, PKT; the unique index makes a second one impossible) --------------------------------------------------------------------------------------
create or replace function public.ssh_watch_digest287(p_now timestamptz default now()) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare pol public.ssh_watch_policy287; d date := (p_now at time zone 'Asia/Karachi')::date; t text; top text; good text; nf bigint; nip bigint; nb bigint; v_id bigint;
begin
  select * into pol from public.ssh_watch_policy287 where id = 1;
  perform public.ssh_watch_head_make287(d - 1);
  if extract(hour from p_now at time zone 'Asia/Karachi') < pol.digest_hour_pkt then return jsonb_build_object('ok', true, 'made', false, 'why', 'before_hour'); end if;
  if exists (select 1 from public.ssh_watch_alerts287 where kind = 'digest' and day_pkt = d) then return jsonb_build_object('ok', true, 'made', false, 'why', 'already'); end if;
  select coalesce(sum(n), 0), count(distinct ip) into nf, nip from public.ssh_watch_events287 where kind = 'failed' and at > p_now - interval '24 hours';
  select count(*) into nb from public.ssh_watch_events287 where kind = 'ban' and at > p_now - interval '24 hours';
  select string_agg(format('%s  %s tries  %s  %s  %s', host(x.ip), x.s, coalesce(i.country, '??'), coalesce(i.netname, '-'), i.state), E'\n' order by x.s desc) into top
    from (select ip, sum(n) s from public.ssh_watch_events287 where kind = 'failed' and at > p_now - interval '24 hours' group by ip order by sum(n) desc limit 15) x
    join public.ssh_watch_ips287 i on i.ip = x.ip;
  select string_agg(format('%s  %s  %s  %s', public.ssh_watch_pkt287(e.at), host(e.ip), coalesce(i.country, '??'), coalesce(i.netname, '-')), E'\n' order by e.seq) into good
    from public.ssh_watch_events287 e join public.ssh_watch_ips287 i on i.ip = e.ip where e.kind = 'good' and e.at > p_now - interval '24 hours';
  t := 'Daily summary of the server sign-in door (last 24 hours, ' || to_char(d, 'DD Mon YYYY') || ').' || E'\n\n'
    || 'Failed sign-in tries: ' || nf || ' from ' || nip || ' addresses' || E'\n'
    || 'New addresses banned by the firewall: ' || nb || E'\n'
    || 'Banned addresses in total: ' || (select count(*) from public.ssh_watch_ips287 where state = 'banned') || E'\n'
    || 'Running bans decided by the database: ' || (select count(*) from public.ssh_watch_bans287 where until > now()) || ' (networks: '
    || (select count(*) from public.ssh_watch_bans287 where kind = 'network' and until > now()) || ')' || E'\n'
    || 'Layers on: ' || (select count(*) from jsonb_array_elements(public.ssh_watch_layers287()) x where (x ->> 'on')::boolean) || ' of 5' || E'\n\n'
    || 'Good sign-ins:' || E'\n' || coalesce(good, 'none') || E'\n\n'
    || 'Top addresses (address, tries, country, network, state):' || E'\n' || coalesce(top, 'none') || E'\n\n'
    || 'Countries of the attacks (last 24 hours):' || E'\n' || coalesce((select string_agg(format('%s  %s tries  %s addresses', x ->> 'country', x ->> 'tries', x ->> 'addresses'), E'\n')
                                                                         from jsonb_array_elements(public.ssh_watch_countries287(1)) x), 'none') || E'\n\n'
    || 'Record chain: ' || (public.ssh_watch_verify287() ->> 'lines') || ' lines, ' || case when (public.ssh_watch_verify287() ->> 'ok')::boolean then 'verifies' else 'BROKEN' end || E'
'
    || 'Yesterday''s head (RFC 9162 root): ' || coalesce((select root256 || ' over ' || size || ' lines' from public.ssh_watch_heads287 where day_pkt = d - 1), 'none (no lines)') || E'
'
    || 'Heads: ' || case when (public.ssh_watch_heads_verify287() ->> 'ok')::boolean then 'all verify' else 'BROKEN' end || E'
'
    || 'Open incidents: ' || (select count(*) from public.ssh_watch_incidents287 where state <> 'closed');
  v_id := public.ssh_watch_alert_add287('digest', 'info', null, d, t);
  return jsonb_build_object('ok', true, 'made', v_id is not null, 'id', v_id);
end
$f$
$s0047$;
  execute $s0048$-- 7c) PASSWORD SPRAY (MITRE ATT&CK T1110.003; Elastic "Potential Password Spraying Attack via SSH"): one user name tried by many addresses in one hour.
--     A brute force tries many passwords from one address and is stopped by the address bans; a spray tries one name from many addresses, each below the
--     floor, so it must be seen across addresses. Its alert names the user name, the addresses and their countries. Answers how many alerts it made.
create or replace function public.ssh_watch_spray287(p_min_addresses int default 10, p_window interval default interval '1 hour') returns int language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare r record; made int := 0; v_prev text := coalesce(current_setting('anexo.e287_door', true), '');
begin
  for r in
    select x.name, count(distinct e.ip) addrs, sum(e.n) tries,
           string_agg(distinct format('%s %s', host(e.ip), coalesce(i.country, '??')), ', ') filter (where e.ip is not null) who
      from public.ssh_watch_events287 e
      cross join lateral jsonb_array_elements_text(coalesce(e.detail -> 'names', '[]'::jsonb)) x(name)
      left join public.ssh_watch_ips287 i on i.ip = e.ip
     where e.kind = 'failed' and e.at > now() - p_window and length(x.name) between 1 and 64
     group by x.name
    having count(distinct e.ip) >= greatest(p_min_addresses, 3)
     order by count(distinct e.ip) desc
     limit 5
  loop
    if exists (select 1 from public.ssh_watch_alerts287 a where a.kind = 'spray' and a.at > now() - interval '6 hours'
                and a.text ~ ('User name tried: ' || regexp_replace(public.ssh_watch_clean287(r.name), '([.^$*+?(){}\[\]|\\])', '\\\1', 'g') || E'\n')) then
      continue;
    end if;
    if public.ssh_watch_alert_add287('spray', 'high', null, null,
         'HIGH: a password spray on the sign-in door. One user name was tried from ' || r.addrs || ' different addresses in the last hour, each one staying'
         || ' low so no single address looks loud. The firewall bans each address that crosses the floor; this alert shows the whole picture.' || E'\n\n'
         || 'User name tried: ' || public.ssh_watch_clean287(r.name) || E'\n' || 'Addresses: ' || r.addrs || E'\n' || 'Tries: ' || r.tries || E'\n'
         || 'When: ' || public.ssh_watch_pkt287(now()) || E'\n' || 'Some of them: ' || left(coalesce(r.who, '-'), 1500)) is not null then
      made := made + 1;
    end if;
  end loop;
  perform set_config('anexo.e287_door', v_prev, true);
  return made;
end
$f$
$s0048$;
  execute $s0049$-- 7d) INCIDENTS: the open list, and the one door that moves an incident forward (open -> contained -> closed; a close needs a written reason)
create or replace function public.ssh_watch_incidents287(p_open_only boolean default true) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'opened', public.ssh_watch_pkt287(n.opened_at), 'kind', n.kind, 'ip', host(n.ip), 'state', n.state,
                                                  'closed', case when n.closed_at is null then null else public.ssh_watch_pkt287(n.closed_at) end) order by n.id desc), '[]'::jsonb)
      from (select * from public.ssh_watch_incidents287 where not p_open_only or state <> 'closed' order by id desc limit 200) n $f$
$s0049$;
  execute $s0050$create or replace function public.ssh_watch_incident_move287(p_id bigint, p_to text, p_reason text default null) returns jsonb language plpgsql security definer
set search_path = pg_catalog, public as $f$
declare r public.ssh_watch_incidents287; v_reason text := public.ssh_watch_clean287(coalesce(p_reason, ''));
begin
  select * into r from public.ssh_watch_incidents287 where id = p_id for update;
  if not found then return jsonb_build_object('ok', false, 'why', 'not_found'); end if;
  if p_to not in ('contained', 'closed') or (r.state = 'closed') or (r.state = 'contained' and p_to = 'contained') then
    return jsonb_build_object('ok', false, 'why', 'state_only_forward', 'state', r.state);
  end if;
  if p_to = 'closed' and length(v_reason) < 10 then return jsonb_build_object('ok', false, 'why', 'reason_required'); end if;
  perform set_config('anexo.e287_door', 'on', true);
  update public.ssh_watch_incidents287
     set state = p_to,
         contained_at = coalesce(contained_at, now()),
         closed_at = case when p_to = 'closed' then now() end,
         close_reason = case when p_to = 'closed' then left(v_reason, 2000) end,
         reason256 = case when p_to = 'closed' then public.ssh_watch_h256_287(left(v_reason, 2000)) end
   where id = p_id;
  perform public.org_ledger_append225('sshwatch.incident.' || p_to, 'E287',
            jsonb_build_object('incident', p_id, 'alert', r.alert_id, 'kind', r.kind, 'reason256', case when p_to = 'closed' then public.ssh_watch_h256_287(left(v_reason, 2000)) end));
  perform set_config('anexo.e287_door', '', true);
  return jsonb_build_object('ok', true, 'id', p_id, 'state', p_to);
end
$f$
$s0050$;
  execute $s0051$-- 7e) DAILY HEADS (RFC 9162): the Merkle root of one PKT day's lines, using the SAME tree code as E265 (attach_mth265), chained head to head.
--     A head is made once a day for a finished day; it never changes; any line can be proven inside it. The daily summary carries the root.
create or replace function public.ssh_watch_head_text287(p_day date, p_first bigint, p_last bigint, p_size int, p_root text, p_prev256 text) returns text
language sql immutable set search_path = pg_catalog as
$f$ select 'anexomail-ssh-watch-head-v1' || E'\n' || p_day::text || E'\n' || p_first || '-' || p_last || E'\n' || p_size || E'\n' || p_root || E'\n' || p_prev256 $f$
$s0051$;
  execute $s0052$create or replace function public.ssh_watch_head_make287(p_day date) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare leaves text[]; f bigint; l bigint; n int; root text; prev public.ssh_watch_heads287; p256 text; p512 text; ht text; v_prev text := coalesce(current_setting('anexo.e287_door', true), '');
begin
  -- a round that started before midnight may still be writing: a head is made 15 minutes into the next day, under the same lock as the rounds
  if p_day >= ((now() - interval '15 minutes') at time zone 'Asia/Karachi')::date then return jsonb_build_object('ok', false, 'why', 'day_not_finished'); end if;
  perform pg_advisory_xact_lock(hashtext('ssh_watch_note287'));
  if exists (select 1 from public.ssh_watch_heads287 where day_pkt = p_day) then return jsonb_build_object('ok', true, 'made', false, 'why', 'already'); end if;
  select array_agg(line256 order by seq), min(seq), max(seq), count(*) into leaves, f, l, n
    from public.ssh_watch_events287 where (at at time zone 'Asia/Karachi')::date = p_day;
  if coalesce(n, 0) = 0 then return jsonb_build_object('ok', true, 'made', false, 'why', 'no_lines'); end if;
  if n > 200000 then return jsonb_build_object('ok', false, 'why', 'day_too_large', 'size', n); end if;
  if exists (select 1 from public.ssh_watch_heads287 where day_pkt > p_day) then return jsonb_build_object('ok', false, 'why', 'a_later_head_exists'); end if;
  root := public.attach_mth265(leaves);
  select * into prev from public.ssh_watch_heads287 order by day_pkt desc limit 1;
  p256 := coalesce(prev.head256, repeat('0', 64)); p512 := coalesce(prev.head512, repeat('0', 128));
  ht := public.ssh_watch_head_text287(p_day, f, l, n, root, p256);
  perform set_config('anexo.e287_door', 'on', true);
  insert into public.ssh_watch_heads287 (day_pkt, first_seq, last_seq, size, root256, prev256, prev512, head256, head512)
  values (p_day, f, l, n, root, p256, p512, public.ssh_watch_h256_287(ht), public.ssh_watch_h512_287(ht || E'\n' || p512));
  perform set_config('anexo.e287_door', v_prev, true);
  return jsonb_build_object('ok', true, 'made', true, 'day', p_day, 'size', n, 'root', root);
end
$f$
$s0052$;
  execute $s0053$-- every head checked again from the lines: the root, the chain and both head hashes
create or replace function public.ssh_watch_heads_verify287() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare h public.ssh_watch_heads287; p256 text := repeat('0', 64); p512 text := repeat('0', 128); leaves text[]; ht text; k int := 0;
begin
  for h in select * from public.ssh_watch_heads287 order by day_pkt loop
    select array_agg(line256 order by seq) into leaves from public.ssh_watch_events287 where seq between h.first_seq and h.last_seq and (at at time zone 'Asia/Karachi')::date = h.day_pkt;
    if coalesce(array_length(leaves, 1), 0) <> h.size or public.attach_mth265(leaves) <> h.root256 then return jsonb_build_object('ok', false, 'broken_day', h.day_pkt, 'why', 'root'); end if;
    ht := public.ssh_watch_head_text287(h.day_pkt, h.first_seq, h.last_seq, h.size, h.root256, p256);
    if h.prev256 <> p256 or h.prev512 <> p512 or h.head256 <> public.ssh_watch_h256_287(ht) or h.head512 <> public.ssh_watch_h512_287(ht || E'\n' || p512) then
      return jsonb_build_object('ok', false, 'broken_day', h.day_pkt, 'why', 'chain');
    end if;
    p256 := h.head256; p512 := h.head512; k := k + 1;
  end loop;
  return jsonb_build_object('ok', true, 'heads', k, 'last', p256);
end
$f$
$s0053$;
  execute $s0054$-- the proof that one line is inside its day's head (RFC 9162 2.1.3); checked here before it is handed out
create or replace function public.ssh_watch_event_proof287(p_seq bigint) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare e public.ssh_watch_events287; h public.ssh_watch_heads287; leaves text[]; idx int; path text[];
begin
  select * into e from public.ssh_watch_events287 where seq = p_seq;
  if not found then return jsonb_build_object('ok', false, 'why', 'no_line'); end if;
  select * into h from public.ssh_watch_heads287 where day_pkt = (e.at at time zone 'Asia/Karachi')::date;
  if not found then return jsonb_build_object('ok', false, 'why', 'no_head_yet'); end if;
  select array_agg(line256 order by seq) into leaves from public.ssh_watch_events287 where seq between h.first_seq and h.last_seq and (at at time zone 'Asia/Karachi')::date = h.day_pkt;
  idx := array_position(leaves, e.line256) - 1;
  path := public.attach_path265(leaves, idx);
  if not public.attach_incl_ok265(e.line256, idx, h.size, h.root256, path) then return jsonb_build_object('ok', false, 'why', 'proof_failed'); end if;
  return jsonb_build_object('ok', true, 'seq', p_seq, 'day', h.day_pkt, 'leaf', e.line256, 'index', idx, 'size', h.size, 'root', h.root256, 'path', to_jsonb(path), 'head256', h.head256);
end
$f$
$s0054$;
  execute $s0055$-- 7b) COUNTRIES, ONE ADDRESS'S STORY, AND A LOOK BACK -------------------------------------------------------------------------------------------------------------------------------------------------------------
-- attacks by country over the last p_days (tries, addresses, running bans); a country not looked up yet is '??'
create or replace function public.ssh_watch_countries287(p_days int default 30) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select coalesce(jsonb_agg(jsonb_build_object('country', c.country, 'tries', c.tries, 'addresses', c.addresses, 'banned', c.banned) order by c.tries desc), '[]'::jsonb)
    from (select coalesce(i.country, '??') as country, sum(e.n) as tries, count(distinct e.ip) as addresses,
                 count(distinct e.ip) filter (where i.state = 'banned') as banned
            from public.ssh_watch_events287 e join public.ssh_watch_ips287 i on i.ip = e.ip
           where e.kind = 'failed' and e.at > now() - make_interval(days => greatest(1, least(coalesce(p_days, 30), 400)))
           group by coalesce(i.country, '??') order by sum(e.n) desc limit 50) c $f$
$s0055$;
  execute $s0056$-- the whole story of one address for support and the Hub: its place, its score, its bans and its record lines
create or replace function public.ssh_watch_explain287(p_ip text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare v_ip inet; r public.ssh_watch_ips287; pol public.ssh_watch_policy287; neigh int;
begin
  begin v_ip := p_ip::inet; exception when others then return jsonb_build_object('ok', false, 'why', 'ip_shape'); end;
  select * into r from public.ssh_watch_ips287 where ip = v_ip;
  if not found then return jsonb_build_object('ok', false, 'why', 'never_seen'); end if;
  select * into pol from public.ssh_watch_policy287 where id = 1;
  select count(distinct b.target) into neigh from public.ssh_watch_bans287 b where b.kind = 'address' and b.target <<= public.ssh_watch_net287(v_ip) and b.until > now();
  return jsonb_build_object('ok', true, 'address', host(r.ip), 'country', r.country, 'network', r.netname, 'organisation', r.org_name, 'abuse', r.abuse, 'state', r.state,
    'failed', r.failed, 'good', r.good, 'names', to_jsonb(r.names), 'first_seen', r.first_seen, 'last_seen', r.last_seen,
    'score', public.ssh_watch_score287(r.failed, cardinality(r.names), neigh, not (coalesce(r.country, '') = any(pol.trusted_countries)), case when r.state = 'trusted' then 1 else 0 end),
    'may_be_banned', public.ssh_watch_may_ban287(set_masklen(v_ip, case when family(v_ip) = 4 then 32 else 128 end)::cidr),
    'bans', coalesce((select jsonb_agg(jsonb_build_object('target', b.target::text, 'kind', b.kind, 'reason', b.reason, 'days', b.days, 'until', b.until, 'step', b.step,
                                                         'in_kernel', b.applied_at is not null) order by b.id)
                        from public.ssh_watch_bans287 b where b.target >>= v_ip), '[]'::jsonb),
    'lines', coalesce((select jsonb_agg(jsonb_build_object('seq', e.seq, 'at', e.at, 'kind', e.kind, 'n', e.n) order by e.seq)
                         from (select * from public.ssh_watch_events287 where ip = v_ip order by seq desc limit 50) e), '[]'::jsonb));
end
$f$
$s0056$;
  execute $s0057$-- a look back: what was running at a past moment (the record is append-only, so the past is never rewritten)
create or replace function public.ssh_watch_as_of287(p_at timestamptz) returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select jsonb_build_object('at', p_at,
      'bans_running', (select count(*) from public.ssh_watch_bans287 where decided_at <= p_at and until > p_at),
      'network_bans_running', (select count(*) from public.ssh_watch_bans287 where kind = 'network' and decided_at <= p_at and until > p_at),
      'guard', coalesce((select kind from public.ssh_watch_events287 where kind in ('guard_on', 'guard_off') and at <= p_at order by seq desc limit 1), 'unknown'),
      'failed_24h_before', (select coalesce(sum(n), 0) from public.ssh_watch_events287 where kind = 'failed' and at <= p_at and at > p_at - interval '24 hours'),
      'record_lines', (select count(*) from public.ssh_watch_events287 where at <= p_at)) $f$
$s0057$;
  execute $s0058$-- 8) POLICY DOOR: only stricter, dry run first, a ledger line ---------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_policy_set287(p_floor int, p_rate int, p_ban_days int, p_storm int, p_hour int, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare o public.ssh_watch_policy287; n public.ssh_watch_policy287;
begin
  if length(coalesce(btrim(p_reason), '')) < 8 then return jsonb_build_object('ok', false, 'why', 'reason_required'); end if;
  perform pg_advisory_xact_lock(hashtext('ssh_watch_policy_set287'));
  select * into o from public.ssh_watch_policy287 where id = 1 for update;
  n := o; n.floor := coalesce(p_floor, o.floor); n.rate := coalesce(p_rate, o.rate); n.ban_days := coalesce(p_ban_days, o.ban_days);
  n.storm_bans := coalesce(p_storm, o.storm_bans); n.digest_hour_pkt := coalesce(p_hour, o.digest_hour_pkt);
  if not public.ssh_watch_stricter287(o, n) then return jsonb_build_object('ok', false, 'why', 'only_stricter'); end if;
  if n.floor < 3 or n.rate < 1 or n.ban_days > 3650 or n.storm_bans < 1 or n.digest_hour_pkt not between 0 and 23 then return jsonb_build_object('ok', false, 'why', 'out_of_range'); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'new', to_jsonb(n)); end if;
  perform set_config('anexo.e287_door', 'on', true);
  update public.ssh_watch_policy287 set floor = n.floor, rate = n.rate, ban_days = n.ban_days, storm_bans = n.storm_bans, digest_hour_pkt = n.digest_hour_pkt, updated_at = now() where id = 1;
  perform set_config('anexo.e287_door', '', true);
  perform public.org_ledger_append225('sshwatch.policy', 'E287', jsonb_build_object('old', to_jsonb(o), 'new', to_jsonb(n), 'reason256', public.ssh_watch_h256_287(p_reason)));
  return jsonb_build_object('ok', true, 'dry_run', false);
end
$f$
$s0058$;
  execute $s0059$-- the policy for the engine and the guard script (read only)
create or replace function public.ssh_watch_policy287() returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select to_jsonb(p) - 'id' from public.ssh_watch_policy287 p where id = 1 $f$
$s0059$;
  execute $s0060$-- 9) WALLS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_append_only287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin raise exception 'E287 wall: % on % is never allowed (append-only record)', tg_op, tg_table_name using errcode = '42501'; end
$f$
$s0060$;
  execute $s0061$create or replace function public.ssh_watch_no_truncate287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin raise exception 'E287 wall: % may not be emptied', tg_table_name using errcode = '42501'; end
$f$
$s0061$;
  execute $s0062$-- the doors only: a write without the door switch (or the install) is refused
create or replace function public.ssh_watch_door_only287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'DELETE' then raise exception 'E287 wall: a row of % is never removed', tg_table_name using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e287_door', true), '') = 'on' or coalesce(current_setting('anexo.e287_install', true), '') = 'on' then return new; end if;
  raise exception 'E287 wall: % changes only through its door', tg_table_name using errcode = '42501';
end
$f$
$s0062$;
  execute $s0063$-- the event chain is CHECKED WHEN WRITTEN (order, the line before, both hashes)
create or replace function public.ssh_watch_events_seal287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.ssh_watch_events287; line text;
begin
  if coalesce(current_setting('anexo.e287_door', true), '') <> 'on' then raise exception 'E287 wall: the record is written only through its door' using errcode = '42501'; end if;
  select * into last from public.ssh_watch_events287 order by seq desc limit 1;
  if not found then
    if new.seq <> 1 or new.prev256 <> repeat('0', 64) or new.prev512 <> repeat('0', 128) then raise exception 'E287 wall: the record starts at 1' using errcode = '42501'; end if;
  elsif new.seq <> last.seq + 1 or new.prev256 <> last.line256 or new.prev512 <> last.line512 then
    raise exception 'E287 wall: a line must follow the newest line (order and both hashes)' using errcode = '42501';
  end if;
  line := new.seq || '|' || new.kind || '|' || coalesce(host(new.ip), '-') || '|' || new.n || '|' || new.batch || '|' || new.detail::text || '|' || new.prev256 || '|' || new.prev512;
  if public.ssh_watch_h256_287(line) <> new.line256 or public.ssh_watch_h512_287(line) <> new.line512 then raise exception 'E287 wall: the hashes of the line are wrong' using errcode = '42501'; end if;
  return new;
end
$f$
$s0063$;
  execute $s0064$-- an alert: the text never changes, its hashes are the database's own, the state only goes forward
create or replace function public.ssh_watch_alerts_seal287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if coalesce(current_setting('anexo.e287_door', true), '') <> 'on' then raise exception 'E287 wall: an alert changes only through its door' using errcode = '42501'; end if;
  if tg_op = 'INSERT' then
    if new.text256 <> public.ssh_watch_h256_287(new.text) or new.text512 <> public.ssh_watch_h512_287(new.text) or new.state <> 'queued' then
      raise exception 'E287 wall: a new alert is queued with the hashes of its own text' using errcode = '42501';
    end if;
    return new;
  end if;
  if new.text <> old.text or new.text256 <> old.text256 or new.text512 <> old.text512 or new.kind <> old.kind or new.level <> old.level or new.at <> old.at
     or new.ip is distinct from old.ip or new.day_pkt is distinct from old.day_pkt then
    raise exception 'E287 wall: the text of an alert never changes' using errcode = '42501';
  end if;
  if old.state <> 'queued' then raise exception 'E287 wall: a % alert never changes again', old.state using errcode = '42501'; end if;
  return new;
end
$f$
$s0064$;
  execute $s0065$-- a ban: only applied_at may be stamped, once; the target, the days and the time never change; a ban is never removed by hand
create or replace function public.ssh_watch_bans_seal287() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'INSERT' then
    if new.applied_at is not null or new.until <> new.decided_at + make_interval(days => new.days) then
      raise exception 'E287 wall: a new ban is written unapplied and its end is its decision time plus its days' using errcode = '42501';
    end if;
    return new;
  end if;
  if new.target <> old.target or new.kind <> old.kind or new.reason <> old.reason or new.days <> old.days or new.until <> old.until or new.decided_at <> old.decided_at
     or new.step <> old.step or new.score <> old.score or old.applied_at is not null or new.applied_at is null then
    raise exception 'E287 wall: a ban never changes; only its kernel stamp is written, once' using errcode = '42501';
  end if;
  return new;
end
$f$
$s0065$;
  execute $s0066$do $trg$
declare t text;
begin
  if not exists (select 1 from pg_trigger where tgname = 'ssh_watch_events287_seal' and tgrelid = 'public.ssh_watch_events287'::regclass) then
    create trigger ssh_watch_events287_seal before insert on public.ssh_watch_events287 for each row execute function public.ssh_watch_events_seal287();
  end if;
  alter table public.ssh_watch_events287 enable always trigger ssh_watch_events287_seal;
  foreach t in array array['ssh_watch_events287', 'ssh_watch_batches287', 'ssh_watch_heads287'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_append_only' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before update or delete on public.%I for each row execute function public.ssh_watch_append_only287()', t || '_append_only', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_append_only');
  end loop;
  foreach t in array array['ssh_watch_policy287', 'ssh_watch_ips287', 'ssh_watch_batches287', 'ssh_watch_bans287', 'ssh_watch_incidents287', 'ssh_watch_heads287'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_door_only' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.ssh_watch_door_only287()', t || '_door_only', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_door_only');
  end loop;
  if not exists (select 1 from pg_trigger where tgname = 'ssh_watch_alerts287_seal' and tgrelid = 'public.ssh_watch_alerts287'::regclass) then
    create trigger ssh_watch_alerts287_seal before insert or update on public.ssh_watch_alerts287 for each row execute function public.ssh_watch_alerts_seal287();
  end if;
  alter table public.ssh_watch_alerts287 enable always trigger ssh_watch_alerts287_seal;
  if not exists (select 1 from pg_trigger where tgname = 'ssh_watch_alerts287_no_delete' and tgrelid = 'public.ssh_watch_alerts287'::regclass) then
    create trigger ssh_watch_alerts287_no_delete before delete on public.ssh_watch_alerts287 for each row execute function public.ssh_watch_append_only287();
  end if;
  alter table public.ssh_watch_alerts287 enable always trigger ssh_watch_alerts287_no_delete;
  if not exists (select 1 from pg_trigger where tgname = 'ssh_watch_bans287_seal' and tgrelid = 'public.ssh_watch_bans287'::regclass) then
    create trigger ssh_watch_bans287_seal before insert or update on public.ssh_watch_bans287 for each row execute function public.ssh_watch_bans_seal287();
  end if;
  alter table public.ssh_watch_bans287 enable always trigger ssh_watch_bans287_seal;
  foreach t in array array['ssh_watch_policy287', 'ssh_watch_ips287', 'ssh_watch_events287', 'ssh_watch_batches287', 'ssh_watch_alerts287', 'ssh_watch_bans287',
                           'ssh_watch_incidents287', 'ssh_watch_heads287'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_no_truncate' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.ssh_watch_no_truncate287()', t || '_no_truncate', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_no_truncate');
  end loop;
end
$trg$
$s0066$;
  execute $s0067$do $rls$
declare t text;
begin
  foreach t in array array['ssh_watch_policy287', 'ssh_watch_ips287', 'ssh_watch_events287', 'ssh_watch_batches287', 'ssh_watch_alerts287', 'ssh_watch_bans287',
                           'ssh_watch_incidents287', 'ssh_watch_heads287'] loop
    perform pg_temp.e287_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e287_ddl(format('alter table public.%I force row level security', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e287_ddl(format('revoke all on public.%I from public, anon, authenticated', t));
    else perform pg_temp.e287_ddl(format('revoke all on public.%I from public', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      perform pg_temp.e287_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t));
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      perform pg_temp.e287_ddl(format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner', t));
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e287_ddl('revoke all on public.ssh_watch_policy287, public.ssh_watch_ips287, public.ssh_watch_events287, public.ssh_watch_batches287, public.ssh_watch_alerts287, public.ssh_watch_bans287, public.ssh_watch_incidents287, public.ssh_watch_heads287 from service_role');
  end if;
end
$rls$
$s0067$;
  execute $s0068$-- 10) DRIFT, PROPERTY, CENSUS, AUDIT --------------------------------------------------------------------------------------------------------------------------------------------------------------
-- p_data false = only the shape of the walls (tables, rights, triggers, guard): the DDL guard asks only that, so a fact of the DATA can never block
-- another file's install (the E270 and E284 lesson); the CHECK and the census ask everything
create or replace function public.ssh_watch_drift287(p_data boolean default true) returns table(item text) language plpgsql stable set search_path = pg_catalog, public as $f$
declare t text; g text;
begin
  foreach t in array array['ssh_watch_policy287', 'ssh_watch_ips287', 'ssh_watch_events287', 'ssh_watch_batches287', 'ssh_watch_alerts287', 'ssh_watch_bans287',
                           'ssh_watch_incidents287', 'ssh_watch_heads287'] loop
    if to_regclass('public.' || t) is null then item := t || ' missing'; return next; continue; end if;
    if not (select relrowsecurity and relforcerowsecurity from pg_class where oid = ('public.' || t)::regclass) then item := t || ' row security not forced'; return next; end if;
    for g in select tg.tgname from pg_trigger tg where tg.tgrelid = ('public.' || t)::regclass and not tg.tgisinternal and tg.tgenabled <> 'A' loop
      item := t || ' wall ' || g || ' not ENABLE ALWAYS'; return next;
    end loop;
    if exists (select 1 from pg_roles where rolname = 'anon') and (has_table_privilege('anon', 'public.' || t, 'select, insert, update, delete') or has_table_privilege('authenticated', 'public.' || t, 'select, insert, update, delete')) then
      item := t || ' open to a client role'; return next;
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') and has_table_privilege('service_role', 'public.' || t, 'insert, update, delete') then
      item := t || ' writable by the service role past the doors'; return next;
    end if;
  end loop;
  if (select count(*) from pg_trigger where tgrelid = 'public.ssh_watch_events287'::regclass and tgname in ('ssh_watch_events287_seal', 'ssh_watch_events287_append_only', 'ssh_watch_events287_no_truncate')) <> 3 then
    item := 'a wall of the record is missing'; return next;
  end if;
  if (select count(*) from pg_trigger where tgrelid = 'public.ssh_watch_alerts287'::regclass and tgname in ('ssh_watch_alerts287_seal', 'ssh_watch_alerts287_no_delete', 'ssh_watch_alerts287_no_truncate')) <> 3 then
    item := 'a wall of the alerts is missing'; return next;
  end if;
  if (select count(*) from pg_trigger where tgrelid = 'public.ssh_watch_bans287'::regclass and tgname in ('ssh_watch_bans287_seal', 'ssh_watch_bans287_door_only', 'ssh_watch_bans287_no_truncate')) <> 3 then
    item := 'a wall of the bans is missing'; return next;
  end if;
  if p_data then
    if exists (select 1 from public.ssh_watch_bans287 b where b.until > now() and not public.ssh_watch_may_ban287(b.target)) then
      item := 'a running ban covers one of his own addresses'; return next;
    end if;
    if not exists (select 1 from public.ssh_watch_policy287 where id = 1 and mailbox = 'security@anexomail.com') then item := 'the policy row or its mailbox is wrong'; return next; end if;
    if exists (select 1 from public.ssh_watch_alerts287 a where a.level = 'critical' and not exists (select 1 from public.ssh_watch_incidents287 n where n.alert_id = a.id)) then
      item := 'a critical alert without its incident'; return next;
    end if;
    if not (public.ssh_watch_heads_verify287() ->> 'ok')::boolean then item := 'a daily head does not verify'; return next; end if;
  end if;
  if exists (select 1 from pg_event_trigger where evtname in ('ssh_watch_ddl287', 'ssh_watch_ddl287_drop') and evtenabled = 'D') then item := 'the DDL guard is disabled'; return next; end if;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^ssh_watch_.*287$'
             and exists (select 1 from pg_roles where rolname = 'anon') and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))) then
    item := 'a door is open to a client role'; return next;
  end if;
end
$f$
$s0068$;
  execute $s0069$-- PROPERTY proof of the sign-in rule over every case: info only when the country AND the network are his own and known
create or replace function public.ssh_watch_property287() returns jsonb language plpgsql immutable set search_path = pg_catalog, public as $f$
declare c text; n text; a inet; cases int := 0; bad int := 0; want text; got text; i int;
begin
  foreach c in array array['PK', 'GB', 'US', 'CN', 'RU', 'NL', 'pk', null] loop
    foreach n in array array['PTCL', 'PTCLBB-PK', 'ptcl', 'UNMANAGED-LTD', 'DIGITALOCEAN', 'PTCL-EVIL', '', null] loop
      foreach a in array array['182.185.1.2', '2.57.121.25', null]::inet[] loop
        cases := cases + 1;
        want := case when c = 'PK' and upper(n) in ('PTCL', 'PTCLBB-PK') then case when a = '182.185.1.2' then 'info' else 'high' end else 'critical' end;
        got := public.ssh_watch_signin_level287(c, n, array['PK'], array['PTCL', 'PTCLBB-PK'], a, array['182.185.0.0/16']::cidr[]);
        if got is distinct from want then bad := bad + 1; end if;
      end loop;
    end loop;
  end loop;
  -- the ban ladder only grows and never passes its cap; the score stays 0..100 and is 0 for an address with a good sign-in
  for i in 0 .. 12 loop
    cases := cases + 1;
    if public.ssh_watch_ban_days287(i + 1, 30, 6, 3650) < public.ssh_watch_ban_days287(i, 30, 6, 3650) or public.ssh_watch_ban_days287(i, 30, 6, 3650) > 3650 then bad := bad + 1; end if;
    cases := cases + 1;
    if public.ssh_watch_score287((power(10, i))::bigint, i, i, i % 2 = 0, 0) not between 0 and 100 or public.ssh_watch_score287((power(10, i))::bigint, i, i, true, 1) <> 0 then bad := bad + 1; end if;
  end loop;
  return jsonb_build_object('cases', cases, 'bad', bad);
end
$f$
$s0069$;
  execute $s0070$-- numbers only, for the Hub
create or replace function public.ssh_watch_census287() returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select jsonb_build_object(
      'addresses', (select count(*) from public.ssh_watch_ips287),
      'banned', (select count(*) from public.ssh_watch_ips287 where state = 'banned'),
      'trusted', (select count(*) from public.ssh_watch_ips287 where state = 'trusted'),
      'failed_24h', (select coalesce(sum(n), 0) from public.ssh_watch_events287 where kind = 'failed' and at > now() - interval '24 hours'),
      'alerts_queued', (select count(*) from public.ssh_watch_alerts287 where state = 'queued'),
      'alerts_sent', (select count(*) from public.ssh_watch_alerts287 where state = 'sent'),
      'alerts_failed', (select count(*) from public.ssh_watch_alerts287 where state = 'failed'),
      'bans_running', (select count(*) from public.ssh_watch_bans287 where until > now()),
      'network_bans_running', (select count(*) from public.ssh_watch_bans287 where kind = 'network' and until > now()),
      'critical_open', (select count(*) from public.ssh_watch_alerts287 where level = 'critical' and state <> 'sent'),
      'guard_on', coalesce((select kind = 'guard_on' from public.ssh_watch_events287 where kind in ('guard_on', 'guard_off') order by seq desc limit 1), false)) $f$
$s0070$;
  execute $s0071$create or replace function public.ssh_watch_audit287() returns jsonb language sql stable security definer set search_path = pg_catalog, public as
$f$ select jsonb_build_object(
    'all_ok', (public.ssh_watch_verify287() ->> 'ok')::boolean and not exists (select 1 from public.ssh_watch_drift287()) and (public.ssh_watch_property287() ->> 'bad')::int = 0
              and (to_regprocedure('public.org_ledger_verify225()') is null or coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, true)),
    'chain', public.ssh_watch_verify287(), 'property', public.ssh_watch_property287(),
    'drift', coalesce((select jsonb_agg(item) from public.ssh_watch_drift287()), '[]'::jsonb), 'census', public.ssh_watch_census287()) $f$
$s0071$;
  execute $s0072$-- 11) DDL GUARD ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ssh_watch_guard287() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e287_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ 'ssh_watch_[a-z_0-9]*287' then raise exception 'E287 guard: % is part of the sign-in watch and is never dropped', o.object_identity using errcode = '42501'; end if;
    end loop;
    return;
  end if;
  if to_regclass('public.ssh_watch_events287') is null then return; end if;
  select string_agg(d.item, '; ') into v from public.ssh_watch_drift287(false) d;
  if v is not null then raise exception 'E287 guard: this statement would open a wall of the sign-in watch (%); it is refused', v using errcode = '42501'; end if;
end
$f$
$s0072$;
  execute $s0073$do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'ssh_watch_ddl287') then
      create event trigger ssh_watch_ddl287 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
        execute function public.ssh_watch_guard287();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'ssh_watch_ddl287_drop') then
      create event trigger ssh_watch_ddl287_drop on sql_drop execute function public.ssh_watch_guard287();
    end if;
    alter event trigger ssh_watch_ddl287 enable always;
    alter event trigger ssh_watch_ddl287_drop enable always;
  exception when insufficient_privilege then
    raise notice 'E287: the database owner may not make event triggers here; the walls above stand without the DDL guard';
  end;
end
$et$
$s0073$;
  execute $s0074$-- 12) RIGHTS (after the last function; through the catalog race helper) ----------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^ssh_watch_.*287$' loop
    perform pg_temp.e287_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e287_ddl(format('revoke all on function %s from anon, authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e287_ddl(format('revoke all on function %s from service_role', f)); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.proname in ('ssh_watch_note287', 'ssh_watch_due287', 'ssh_watch_mailed287', 'ssh_watch_lookup_due287', 'ssh_watch_lookup_put287',
                                                          'ssh_watch_digest287', 'ssh_watch_policy287', 'ssh_watch_census287', 'ssh_watch_audit287', 'ssh_watch_verify287',
                                                          'ssh_watch_bans_due287', 'ssh_watch_bans_active287', 'ssh_watch_ban_applied287', 'ssh_watch_layers287',
                                                          'ssh_watch_countries287', 'ssh_watch_explain287', 'ssh_watch_as_of287', 'ssh_watch_incidents287',
                                                          'ssh_watch_incident_move287', 'ssh_watch_heads_verify287', 'ssh_watch_event_proof287') loop
      perform pg_temp.e287_ddl(format('grant execute on function %s to service_role', f));
    end loop;
  end if;
end
$acl$
$s0074$;
  execute $s0075$-- 13) SELFTEST (rolled back: SQLSTATE P0E87) ------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e287_ok(c boolean, what text) returns void language plpgsql as $f$
begin if c is not true then raise exception 'E287 selftest failed: %', what; end if; end $f$
$s0075$;
  execute $s0076$do $st$
declare j jsonb; refused boolean; b1 text := repeat('a', 64); b2 text := repeat('b', 64); b3 text := repeat('c', 64); a jsonb; pol public.ssh_watch_policy287; v bigint;
begin
  perform set_config('anexo.e287_install', '', true);
  perform pg_temp.e287_ok(public.ssh_watch_signin_level287('PK', 'PTCL', array['PK'], array['PTCL', 'PTCLBB-PK'], '182.185.150.190', array['182.185.0.0/16']::cidr[]) = 'info', 'his own network, country and range = info');
  perform pg_temp.e287_ok(public.ssh_watch_signin_level287('PK', 'PTCL', array['PK'], array['PTCL', 'PTCLBB-PK'], '2.57.121.25', array['182.185.0.0/16']::cidr[]) = 'high', 'refused: his network name written on a foreign range is not trusted');
  perform pg_temp.e287_ok(public.ssh_watch_signin_level287('GB', 'UNMANAGED-LTD', array['PK'], array['PTCL', 'PTCLBB-PK'], '182.185.1.1', array['182.185.0.0/16']::cidr[]) = 'critical', 'a foreign sign-in = critical');
  perform pg_temp.e287_ok(public.ssh_watch_signin_level287(null, null, array['PK'], array['PTCL', 'PTCLBB-PK'], '182.185.1.1', array['182.185.0.0/16']::cidr[]) = 'critical', 'a place not known yet = critical');
  perform pg_temp.e287_ok(public.ssh_watch_signin_level287('PK', 'PTCL-EVIL', array['PK'], array['PTCL', 'PTCLBB-PK'], '182.185.1.1', array['182.185.0.0/16']::cidr[]) = 'critical', 'refused: a network name that only starts like his');
  perform pg_temp.e287_ok((public.ssh_watch_property287() ->> 'bad')::int = 0 and (public.ssh_watch_property287() ->> 'cases')::int = 218, 'the property proof holds over 218 cases');
  perform pg_temp.e287_ok(public.ssh_watch_clean287(E'evil\nSubject: x') = 'evilSubject: x', 'control characters never reach a mail');
  perform pg_temp.e287_ok(not exists (select 1 from public.ssh_watch_drift287()), 'the drift census is empty');
  begin
    -- the data part runs in a sub block that is always rolled back
    j := public.ssh_watch_note287('not-a-batch', '[]'::jsonb);
    perform pg_temp.e287_ok(j ->> 'why' = 'batch_shape', 'refused: a batch id that is not a SHA-256');
    j := public.ssh_watch_note287(b1, '[{"ip":"203.0.113.9","failed":30,"names":["root","admin"]},{"ip":"not-an-ip","failed":5}]'::jsonb,
                                  '{"seen":true,"on":true,"new_bans":["203.0.113.200"],"sshd":{"brake":true,"key_only":false}}'::jsonb);
    perform pg_temp.e287_ok((j ->> 'ok')::boolean and (j ->> 'new_bans')::int = 1 and (j ->> 'decided')::int = 1, 'a batch with failed tries, a kernel ban and a database ban is kept; a bad address is skipped');
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_bans287 where target = '203.0.113.9/32' and kind = 'address' and days = 30 and reason = 'failed_floor'),
                            'L2: the database decides a 30 day ban at the floor');
    a := public.ssh_watch_bans_due287(50) -> 0;
    perform pg_temp.e287_ok(a ->> 'target' = '203.0.113.9/32' and (a ->> 'seconds')::bigint > 2500000, 'the engine is told the ban with its seconds left');
    perform pg_temp.e287_ok((public.ssh_watch_ban_applied287((a ->> 'id')::bigint) ->> 'stamped')::boolean, 'the kernel stamp is written');
    perform pg_temp.e287_ok(not (public.ssh_watch_ban_applied287((a ->> 'id')::bigint) ->> 'stamped')::boolean, 'refused: a second kernel stamp');
    perform pg_temp.e287_ok(jsonb_array_length(public.ssh_watch_bans_active287(0, 100)) = 1 and jsonb_array_length(public.ssh_watch_bans_due287(50)) = 0, 'after a reboot the engine reads every running ban again');
    j := public.ssh_watch_note287(repeat('d', 64), '[{"ip":"203.0.113.10","failed":25,"names":["oracle"]},{"ip":"203.0.113.11","failed":40,"names":["test","ubuntu"]},{"ip":"2001:db8::5","failed":22}]'::jsonb);
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_bans287 where target = '203.0.113.0/24' and kind = 'network' and reason = 'network_neighbours'), 'L3: three banned neighbours ban the whole /24');
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_bans287 where target = '2001:db8::/64' and kind = 'network' and reason = 'ipv6_host'), 'L3: an IPv6 attacker is banned as its /64');
    j := public.ssh_watch_note287(repeat('e', 64), '[{"ip":"203.0.113.12","failed":90}]'::jsonb);
    perform pg_temp.e287_ok((j ->> 'decided')::int = 0, 'an address inside a banned network gets no second ban');
    perform pg_temp.e287_ok(public.ssh_watch_ban_days287(0, 30, 6, 3650) = 30 and public.ssh_watch_ban_days287(1, 30, 6, 3650) = 180 and public.ssh_watch_ban_days287(2, 30, 6, 3650) = 1080
                            and public.ssh_watch_ban_days287(3, 30, 6, 3650) = 3650, 'a returning attacker: 30, 180, 1080 days, then the 10 year cap');
    perform pg_temp.e287_ok(public.ssh_watch_score287(1000, 5, 3, true, 0) between 60 and 100 and public.ssh_watch_score287(1000, 5, 3, true, 2) = 0, 'the risk score; zero for an address with a good sign-in');
    j := public.ssh_watch_note287(b1, '[]'::jsonb);
    perform pg_temp.e287_ok((j ->> 'already')::boolean and not (j ->> 'same')::boolean, 'the same batch id again writes nothing and says the body differs');
    perform pg_temp.e287_ok((select state from public.ssh_watch_ips287 where ip = '203.0.113.9') = 'banned' and (select failed from public.ssh_watch_ips287 where ip = '203.0.113.9') = 30, 'the attacker is banned with its count');
    j := public.ssh_watch_note287(b2, '[{"ip":"182.185.100.7","good":1,"good_user":"root","good_method":"password","country":"PK","netname":"PTCL","org":"Pakistan Telecommunication","abuse":"abuse@ptcl.net.pk"}]'::jsonb);
    perform pg_temp.e287_ok((j ->> 'alerts')::int = 1 and exists (select 1 from public.ssh_watch_alerts287 where kind = 'signin_known' and level = 'info' and ip = '182.185.100.7'), 'his own sign-in = one info alert');
    perform pg_temp.e287_ok((select state from public.ssh_watch_ips287 where ip = '182.185.100.7') = 'trusted', 'his own address becomes trusted');
    j := public.ssh_watch_note287(repeat('f', 64), '[{"ip":"182.185.100.8","failed":30},{"ip":"182.185.100.9","failed":30},{"ip":"182.185.100.10","failed":30}]'::jsonb);
    perform pg_temp.e287_ok((j ->> 'decided')::int = 3 and not exists (select 1 from public.ssh_watch_bans287 where target = '182.185.100.0/24'), 'refused: a network that holds his own address is never banned');
    perform pg_temp.e287_ok(not public.ssh_watch_may_ban287('182.185.100.7/32'), 'refused: his own address can never be banned');
    perform pg_temp.e287_ok((select count(*) from jsonb_array_elements(public.ssh_watch_layers287()) x where (x ->> 'on')::boolean) >= 4, 'the five layers answer; four are on with this data');
    perform pg_temp.e287_ok(public.ssh_watch_countries287(1) -> 0 ->> 'country' = '??' and (public.ssh_watch_countries287(1) -> 0 ->> 'tries')::int >= 30, 'attacks by country (not looked up yet = ??)');
    perform pg_temp.e287_ok(public.ssh_watch_lookup_put287('203.0.113.9', 'gb', 'UNMANAGED-LTD', E'Unmanaged\nLtd', 'abuse@unmanaged.uk') ->> 'ok' = 'true', 'the whois facts are kept');
    perform pg_temp.e287_ok(public.ssh_watch_lookup_put287('203.0.113.9', 'GBR', null, null, null) ->> 'why' = 'country_shape', 'refused: a country that is not two letters');
    j := public.ssh_watch_explain287('203.0.113.9');
    perform pg_temp.e287_ok(j ->> 'country' = 'GB' and j ->> 'organisation' = 'UnmanagedLtd' and jsonb_array_length(j -> 'bans') = 2 and (j ->> 'score')::int > 0, 'one address story: place, cleaned words, its bans and its score');
    perform pg_temp.e287_ok(public.ssh_watch_explain287('nonsense') ->> 'why' = 'ip_shape' and public.ssh_watch_explain287('192.0.2.250') ->> 'why' = 'never_seen', 'refused: a bad or unknown address');
    perform pg_temp.e287_ok((public.ssh_watch_as_of287(now()) ->> 'bans_running')::int >= 4 and (public.ssh_watch_as_of287(now() - interval '1 day') ->> 'bans_running')::int = 0, 'the look back sees no ban yesterday and the bans now');
    j := public.ssh_watch_note287(b3, '[{"ip":"192.0.2.66","good":1,"good_user":"root","good_method":"password","country":"GB","netname":"UNMANAGED-LTD"}]'::jsonb, '{"seen":true,"on":false}'::jsonb);
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'signin_new_place' and level = 'critical' and text ~ 'Country: GB'), 'a foreign sign-in = a critical alert with its country');
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'guard_off' and level = 'critical'), 'the guard switched off = a critical alert');
    j := public.ssh_watch_note287(repeat('7', 64), '[{"ip":"192.0.2.77","failed":6,"names":["root"]}]'::jsonb);
    j := public.ssh_watch_note287(repeat('8', 64), '[{"ip":"192.0.2.77","good":1,"good_user":"root","good_method":"password","country":"PK","netname":"PTCL"}]'::jsonb);
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'brute_success' and level = 'critical' and ip = '192.0.2.77'), 'a good sign-in after 6 failed tries = critical, even from his own network');
    perform pg_temp.e287_ok((select state from public.ssh_watch_ips287 where ip = '192.0.2.77') <> 'trusted' and public.ssh_watch_may_ban287('192.0.2.77/32'), 'an address that guessed the password is never trusted and can still be banned');
    j := public.ssh_watch_note287(repeat('9', 64), '[{"ip":"192.0.2.77","failed":20}]'::jsonb);
    perform pg_temp.e287_ok((j ->> 'decided')::int = 1, 'its next failed tries ban it');
    j := public.ssh_watch_note287(repeat('3', 64), '[]'::jsonb, '{"seen":true,"on":true,"integrity":{"keys256":"aa","preload256":"none","uid0":1}}'::jsonb);
    perform pg_temp.e287_ok((j ->> 'alerts')::int = 0, 'the first reading of the key files is the base, no alert');
    j := public.ssh_watch_note287(repeat('4', 64), '[]'::jsonb, '{"seen":true,"on":true,"integrity":{"keys256":"bb","preload256":"none","uid0":1}}'::jsonb);
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'integrity_change' and text ~ 'keys file: CHANGED'), 'a changed root keys file = a critical alert');
    j := public.ssh_watch_note287(repeat('5', 64), '[]'::jsonb, '{"seen":true,"on":true,"integrity":{"keys256":"bb","preload256":"none","uid0":1}}'::jsonb);
    perform pg_temp.e287_ok((j ->> 'alerts')::int = 0, 'the same reading again: no alert');
    j := public.ssh_watch_note287(repeat('6', 64), '[]'::jsonb, '{"seen":true,"on":true,"initial":true,"new_bans":["192.0.2.1","192.0.2.2","192.0.2.3"]}'::jsonb);
    perform pg_temp.e287_ok(not exists (select 1 from public.ssh_watch_alerts287 where kind = 'ban_storm'), 'the first reading of the kernel list never raises a storm alert');
    perform pg_temp.e287_ok((public.ssh_watch_verify287() ->> 'ok')::boolean and (public.ssh_watch_verify287() ->> 'lines')::int >= 5, 'the record chain verifies (SHA-256 AND SHA-512)');
    a := public.ssh_watch_due287(50) -> 0;
    perform pg_temp.e287_ok(a ->> 'text256' = public.ssh_watch_h256_287(a ->> 'text'), 'the engine gets the text with its own hash');
    perform pg_temp.e287_ok(public.ssh_watch_mailed287((a ->> 'id')::bigint, repeat('0', 64), true) ->> 'why' = 'text_differs', 'refused: a send report with another text hash');
    perform pg_temp.e287_ok((public.ssh_watch_mailed287((a ->> 'id')::bigint, a ->> 'text256', true) ->> 'ok')::boolean, 'a send is recorded');
    perform pg_temp.e287_ok(public.ssh_watch_mailed287((a ->> 'id')::bigint, a ->> 'text256', false) ->> 'why' = 'already_sent', 'a sent alert never goes back');
    a := public.ssh_watch_due287(100) -> 0;
    perform pg_temp.e287_ok(a ->> 'level' = 'critical', 'critical alerts leave first');
    for v in 1 .. 14 loop perform public.ssh_watch_mailed287((a ->> 'id')::bigint, a ->> 'text256', false, 'mail server down'); end loop;
    perform pg_temp.e287_ok((select state = 'queued' and tries = 12 and next_try_at > now() + interval '30 minutes' from public.ssh_watch_alerts287 where id = (a ->> 'id')::bigint),
                            'a critical alert is never given up: it waits, at most an hour, and tries again');
    perform pg_temp.e287_ok(not exists (select 1 from jsonb_array_elements(public.ssh_watch_due287(100)) x where x ->> 'id' = a ->> 'id'), 'an alert waiting for its next try is not handed out early');
    j := public.ssh_watch_note287(repeat('e', 63) || '3', '[]'::jsonb, '{"seen":true,"on":true,"integrity":{"keys256":"bb","conf256":"cc","preload256":"none","uid0":1}}'::jsonb);
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'integrity_change' and text ~ 'PAM, cron\): CHANGED'), 'a changed server settings file = a critical alert');
    j := public.ssh_watch_digest287(date_trunc('day', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi' + interval '9 hours');
    perform pg_temp.e287_ok((j ->> 'made')::boolean, 'the daily summary is made after the hour');
    j := public.ssh_watch_digest287(date_trunc('day', now() at time zone 'Asia/Karachi') at time zone 'Asia/Karachi' + interval '10 hours');
    perform pg_temp.e287_ok(j ->> 'why' = 'already', 'refused: a second summary the same day');
    perform pg_temp.e287_ok(public.ssh_watch_policy_set287(40, null, null, null, null, 'looser floor must be refused') ->> 'why' = 'only_stricter', 'refused: a looser rule');
    perform pg_temp.e287_ok(public.ssh_watch_policy_set287(10, null, null, null, null, 'short') ->> 'why' = 'reason_required', 'refused: a change without a reason');
    perform pg_temp.e287_ok((public.ssh_watch_policy_set287(10, 4, 60, null, null, 'a stricter rule, dry run only') ->> 'dry_run')::boolean, 'a stricter rule passes its dry run');
    select * into pol from public.ssh_watch_policy287 where id = 1;
    perform pg_temp.e287_ok(pol.floor = 20, 'a dry run changes nothing');
    refused := false;
    begin update public.ssh_watch_events287 set n = 1 where seq = 1; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: a record line is never changed');
    refused := false;
    begin update public.ssh_watch_alerts287 set text = 'a forged alert text of twenty letters' where id = (a ->> 'id')::bigint; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: an alert text is never changed');
    refused := false;
    begin update public.ssh_watch_ips287 set state = 'trusted' where ip = '203.0.113.9'; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: an attacker made trusted past the door');
    refused := false;
    begin update public.ssh_watch_bans287 set days = 1 where target = '203.0.113.9/32'; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: a ban is never shortened by hand');
    refused := false;
    begin delete from public.ssh_watch_bans287; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: a ban is never removed by hand');
    refused := false;
    begin insert into public.ssh_watch_bans287 (target, kind, reason, days, until) values ('10.0.0.0/8', 'network', 'failed_floor', 5, now() + interval '5 days'); exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: a ban past the door, or wider than a /24');
    refused := false;
    begin update public.ssh_watch_policy287 set floor = 999; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: the rules changed past their door');
    refused := false;
    begin set local session_replication_role = replica; delete from public.ssh_watch_events287; exception when insufficient_privilege then refused := true; when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: replica mode does not open a wall');
    -- 7c spray: one name from ten addresses, each far below the floor
    j := public.ssh_watch_note287(repeat('e', 63) || '1', (select jsonb_agg(jsonb_build_object('ip', '198.18.0.' || g, 'failed', 2, 'names', jsonb_build_array('oracle'))) from generate_series(1, 10) g));
    perform pg_temp.e287_ok(exists (select 1 from public.ssh_watch_alerts287 where kind = 'spray' and text ~ 'User name tried: oracle' and text ~ 'from 1[0-9] different addresses'), 'a password spray (one name, ten or more addresses) = a high alert');
    perform pg_temp.e287_ok((j ->> 'decided')::int = 0, 'a spray of low addresses bans none by itself (each stays below the floor)');
    j := public.ssh_watch_note287(repeat('e', 63) || '2', (select jsonb_agg(jsonb_build_object('ip', '198.18.1.' || g, 'failed', 1, 'names', jsonb_build_array('oracle'))) from generate_series(1, 10) g));
    perform pg_temp.e287_ok((select count(*) from public.ssh_watch_alerts287 where kind = 'spray') = 1, 'the same spray is told once in six hours');
    perform pg_temp.e287_ok(public.ssh_watch_spray287() = 0, 'a spray check again makes nothing new');
    -- 4 flood brake
    perform set_config('anexo.e287_door', 'on', true);
    perform pg_temp.e287_ok(public.ssh_watch_alert_add287('signin_new_place', 'high', '192.0.2.60', null, 'a first high alert for the flood brake test') is not null, 'a first high alert is queued');
    perform pg_temp.e287_ok(public.ssh_watch_alert_add287('signin_new_place', 'high', '192.0.2.60', null, 'a second high alert for the flood brake test') is null, 'the flood brake keeps one alert per kind and address in ten minutes');
    perform pg_temp.e287_ok(public.ssh_watch_alert_add287('brute_success', 'critical', '192.0.2.60', null, 'a critical alert always passes the flood brake') is not null, 'a critical alert always passes');
    perform set_config('anexo.e287_door', '', true);
    -- 7d incidents
    perform pg_temp.e287_ok(not exists (select 1 from public.ssh_watch_alerts287 a where a.level = 'critical' and not exists (select 1 from public.ssh_watch_incidents287 n where n.alert_id = a.id)),
                            'every critical alert opened its incident');
    select id into v from public.ssh_watch_incidents287 where kind = 'brute_success' and ip = '192.0.2.60';
    perform pg_temp.e287_ok(public.ssh_watch_incident_move287(v, 'closed', 'short') ->> 'why' = 'reason_required', 'refused: an incident closed without a written reason');
    perform pg_temp.e287_ok((public.ssh_watch_incident_move287(v, 'contained') ->> 'ok')::boolean, 'an incident moves to contained');
    perform pg_temp.e287_ok((public.ssh_watch_incident_move287(v, 'closed', 'it was the founder signing in from his phone') ->> 'ok')::boolean, 'an incident closes with its reason');
    perform pg_temp.e287_ok(public.ssh_watch_incident_move287(v, 'contained') ->> 'why' = 'state_only_forward', 'refused: a closed incident never opens again');
    refused := false;
    begin update public.ssh_watch_incidents287 set state = 'open', contained_at = null, closed_at = null, close_reason = null, reason256 = null where id = v; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: an incident changed past its door');
    refused := false;
    begin delete from public.ssh_watch_incidents287; exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: an incident is never removed');
    -- 7e heads: today is never headed; the tree, the path and the proof are the E265 ones, so a line is proven and a changed line is not
    perform pg_temp.e287_ok(public.ssh_watch_head_make287((now() at time zone 'Asia/Karachi')::date) ->> 'why' = 'day_not_finished', 'refused: a head over a day that is not finished');
    declare lv text[]; rt text; pth text[];
    begin
      select array_agg(line256 order by seq) into lv from public.ssh_watch_events287 where (at at time zone 'Asia/Karachi')::date = (now() at time zone 'Asia/Karachi')::date;
      rt := public.attach_mth265(lv); pth := public.attach_path265(lv, 2);
      perform pg_temp.e287_ok(array_length(lv, 1) >= 5 and public.attach_incl_ok265(lv[3], 2, array_length(lv, 1), rt, pth), 'a record line is proven inside its day''s RFC 9162 root');
      perform pg_temp.e287_ok(not public.attach_incl_ok265(lv[4], 2, array_length(lv, 1), rt, pth), 'refused: another line with the same proof');
      perform pg_temp.e287_ok(not public.attach_incl_ok265(lv[3], 2, array_length(lv, 1), repeat('a', 64), pth), 'refused: the proof against another root');
    end;
    perform pg_temp.e287_ok((public.ssh_watch_heads_verify287() ->> 'ok')::boolean, 'the heads verify');
    refused := false;
    begin insert into public.ssh_watch_heads287 (day_pkt, first_seq, last_seq, size, root256, prev256, prev512, head256, head512)
          values ('2000-01-01', 1, 1, 1, repeat('a', 64), repeat('0', 64), repeat('0', 128), repeat('b', 64), repeat('c', 128)); exception when others then refused := true; end;
    perform pg_temp.e287_ok(refused, 'refused: a head written past its door');
    perform pg_temp.e287_ok(not exists (select 1 from public.ssh_watch_drift287()), 'the drift census stays empty with data');
    raise exception 'E287 selftest passed' using errcode = 'P0E87';
  exception when sqlstate 'P0E87' then
    raise notice 'E287 selftest passed (data part: run, rolled back)';
  end;
  perform set_config('anexo.e287_install', 'on', true);
end
$st$
$s0076$;
  execute $s0077$-- 14) INSTALL LINE on the E225 ledger (once per body hash of the doors) ----------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(p.proname || E'\n' || p.prosrc, E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^ssh_watch_.*287$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sshwatch.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('sshwatch.install', 'E287', jsonb_build_object('file', 'E287_ssh_watch_alerts.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$
$s0077$;
  execute $s0078$select set_config('anexo.e287_install', '', false)
$s0078$;
  execute $s0079$select set_config('check_function_bodies', 'on', false)
$s0079$;
end
$one_e287$;
select 'E287 installed in one statement' as result;
