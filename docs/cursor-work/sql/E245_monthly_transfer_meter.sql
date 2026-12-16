
-- E245 THE MONTHLY TRANSFER METER: EVERY COMPANY'S OUTBOUND DATA IS COUNTED AGAINST ITS PACKAGE POOL, WITH 70 / 85 / 100 PERCENT ALERTS; NOTHING IS EVER REFUSED OR BILLED
--   (awam, phase BL-AWAM-BPS under the original P9 AW-ONB and P10 lines, no new number; closes bug list O-59; 16 Dec 2026; his words 16 Dec 06:30: O-59 YEH ABHI KERO TAKAY IS KO
--   CLOSE AND GREEN DECLARE KARAY AWAM KE LIYE READY TO USE KARAY; the Basic card line "250GB monthly transfer for the whole company" is a promise (WEBSITE PROMISES law)).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E245.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026: public.mail_messages (id, org_id, thread_id, direction mail_direction 'in'|'out', subject, body_text, body_html,
--   to_addrs / cc_addrs / bcc_addrs text[] (and the older to_addresses / cc_addresses / bcc_addresses), mig_session_id = a migrated (imported) message), public.mail_threads (id, org_id),
--   public.mail_attachments (id, message_id, size_bytes, org_id), public.mail_outbound_attachments and public.org_attachment_blobs (E48), public.mail_attach_resolve(_user, _id) (E48,
--   rewritten by E74; the only door the Rust download route /file/attach/get asks before it streams a file), public.package_fact.pool_gb (E201, HIS TABLE: basic 250, pro 1000,
--   business 3000, business_pro 28500, business_premium 350000, business_max 500000), public.package_seat_plan238(org) (E238: the package of a company from its buyer), public.org_members,
--   public.org_anomalies (E224: the company's alert list), public.org_ledger_append225 (E225).
-- HIS RULE (docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md, Bandwidth rule): the pool = the whole organisation's monthly OUTBOUND data (attachments, downloads, chat files, calls); uploads
--   and incoming mail are not counted; 70% and 85% alerts to the admin; at 100% big transfers and calls are slowed; beyond the pool only an agreed capacity pack, never a surprise bill.
-- WHAT IS COUNTED BY THIS FILE: (1) every OUTBOUND mail (its subject, text, html and a fixed 2 KiB of headers) once per recipient, because one copy leaves the server for every
--   recipient; (2) every attachment of an outbound mail, once per recipient; (3) every attachment or calendar file a member DOWNLOADS through the download door. NOT counted: incoming
--   mail, uploads, a migrated (imported) message, a draft. ANEXOChat files and calls are counted when ANEXOChat is built on Rust (P11), told plainly.
-- NOT IN THIS FILE, TOLD: the slow-down at 100 percent lives in the Rust download stream (server/rust/attach_glue.rs), a CORE-FREEZE file: it needs his own unfreeze line first.
--   Until then a company over its pool is ALERTED and nothing is slowed, refused or billed.
-- ADVANCE-RESEARCH: no new web search: the rule and the numbers are his own (his table and his bandwidth rule); the way follows the repo's own proven patterns (E225 ledger, E238
--   package of a company, E240 / E244 pure rule with a whole truth table, ENABLE ALWAYS walls, DDL guard, rolled-back selftest with refusals). A GB is the decimal GB of the card
--   (1 GB = 1,000,000,000 bytes), the same unit the card and Hetzner use.
-- RULE 52: S = every alert (70, 85, 100 percent) is one line on the E225 governance chain (org_ledger_append225, SHA-256 AND SHA-512 double chain checked when written, its head signed
--   Ed25519 AND ML-DSA-65 by the Rust signer), the company only as the SHA-256 of its id; the install line carries the SHA-256 AND SHA-512 of the bodies; the meter is read by the
--   signed dashboard door dashboard.transfer (server/rust/meterx_glue.rs) whose answer the browser kernel checks (Ed25519 AND ML-DSA-65 plus HMAC and the SHA-512 seal);
--   M = not applicable; L = counters only grow (ENABLE ALWAYS walls), alerts stamped once, forced RLS with RESTRICTIVE deny, DDL guard, drift census, self-audit, rolled-back selftest.
-- E-SERIES-READ: E48 (mail_attach_resolve: the download door; taken: its body is kept word for word, only the meter call is added before each successful answer and its volatility
--   becomes volatile so the call may write), E74 (the latest body of mail_attach_resolve with the calendar file branch; taken: the live text is edited, never replaced by a copy),
--   E201 (package_fact.pool_gb = his table; taken: the pool is read from it, never typed here), E224 (org_anomalies: taken for the company alerts), E225 (org_ledger_append225 and
--   org_system_ledger225: taken for the alert lines and the install line), E228 (editing a live function on its own text with pg_get_functiondef and stopping with a notice when the
--   body is unknown: taken word for word), E237 and E238 (package_seat_plan238: the package of a company from its buyer; taken: the pool of a company follows its real package, Basic 250 GB
--   by default only when no package is found), E240 and E244 (a pure rule proved over its whole truth table in the selftest and again in the DDL guard, ENABLE ALWAYS, an install switch).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e245_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regclass('public.package_fact') is null then raise exception 'E245: E201 package_fact is missing; nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E245: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E245: E238 is missing (package_seat_plan238); nothing was changed'; end if;
  if to_regclass('public.org_members') is null then raise exception 'E245: public.org_members is missing; nothing was changed'; end if;
end $pre$;

-- 1. the meter: one row per company and month; counters only grow; each alert is stamped once
create table if not exists public.transfer_meter245 (
  org_id          uuid        not null,
  month           date        not null,
  mail_out_bytes  bigint      not null default 0,
  download_bytes  bigint      not null default 0,
  events          bigint      not null default 0,
  alerted_70      timestamptz,
  alerted_85      timestamptz,
  alerted_100     timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  primary key (org_id, month),
  constraint transfer_meter245_month_chk check (month = date_trunc('month', month)::date),
  constraint transfer_meter245_bytes_chk check (mail_out_bytes >= 0 and download_bytes >= 0 and events >= 0),
  constraint transfer_meter245_alert_order_chk check ((alerted_85 is null or alerted_70 is not null) and (alerted_100 is null or alerted_85 is not null))
);
alter table public.transfer_meter245 enable row level security;
alter table public.transfer_meter245 force row level security;
revoke all on table public.transfer_meter245 from public, anon, authenticated;
grant select on table public.transfer_meter245 to service_role;
do $pol$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'transfer_meter245' and policyname = 'transfer_meter245_deny_clients') then
    create policy transfer_meter245_deny_clients on public.transfer_meter245 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'transfer_meter245' and policyname = 'transfer_meter245_service_read') then
    create policy transfer_meter245_service_read on public.transfer_meter245 for select to service_role using (true);
  end if;
end $pol$;

-- 2. the walls (ENABLE ALWAYS): a counter never goes back, an alert stamp is set once and never cleared, a row is never deleted, the table is never truncated
create or replace function public.transfer_meter_wall245()
returns trigger language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then raise exception 'E245 wall: a transfer meter row is never deleted' using errcode = 'P0E45'; end if;
  if tg_op = 'TRUNCATE' then raise exception 'E245 wall: the transfer meter is never truncated' using errcode = 'P0E45'; end if;
  if new.org_id is distinct from old.org_id or new.month is distinct from old.month then
    raise exception 'E245 wall: a meter row keeps its company and month' using errcode = 'P0E45';
  end if;
  if new.mail_out_bytes < old.mail_out_bytes or new.download_bytes < old.download_bytes or new.events < old.events then
    raise exception 'E245 wall: a transfer counter only grows' using errcode = 'P0E45';
  end if;
  if (old.alerted_70 is not null and new.alerted_70 is distinct from old.alerted_70)
     or (old.alerted_85 is not null and new.alerted_85 is distinct from old.alerted_85)
     or (old.alerted_100 is not null and new.alerted_100 is distinct from old.alerted_100) then
    raise exception 'E245 wall: an alert stamp is set once and never changed' using errcode = 'P0E45';
  end if;
  new.updated_at := now();
  return new;
end $$;
revoke all on function public.transfer_meter_wall245() from public, anon, authenticated;

drop trigger if exists transfer_meter_wall245 on public.transfer_meter245;
create trigger transfer_meter_wall245 before update or delete on public.transfer_meter245 for each row execute function public.transfer_meter_wall245();
alter table public.transfer_meter245 enable always trigger transfer_meter_wall245;
drop trigger if exists transfer_meter_truncate245 on public.transfer_meter245;
create trigger transfer_meter_truncate245 before truncate on public.transfer_meter245 for each statement execute function public.transfer_meter_wall245();
alter table public.transfer_meter245 enable always trigger transfer_meter_truncate245;

-- 3. pure rules: the level of a month (proved over a sweep in the selftest and again in the DDL guard), the pool of a package in bytes (decimal GB of the card)
create or replace function public.transfer_level245(_used bigint, _pool bigint)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when _pool is null or _pool <= 0 or _used is null or _used < 0 then 'unknown'
    when _used * 100 >= _pool * 100 then '100'
    when _used * 100 >= _pool * 85 then '85'
    when _used * 100 >= _pool * 70 then '70'
    else 'ok' end
$$;

create or replace function public.transfer_pool_bytes245(_plan text)
returns bigint language sql stable security definer set search_path = public, pg_temp as $$
  select (f.pool_gb::bigint * 1000000000::bigint) from public.package_fact f where f.plan = _plan
$$;

-- the company of a person: the company he owns first, then his oldest active membership
create or replace function public.transfer_org_of_user245(_user uuid)
returns uuid language plpgsql stable security definer set search_path = public, pg_temp as $$
declare o uuid;
begin
  if _user is null then return null; end if;
  if to_regclass('public.organisations') is not null then
    execute 'select o.id from public.organisations o where o.owner_id = $1 and coalesce((to_jsonb(o)->>''deleted_at''), '''') = '''' order by (to_jsonb(o)->>''created_at'') nulls last limit 1'
       into o using _user;
    if o is not null then return o; end if;
  end if;
  select m.org_id into o from public.org_members m
   where m.user_id = _user and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'left', 'suspended')
   order by (to_jsonb(m)->>'created_at') nulls last limit 1;
  return o;
end $$;

-- the plan and pool of a company (its real package from E238; Basic only when no package is found, so a company is never given more than it bought)
create or replace function public.transfer_pool_of_org245(_org uuid)
returns table (plan text, pool_bytes bigint, plan_source text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare p text; s text;
begin
  select x.plan, x.source into p, s from public.package_seat_plan238(_org) x limit 1;
  if p is null or not exists (select 1 from public.package_fact f where f.plan = p) then p := 'basic'; s := 'default_smallest'; end if;
  return query select p, public.transfer_pool_bytes245(p), s;
end $$;

-- 3b. THE COMPANY ALERT LIST LEARNS THE METER'S WORDS (his paste 16 Dec 2026 20:4x PKT: on the live table org_anomalies the alert row was refused, email NOT NULL, and an
--     older CHECK on kind allows only five Lovable words). The list is only WIDENED: every word it allows today stays, the words the Org doors already write (E224, E231, E232)
--     and the three transfer words are added. A check of another shape is left untouched with a notice (the alert step never fails a meter). One sql.edit line on the
--     E225 chain with the SHA-256 AND SHA-512 of the old and the new rule. Idempotent: a list that already holds every word is not touched again.
do $kind$
declare
  c record; old_def text; vals text[]; want text[] := array['impossible_travel','new_country','brute_force','mass_export','token_reuse',
    'admin_no_mfa','break_glass_grant','dormant_admin','export_changed','revoke_burst','role_burst','split_view','staff_access',
    'transfer.pool.70','transfer.pool.85','transfer.pool.100'];
  merged text[]; new_def text;
begin
  for c in select con.oid, con.conname from pg_constraint con
            where con.conrelid = 'public.org_anomalies'::regclass and con.contype = 'c'
              and pg_get_constraintdef(con.oid) ~ '\mkind\M' loop
    old_def := pg_get_constraintdef(c.oid);
    -- two shapes are understood: ARRAY['a'::text, ...] (Lovable) and '{a,b}'::text[] (this file); any other shape is left untouched
    if old_def ~ '^CHECK \(\(kind = ANY \(ARRAY\[' then
      select array_agg(m[1] order by m[1]) into vals from regexp_matches(old_def, '''([^'']*)''', 'g') m;
    elsif old_def ~ '^CHECK \(\(kind = ANY \(''\{[^''{}"]*\}''::text\[\]\)\)\)$' then
      vals := string_to_array(substring(old_def from '\{([^}]*)\}'), ',');
    else
      raise notice 'E245: the kind check % has a shape this file does not know; left untouched (%)', c.conname, old_def;
      continue;
    end if;
    if vals @> want then continue; end if;
    select array_agg(distinct v order by v) into merged from unnest(coalesce(vals, '{}') || want) v;
    new_def := format('CHECK (kind = ANY (%L::text[]))', merged);
    execute format('alter table public.org_anomalies drop constraint %I', c.conname);
    execute format('alter table public.org_anomalies add constraint %I %s', c.conname, new_def);
    perform public.org_ledger_append225('sql.edit', 'org_anomalies.' || c.conname,
      jsonb_build_object('by', 'E245', 'why', 'kind list widened, every old word kept',
        'old_sha256', encode(extensions.digest(old_def, 'sha256'), 'hex'), 'old_sha512', encode(extensions.digest(old_def, 'sha512'), 'hex'),
        'new_sha256', encode(extensions.digest(new_def, 'sha256'), 'hex'), 'new_sha512', encode(extensions.digest(new_def, 'sha512'), 'hex'),
        'added', to_jsonb(array(select unnest(merged) except select unnest(coalesce(vals, '{}'))))));
    raise notice 'E245: org_anomalies.% widened (old words kept)', c.conname;
  end loop;
end $kind$;

-- 3c. a pure check the selftest and CHECK_E245 ask: can the live alert list take every transfer word with the live columns (a rolled-back probe, nothing stays)
create or replace function public.transfer_alert_writable245() returns boolean
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare o uuid;
begin
  select m.org_id into o from public.org_members m limit 1;
  if o is null then return null; end if;
  begin
    insert into public.org_anomalies (org_id, kind, email, severity, state, detail)
    select o, 'transfer.pool.' || l, '', case l when '70' then 'medium' else 'high' end, 'open', 'E245 probe' from unnest(array['70','85','100']) l;
    raise exception using errcode = 'P0E4P', message = 'probe rolled back';
  exception
    when sqlstate 'P0E4P' then return true;
    when others then return false;
  end;
end $$;
revoke all on function public.transfer_alert_writable245() from public, anon, authenticated;

-- the alert step (one place): reads the month, stamps every level already passed that has no stamp yet, one alert row and one ledger line per level; idempotent
create or replace function public.transfer_alert245(_org uuid, _month date)
returns jsonb language plpgsql volatile security definer set search_path = public, extensions, pg_temp as $$
declare
  mon date := _month;
  r public.transfer_meter245%rowtype;
  p text; pool bigint; lvl text; used bigint; crossed text[] := '{}'; l text; sev text;
begin
  select * into r from public.transfer_meter245 t where t.org_id = _org and t.month = mon for update;
  if not found then return jsonb_build_object('used_bytes', 0, 'pool_bytes', null, 'level', 'ok', 'alerts', '[]'::jsonb); end if;
  select x.plan, x.pool_bytes into p, pool from public.transfer_pool_of_org245(_org) x;
  used := r.mail_out_bytes + r.download_bytes;
  lvl := public.transfer_level245(used, pool);
  if lvl in ('70', '85', '100') and r.alerted_70 is null then crossed := array_append(crossed, '70'); end if;
  if lvl in ('85', '100') and r.alerted_85 is null then crossed := array_append(crossed, '85'); end if;
  if lvl = '100' and r.alerted_100 is null then crossed := array_append(crossed, '100'); end if;

  if array_length(crossed, 1) is not null then
    update public.transfer_meter245 t
       set alerted_70  = coalesce(t.alerted_70,  case when '70'  = any(crossed) then now() end),
           alerted_85  = coalesce(t.alerted_85,  case when '85'  = any(crossed) then now() end),
           alerted_100 = coalesce(t.alerted_100, case when '100' = any(crossed) then now() end)
     where t.org_id = _org and t.month = mon;
    foreach l in array crossed loop
      -- the Org alert screen knows low, medium and high (src/lib/org.ts); 100 percent is high, the words say 100%. email = '' because this is a company alert, never a person
      -- (E224 org_anomaly_open224 convention; the live table keeps email NOT NULL, his paste of 16 Dec 2026 20:4x)
      sev := case l when '70' then 'medium' else 'high' end;
      begin
        insert into public.org_anomalies (org_id, kind, email, severity, state, detail)
        values (_org, 'transfer.pool.' || l, '', sev, 'open',
                format('Your company has used %s%% of its %s GB monthly transfer (%s). Nothing is blocked or billed.', l, (pool / 1000000000)::text, to_char(mon, 'FMMonth YYYY')));
      exception when others then
        raise warning 'E245: the alert row could not be written (%); the meter stands', sqlerrm;
      end;
      perform public.org_ledger_append225('transfer.pool', encode(extensions.digest(_org::text, 'sha256'), 'hex'),
        jsonb_build_object('month', mon, 'level', l, 'used_bytes', used, 'pool_bytes', pool, 'plan', p));
    end loop;
  end if;
  return jsonb_build_object('used_bytes', used, 'pool_bytes', pool, 'level', lvl, 'alerts', to_jsonb(crossed));
end $$;
revoke all on function public.transfer_alert245(uuid, date) from public, anon, authenticated;

-- 4. THE ONE WRITER: add outbound bytes to a company's month; alerts are stamped once per level and month, each one an alert row and one ledger line; NOTHING is ever refused to the
--    customer: a bad call answers as data and the mail or the download goes on
create or replace function public.transfer_add245(_org uuid, _kind text, _bytes bigint)
returns jsonb language plpgsql volatile security definer set search_path = public, extensions, pg_temp as $$
declare
  mon date := date_trunc('month', now())::date;
  r public.transfer_meter245%rowtype; j jsonb;
begin
  if _org is null then return jsonb_build_object('ok', false, 'error', 'bad_org'); end if;
  if _kind is null or _kind not in ('mail_out', 'download') then return jsonb_build_object('ok', false, 'error', 'bad_kind'); end if;
  if _bytes is null or _bytes <= 0 or _bytes > 10000000000000 then return jsonb_build_object('ok', false, 'error', 'bad_bytes'); end if;

  insert into public.transfer_meter245 as t (org_id, month, mail_out_bytes, download_bytes, events)
  values (_org, mon, case when _kind = 'mail_out' then _bytes else 0 end, case when _kind = 'download' then _bytes else 0 end, 1)
  on conflict (org_id, month) do update
     set mail_out_bytes = t.mail_out_bytes + excluded.mail_out_bytes,
         download_bytes = t.download_bytes + excluded.download_bytes,
         events         = t.events + 1
  returning * into r;

  j := public.transfer_alert245(_org, mon);
  return jsonb_build_object('ok', true, 'month', mon, 'used_bytes', j->'used_bytes', 'pool_bytes', j->'pool_bytes', 'level', j->'level', 'alerts', j->'alerts');
end $$;
revoke all on function public.transfer_add245(uuid, text, bigint) from public, anon, authenticated;
grant execute on function public.transfer_add245(uuid, text, bigint) to service_role;

-- the recipients of a message (to + cc + bcc, both column families, distinct, at least 1)
create or replace function public.transfer_recipients245(_m jsonb)
returns integer language sql immutable set search_path = pg_catalog as $$
  select greatest(1, count(distinct lower(btrim(a))))::integer
    from (select jsonb_array_elements_text(coalesce(_m->k, '[]'::jsonb)) a
            from unnest(array['to_addrs', 'cc_addrs', 'bcc_addrs', 'to_addresses', 'cc_addresses', 'bcc_addresses']) k
           where jsonb_typeof(_m->k) = 'array') x
   where btrim(a) <> ''
$$;

-- 5. the outbound mail meter (AFTER INSERT on mail_messages): never blocks a mail
create or replace function public.transfer_mail_meter245()
returns trigger language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare o uuid; b bigint; j jsonb;
begin
  begin
    if new.direction::text <> 'out' or new.mig_session_id is not null then return null; end if;
    o := new.org_id;
    if o is null then select t.org_id into o from public.mail_threads t where t.id = new.thread_id; end if;
    if o is null then return null; end if;
    j := to_jsonb(new);
    b := (coalesce(octet_length(new.subject), 0) + coalesce(octet_length(new.body_text), 0) + coalesce(octet_length(new.body_html), 0) + 2048)::bigint
         * public.transfer_recipients245(j);
    perform public.transfer_add245(o, 'mail_out', b);
  exception when others then
    raise warning 'E245: the outbound mail meter skipped one message (%); the mail is not affected', sqlerrm;
  end;
  return null;
end $$;
revoke all on function public.transfer_mail_meter245() from public, anon, authenticated;

-- 6. the outbound attachment meter (AFTER INSERT on mail_attachments): once per recipient of its outbound message; never blocks
create or replace function public.transfer_attach_meter245()
returns trigger language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare m record; o uuid;
begin
  begin
    if coalesce(new.size_bytes, 0) <= 0 then return null; end if;
    select x.direction::text as dir, x.org_id, x.thread_id, x.mig_session_id, to_jsonb(x) as j into m from public.mail_messages x where x.id = new.message_id;
    if not found or m.dir <> 'out' or m.mig_session_id is not null then return null; end if;
    o := coalesce(new.org_id, m.org_id);
    if o is null then select t.org_id into o from public.mail_threads t where t.id = m.thread_id; end if;
    if o is null then return null; end if;
    perform public.transfer_add245(o, 'mail_out', new.size_bytes * public.transfer_recipients245(m.j));
  exception when others then
    raise warning 'E245: the attachment meter skipped one file (%); the mail is not affected', sqlerrm;
  end;
  return null;
end $$;
revoke all on function public.transfer_attach_meter245() from public, anon, authenticated;

do $trg$
begin
  if to_regclass('public.mail_messages') is not null then
    execute 'drop trigger if exists transfer_mail_meter245 on public.mail_messages';
    execute 'create trigger transfer_mail_meter245 after insert on public.mail_messages for each row execute function public.transfer_mail_meter245()';
    execute 'alter table public.mail_messages enable always trigger transfer_mail_meter245';
  else
    raise notice 'E245: public.mail_messages is missing; the outbound mail meter waits for it';
  end if;
  if to_regclass('public.mail_attachments') is not null then
    execute 'drop trigger if exists transfer_attach_meter245 on public.mail_attachments';
    execute 'create trigger transfer_attach_meter245 after insert on public.mail_attachments for each row execute function public.transfer_attach_meter245()';
    execute 'alter table public.mail_attachments enable always trigger transfer_attach_meter245';
  else
    raise notice 'E245: public.mail_attachments is missing; the attachment meter waits for it';
  end if;
end $trg$;

-- 7. the download meter: the download door (mail_attach_resolve, E48 / E74) adds the file size of every successful answer; its body stays word for word, only the call is added
create or replace function public.transfer_download245(_user uuid, _bytes bigint)
returns void language plpgsql volatile security definer set search_path = public, extensions, pg_temp as $$
declare o uuid;
begin
  begin
    if coalesce(_bytes, 0) <= 0 then return; end if;
    o := public.transfer_org_of_user245(_user);
    if o is null then return; end if;
    perform public.transfer_add245(o, 'download', _bytes);
  exception when others then
    raise warning 'E245: the download meter skipped one file (%); the download is not affected', sqlerrm;
  end;
end $$;
revoke all on function public.transfer_download245(uuid, bigint) from public, anon, authenticated;

do $resolve$
declare d text; n text; hits int;
begin
  if to_regprocedure('public.mail_attach_resolve(uuid,uuid)') is null then
    raise notice 'E245: mail_attach_resolve is missing; downloads are not metered until E48 runs';
    return;
  end if;
  d := pg_get_functiondef('public.mail_attach_resolve(uuid,uuid)'::regprocedure);
  if position('transfer_download245' in d) > 0 then
    raise notice 'E245: the download door already meters downloads';
    return;
  end if;
  hits := (length(d) - length(replace(d, 'return jsonb_build_object(''ok'', true, ''rel_path''', ''))) / length('return jsonb_build_object(''ok'', true, ''rel_path''');
  if hits < 1 or d !~* '\mSTABLE\M' then
    raise notice 'E245: the live body of mail_attach_resolve is not the one this file knows; downloads are not metered and nothing was changed';
    return;
  end if;
  n := replace(d, 'return jsonb_build_object(''ok'', true, ''rel_path''',
               'perform public.transfer_download245(_user, r.size_bytes); return jsonb_build_object(''ok'', true, ''rel_path''');
  n := regexp_replace(n, '\mSTABLE\M', 'VOLATILE', 'i');
  execute n;
  revoke all on function public.mail_attach_resolve(uuid, uuid) from public, anon, authenticated;
  grant execute on function public.mail_attach_resolve(uuid, uuid) to service_role;
  perform public.org_ledger_append225('sql.edit', 'mail_attach_resolve', jsonb_build_object('by', 'E245', 'what', 'download meter call added before every successful answer; volatile',
    'answers_metered', hits, 'sha256', encode(extensions.digest(n, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(n, 'sha512'), 'hex')));
end $resolve$;

-- 8. the reader for the signed dashboard door: the caller's company, this month, plain numbers (service role only)
create or replace function public.transfer_state245(_user uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  o uuid := public.transfer_org_of_user245(_user);
  mon date := date_trunc('month', now())::date;
  r public.transfer_meter245%rowtype; p text; pool bigint; src text; used bigint;
begin
  if o is null then return jsonb_build_object('ok', false, 'error', 'no_company'); end if;
  select * into r from public.transfer_meter245 t where t.org_id = o and t.month = mon;
  select x.plan, x.pool_bytes, x.plan_source into p, pool, src from public.transfer_pool_of_org245(o) x;
  used := coalesce(r.mail_out_bytes, 0) + coalesce(r.download_bytes, 0);
  return jsonb_build_object('ok', true, 'month', mon, 'resets_on', (mon + interval '1 month')::date,
    'used_bytes', used, 'mail_out_bytes', coalesce(r.mail_out_bytes, 0), 'download_bytes', coalesce(r.download_bytes, 0),
    'pool_bytes', pool, 'pool_gb', (pool / 1000000000),
    'percent', case when pool > 0 then round(used * 100.0 / pool, 1) else null end,
    'level', public.transfer_level245(used, pool), 'plan', p, 'plan_source', src,
    'slowed', false, 'billed', false);
end $$;
revoke all on function public.transfer_state245(uuid) from public, anon, authenticated;
grant execute on function public.transfer_state245(uuid) to service_role;

-- 9. drift census (must be empty) and the self-audit invariant
create or replace function public.transfer_drift245()
returns table (org_id uuid, month date, problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select t.org_id, t.month, 'alert stamp missing for a level already passed'
    from public.transfer_meter245 t
    cross join lateral public.transfer_pool_of_org245(t.org_id) p
   where t.month = date_trunc('month', now())::date
     and ((public.transfer_level245(t.mail_out_bytes + t.download_bytes, p.pool_bytes) in ('70', '85', '100') and t.alerted_70 is null)
       or (public.transfer_level245(t.mail_out_bytes + t.download_bytes, p.pool_bytes) in ('85', '100') and t.alerted_85 is null)
       or (public.transfer_level245(t.mail_out_bytes + t.download_bytes, p.pool_bytes) = '100' and t.alerted_100 is null))
  union all
  select t.org_id, t.month, 'events counted without bytes' from public.transfer_meter245 t where t.events > 0 and t.mail_out_bytes + t.download_bytes = 0
$$;
revoke all on function public.transfer_drift245() from public, anon, authenticated;
grant execute on function public.transfer_drift245() to service_role;

create or replace function public.transfer_audit245()
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return exists (select 1 from pg_trigger where tgrelid = 'public.transfer_meter245'::regclass and tgname = 'transfer_meter_wall245' and tgenabled = 'A')
     and exists (select 1 from pg_trigger where tgrelid = 'public.transfer_meter245'::regclass and tgname = 'transfer_meter_truncate245' and tgenabled = 'A')
     and (select relforcerowsecurity from pg_class where oid = 'public.transfer_meter245'::regclass)
     and not has_table_privilege('authenticated', 'public.transfer_meter245', 'select')
     and not has_function_privilege('authenticated', 'public.transfer_add245(uuid,text,bigint)', 'execute')
     and not exists (select 1 from public.transfer_drift245());
end $$;
revoke all on function public.transfer_audit245() from public, anon, authenticated;
grant execute on function public.transfer_audit245() to service_role;

-- 10. the DDL guard (E240 / E244 pattern): the walls stay ENABLE ALWAYS, the level rule stays exact, the download door keeps its meter, nothing of the meter is dropped
create or replace function public.transfer_guard245_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e245_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(transfer_meter245|transfer_(add|alert|level|state|mail_meter|attach_meter|download|meter_wall)245)' then
        raise exception 'E245 guard: % may not be dropped (the monthly transfer meter); disable the event trigger transfer_guard245 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname in ('transfer_meter_wall245', 'transfer_meter_truncate245', 'transfer_mail_meter245', 'transfer_attach_meter245') and t.tgenabled <> 'A') then
    raise exception 'E245 guard: the transfer meter triggers must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.transfer_level245(bigint,bigint)') is not null
     and (public.transfer_level245(69, 100) <> 'ok' or public.transfer_level245(70, 100) <> '70' or public.transfer_level245(85, 100) <> '85'
          or public.transfer_level245(100, 100) <> '100' or public.transfer_level245(5, 0) <> 'unknown') then
    raise exception 'E245 guard: transfer_level245 must keep the 70 / 85 / 100 percent levels exactly';
  end if;
  if to_regprocedure('public.mail_attach_resolve(uuid,uuid)') is not null
     and position('transfer_download245' in pg_get_functiondef('public.mail_attach_resolve(uuid,uuid)'::regprocedure)) = 0
     and exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.edit' and l.subject = 'mail_attach_resolve' and l.payload->>'by' = 'E245') then
    raise exception 'E245 guard: mail_attach_resolve must keep its download meter call (transfer_download245)';
  end if;
end $$;
revoke all on function public.transfer_guard245_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'transfer_guard245') then
    begin
      create event trigger transfer_guard245 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION') execute function public.transfer_guard245_ddl();
    exception when insufficient_privilege then raise notice 'E245: the event trigger transfer_guard245 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'transfer_guard245_drop') then
    begin
      create event trigger transfer_guard245_drop on sql_drop execute function public.transfer_guard245_ddl();
    exception when insufficient_privilege then raise notice 'E245: the event trigger transfer_guard245_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'transfer_guard245' and evtenabled = 'D') then execute 'alter event trigger transfer_guard245 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'transfer_guard245_drop' and evtenabled = 'D') then execute 'alter event trigger transfer_guard245_drop enable'; end if;
end $evt$;

-- 10b. repair (idempotent): a row that passed a level without its alert (a row written with the walls off, an older writer) gets its stamps, alert rows and ledger lines now
do $repair$
declare d record; n int := 0;
begin
  for d in select distinct x.org_id, x.month from public.transfer_drift245() x where x.problem like 'alert stamp missing%' loop
    perform public.transfer_alert245(d.org_id, d.month); n := n + 1;
  end loop;
  if n > 0 then raise notice 'E245: % company month(s) got their missing transfer alerts', n; end if;
end $repair$;

-- 11. SELFTEST (everything rolled back with SQLSTATE P0E4X): property sweep of the level rule, refusals as data, the walls, the outbound mail and attachment meter per recipient,
--     incoming / migrated mail not counted, alerts once per level with their ledger lines, the download door meters, the reader answers
create or replace function pg_temp.e245_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E245 selftest failed: %', _what; end if; end $$;

do $selftest$
declare
  o uuid := 'e2450000-0000-4000-8000-0000000000a1'; u uuid := 'e2450000-0000-4000-8000-0000000000b1';
  th uuid := 'e2450000-0000-4000-8000-0000000000c1'; m1 uuid := 'e2450000-0000-4000-8000-0000000000d1'; m2 uuid := 'e2450000-0000-4000-8000-0000000000d2';
  j jsonb; n bigint; pool bigint; ok boolean; i int; used bigint; member_ok boolean := false;
begin
  -- the level rule: a property sweep (every percent from 0 to 120 on three pool sizes)
  foreach pool in array array[100::bigint, 250000000000::bigint, 500000000000000::bigint] loop
    for i in 0..120 loop
      used := pool * i / 100;
      perform pg_temp.e245_ok(public.transfer_level245(used, pool) = case when i >= 100 then '100' when i >= 85 then '85' when i >= 70 then '70' else 'ok' end,
                              format('level at %s percent of %s', i, pool));
    end loop;
  end loop;
  perform pg_temp.e245_ok(public.transfer_level245(5, 0) = 'unknown' and public.transfer_level245(-1, 10) = 'unknown' and public.transfer_level245(1, null) = 'unknown', 'unknown inputs');
  perform pg_temp.e245_ok(public.transfer_pool_bytes245('basic') = (select pool_gb::bigint * 1000000000 from public.package_fact where plan = 'basic'), 'the Basic pool comes from his table');
  perform pg_temp.e245_ok(public.transfer_recipients245('{"to_addrs":["a@x.com","A@x.com "],"cc_addrs":["b@x.com"],"bcc_addrs":[""]}'::jsonb) = 2, 'recipients are distinct and non-empty');
  perform pg_temp.e245_ok(public.transfer_recipients245('{}'::jsonb) = 1, 'a message always leaves at least once');

  begin
    -- refusals as data (the customer is never refused)
    perform pg_temp.e245_ok(public.transfer_add245(null, 'mail_out', 10)->>'error' = 'bad_org', 'refused: no company');
    perform pg_temp.e245_ok(public.transfer_add245(o, 'upload', 10)->>'error' = 'bad_kind', 'refused: an upload is not outbound');
    perform pg_temp.e245_ok(public.transfer_add245(o, 'download', 0)->>'error' = 'bad_bytes', 'refused: zero bytes');
    perform pg_temp.e245_ok(public.transfer_add245(o, 'download', 10000000000001)->>'error' = 'bad_bytes', 'refused: more than 10 TB in one call');
    perform pg_temp.e245_ok(not exists (select 1 from public.transfer_meter245 where org_id = o), 'a refused call writes nothing');

    -- the company of the person: the selftest member
    begin
      -- the probe company is owned by the probe person (the E238 seat guard always admits the account holder), so the member part runs on every database shape
      if to_regclass('auth.users') is not null then
        execute 'insert into auth.users (id, email) values ($1, ''e245.probe@e245.invalid'')' using u;
      end if;
      if to_regclass('public.organisations') is not null then
        execute 'insert into public.organisations (id, name, slug, owner_id) values ($1, ''E245 probe'', ''e245-probe'', $2)' using o, u;
      end if;
      insert into public.org_members (org_id, user_id) values (o, u);
      member_ok := true;
    exception when not_null_violation or foreign_key_violation or check_violation or unique_violation or invalid_text_representation then
      raise notice 'E245 selftest: the live org_members shape refused the probe member (%); the member part is skipped', sqlerrm;
    end;
    if member_ok then perform pg_temp.e245_ok(public.transfer_org_of_user245(u) = o, 'the company of a member'); end if;

    -- an incoming mail and a migrated mail are not counted; an outbound mail to 3 recipients is counted three times
    if to_regclass('public.mail_threads') is not null and to_regclass('public.mail_messages') is not null then
     begin
      execute 'insert into public.mail_threads (id, org_id) values ($1, $2)' using th, o;
      execute 'insert into public.mail_messages (id, org_id, thread_id, direction, subject, body_text) values ($1, $2, $3, ''in'', ''hi'', repeat(''x'', 1000))'
        using 'e2450000-0000-4000-8000-0000000000e1'::uuid, o, th;
      -- FIX (his 16 Dec 2026 20:31 PKT paste: the E35 walled garden refused a migrated probe row written directly, AX050):
      -- a migrated mail may only arrive through the E35 door, so the probe takes that same door: an open migration session (status running, not locked)
      -- and the transaction setting anexomail.mig_gate = that session id. If a live shape still refuses it, ONLY this check is skipped with a notice.
      begin
        if to_regclass('public.mig_sessions') is not null then
          execute 'insert into public.mig_sessions (id, org_id, user_id, mailbox, provider, source_host, source_login, status, locked) values ($1, $2, $3, ''e245.probe@e245.invalid'', ''imap'', ''e245.invalid'', ''e245'', ''running'', false)'
            using 'e2450000-0000-4000-8000-0000000000f1'::uuid, o, u;
        end if;
        perform set_config('anexomail.mig_gate', 'e2450000-0000-4000-8000-0000000000f1', true);
        execute 'insert into public.mail_messages (id, org_id, thread_id, direction, subject, body_text, mig_session_id) values ($1, $2, $3, ''out'', ''old'', repeat(''x'', 1000), $4)'
          using 'e2450000-0000-4000-8000-0000000000e2'::uuid, o, th, 'e2450000-0000-4000-8000-0000000000f1'::uuid;
        perform set_config('anexomail.mig_gate', '', true);
      exception when sqlstate 'AX050' or not_null_violation or foreign_key_violation or check_violation or unique_violation or undefined_column or invalid_text_representation then
        perform set_config('anexomail.mig_gate', '', true);
        raise notice 'E245 selftest: the live migration door refused the probe (%); only the migrated-mail check is skipped', sqlerrm;
      end;
      perform pg_temp.e245_ok(not exists (select 1 from public.transfer_meter245 where org_id = o), 'incoming and migrated mail are not counted');
      execute 'insert into public.mail_messages (id, org_id, thread_id, direction, subject, body_text, to_addrs, cc_addrs) values ($1, null, $2, ''out'', ''abcd'', repeat(''y'', 996), array[''p@a.com'',''q@a.com''], array[''r@a.com''])'
        using m1, th;
      select mail_out_bytes into n from public.transfer_meter245 where org_id = o;
      perform pg_temp.e245_ok(n = (4 + 996 + 2048) * 3, format('an outbound mail counts once per recipient (got %s)', n));
      if to_regclass('public.mail_attachments') is not null then
        execute 'insert into public.mail_attachments (message_id, filename, size_bytes) values ($1, ''a.pdf'', 5000)' using m1;
        select mail_out_bytes into n from public.transfer_meter245 where org_id = o;
        perform pg_temp.e245_ok(n = (4 + 996 + 2048) * 3 + 5000 * 3, 'an outbound attachment counts once per recipient');
        execute 'insert into public.mail_attachments (message_id, filename, size_bytes) values ($1, ''in.pdf'', 7777)' using 'e2450000-0000-4000-8000-0000000000e1'::uuid;
        select mail_out_bytes into n from public.transfer_meter245 where org_id = o;
        perform pg_temp.e245_ok(n = (4 + 996 + 2048) * 3 + 5000 * 3, 'an incoming attachment is not counted');
      end if;
     exception when not_null_violation or foreign_key_violation or check_violation or unique_violation or undefined_column or invalid_text_representation then
      raise notice 'E245 selftest: the live mail table shape refused a probe row (%); the mail part is skipped', sqlerrm;
     end;
    end if;

    -- alerts: crossing 70 and then 100 stamps each level once, writes one alert row and one ledger line per level
    select x.pool_bytes into pool from public.transfer_pool_of_org245(o) x;
    used := coalesce((select mail_out_bytes + download_bytes from public.transfer_meter245 where org_id = o), 0);
    j := public.transfer_add245(o, 'download', (pool * 72 / 100) - used);
    perform pg_temp.e245_ok(j->>'level' = '70' and j->'alerts' = '["70"]'::jsonb, 'crossing 70 percent alerts once: ' || j::text);
    j := public.transfer_add245(o, 'download', 1);
    perform pg_temp.e245_ok(j->'alerts' = '[]'::jsonb, 'the 70 percent alert is not repeated');
    j := public.transfer_add245(o, 'download', pool);
    perform pg_temp.e245_ok(j->>'level' = '100' and j->'alerts' = '["85", "100"]'::jsonb, 'a jump past 100 percent stamps 85 and 100 together: ' || j::text);
    perform pg_temp.e245_ok(not exists (select 1 from public.org_anomalies where org_id = o and kind like 'transfer.pool.%' and (email is null or severity not in ('low', 'medium', 'high'))),
                            'every transfer alert has the live columns: email set (empty, no person) and a severity the Org screen knows');
    perform pg_temp.e245_ok((select count(*) from public.org_anomalies where org_id = o and kind like 'transfer.pool.%') = 3, 'three alert rows, one per level');
    perform pg_temp.e245_ok((select count(*) from public.org_system_ledger225 where kind = 'transfer.pool' and subject = encode(extensions.digest(o::text, 'sha256'), 'hex')) = 3,
                            'three ledger lines, the company only as its SHA-256');
    perform pg_temp.e245_ok(not exists (select 1 from public.org_system_ledger225 where kind = 'transfer.pool' and payload::text ~* '@'), 'no address in a ledger line');
    perform pg_temp.e245_ok(not exists (select 1 from public.transfer_drift245() d where d.org_id = o), 'the drift census is empty for a correct company');

    -- the walls refuse a counter going back, an alert being cleared, a delete and a truncate (the table owner too)
    ok := false; begin update public.transfer_meter245 set download_bytes = 0 where org_id = o; exception when sqlstate 'P0E45' then ok := true; end;
    perform pg_temp.e245_ok(ok, 'refused: a counter going back');
    ok := false; begin update public.transfer_meter245 set alerted_100 = null where org_id = o; exception when sqlstate 'P0E45' or check_violation then ok := true; end;
    perform pg_temp.e245_ok(ok, 'refused: clearing an alert stamp');
    ok := false; begin delete from public.transfer_meter245 where org_id = o; exception when sqlstate 'P0E45' then ok := true; end;
    perform pg_temp.e245_ok(ok, 'refused: deleting a meter row');
    ok := false; begin truncate public.transfer_meter245; exception when sqlstate 'P0E45' then ok := true; end;
    perform pg_temp.e245_ok(ok, 'refused: truncating the meter');

    -- the reader answers the caller's company, this month, never slowed or billed
    if member_ok then
    j := public.transfer_state245(u);
    perform pg_temp.e245_ok((j->>'ok')::boolean and j->>'level' = '100' and (j->>'slowed')::boolean = false and (j->>'billed')::boolean = false and (j->>'pool_bytes')::bigint = pool,
                            'the reader answers: ' || j::text);
    end if;
    perform pg_temp.e245_ok(public.transfer_state245('e2450000-0000-4000-8000-0000000000ff')->>'error' = 'no_company', 'a person with no company gets no numbers');

    -- the download door meters (only when this database carries it and E245 edited it)
    if member_ok and position('transfer_download245' in coalesce(pg_get_functiondef(to_regprocedure('public.mail_attach_resolve(uuid,uuid)')), '')) > 0 then
      perform pg_temp.e245_ok((select provolatile from pg_proc where oid = 'public.mail_attach_resolve(uuid,uuid)'::regprocedure) = 'v', 'the download door may write (volatile)');
      if to_regclass('public.org_attachment_blobs') is not null and to_regclass('public.mail_outbound_attachments') is not null then
       begin
        execute 'insert into public.org_attachment_blobs (org_id, sha256, rel_path, size_bytes) values ($1, repeat(''a'', 64), ''e245/a'', 4321)' using o;
        execute 'insert into public.mail_outbound_attachments (id, org_id, user_id, filename, size_bytes, sha256) values ($1, $2, $3, ''x.bin'', 4321, repeat(''a'', 64))'
          using 'e2450000-0000-4000-8000-0000000000aa'::uuid, o, u;
        select download_bytes into n from public.transfer_meter245 where org_id = o;
        j := public.mail_attach_resolve(u, 'e2450000-0000-4000-8000-0000000000aa');
        perform pg_temp.e245_ok((j->>'ok')::boolean and (select download_bytes from public.transfer_meter245 where org_id = o) = n + 4321, 'a successful download is metered: ' || j::text);
        j := public.mail_attach_resolve(u, 'e2450000-0000-4000-8000-0000000000ab');
        perform pg_temp.e245_ok(j->>'error' = 'not_found' and (select download_bytes from public.transfer_meter245 where org_id = o) = n + 4321, 'a refused download is not metered');
       exception when not_null_violation or foreign_key_violation or check_violation or unique_violation or undefined_column then
        raise notice 'E245 selftest: the live blob table shape refused a probe row (%); the download part is skipped', sqlerrm;
       end;
      end if;
    end if;

    perform pg_temp.e245_ok(public.transfer_audit245(), 'the self-audit invariant holds');
    raise exception using errcode = 'P0E4X', message = 'E245 selftest rollback';
  exception when sqlstate 'P0E4X' then
    raise notice 'E245 selftest passed (data part rolled back)';
  end;
end $selftest$;

-- 12. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('transfer_level245', 'transfer_add245', 'transfer_alert245', 'transfer_mail_meter245', 'transfer_attach_meter245', 'transfer_download245', 'transfer_state245', 'transfer_meter_wall245');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E245'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E245', jsonb_build_object('what', 'monthly transfer meter: outbound mail, attachments and downloads counted against the package pool; 70, 85, 100 percent alerts; nothing refused or billed',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e245_install', 'off', false);
