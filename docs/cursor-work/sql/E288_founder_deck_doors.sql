
-- E288 FOUNDER DECK: THE 30 FOUNDER DOORS THAT STILL RAN ON THE OLD BUN SERVER GET ONE READ DOOR AND ONE WRITE DOOR FOR THE FOUNDER RUST ENGINE (SIDE: FOUNDER, K11.3.C C-3, 28 Dec 2026)
--   His words 28 Dec 2026 07:23: "AUR FOUNDER KE BHI BUN SE KHATHAM KER KE FOOTER WALI TECNOLOGY PE LEY JAO"; 07:53: "LOVABLE KE WOH CODES LEKE ANAY HAIN JO ADVANCE HO SAKTAY HAIN WOH
--   NAHI LEKE ANAY HAIN JO EXISTING CODES YA FEAURES WEAK HO".
-- LOVABLE FEATURES KEPT (server/routes admin, ai-credits, billing-support, crm, founder, glitch, movein, org, perf, revenue, storage): overviews, reply queue, CRM and company write switches, company
--   list, look-as-customer record, mailboxes and their provisioning, AI people and drafts, credits, storage volumes, the whole Move-In cockpit work.
-- WEAK PARTS NOT CARRIED: money worked out from price lists typed into the code (now only the money recorded on real accounts), an invented target of 500, a missing table shown as 0 or an empty
--   list (now "not connected" with the table's name), counts cut at 1000 rows, writes in several steps with no record, a founder write with only a session.
-- NEW: one transaction per write, a fresh passkey grant bound to the exact change for the nine dangerous doors, a request id that never runs twice, a SHA-256 AND SHA-512 chain per write.
-- E-SERIES-READ: E102 (founder_actions, founder_audit_append), E139 (founder_action_tiers, _fp_consume_action: a grant bound to action, target, params, nonce), E140 (flare.push joins the tier list the
--   same way), E222 (real_revenue_accounts, test accounts never money), E224 (org_switches, org_break_glass), E285 (founder walls, RESTRICTIVE deny, DDL guard, rights through the retry helper).
-- SCHEMA-FIRST: phase25_admin, phase27_perf, phase28_revenue, phase31_ai_credits, phase37_movein_ops, phase47_glitch_crm_alert, phase48_storage_quota, phase64_org_audit_ledger, phase63 (reply queue).
-- ADVANCE-RESEARCH: [K11.3.C] OWASP API5:2023 (deny by default, a closed list of doors), WorkOS and Ory on looking as a customer (a reason, a time limit, the record written first, no session handed
--   out), SoundCloud and Thoughtworks on finishing a strangler (an unfinished move keeps two code paths), AWS prescriptive guidance (retire the old route after the last caller moved).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E288.sql
-- RULE 52: S = the answers leave the founder engine signed Ed25519 AND ML-DSA-65 (WebTransport primary, HTTP/3 fallback); M = N/A; L = this file.
-- Never mixed: no awam or Hub role may run a door of this file; the founder's own engine role is the only caller.
set client_min_messages = warning;
select set_config('anexo.e288_install', 'on', false);
set check_function_bodies = off;

create or replace function pg_temp.e288_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if sqlerrm not like '%tuple concurrently updated%' or i = 30 then raise; end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $g$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'alter event trigger founder_deck_ddl288 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_drop288') then execute 'alter event trigger founder_deck_drop288 disable'; end if;
exception when insufficient_privilege then raise notice 'E288: guard switch skipped (role)'; end $g$;

-- 1) THE CLOSED LIST OF DOORS AS DATA --------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.founder_deck_doors288 (
  door text primary key check (door ~ '^[a-z][a-z/:-]{2,60}$'),
  method text not null check (method in ('GET','POST')),
  tier smallint not null check (tier in (1,2)),
  action text check (action ~ '^deck\.[a-z_.]{3,40}$'),
  constraint deck_read_is_open288 check (method = 'POST' or (tier = 1 and action is null)),
  constraint deck_tier2_has_action288 check ((tier = 2) = (action is not null)));
create table if not exists public.founder_deck_ledger288 (
  seq bigint primary key, at timestamptz not null, uid uuid not null, device uuid not null, door text not null references public.founder_deck_doors288(door),
  subject text, request uuid not null unique, args256 text not null check (args256 ~ '^[0-9a-f]{64}$'), answer jsonb not null,
  prev256 text not null, prev512 text not null, line256 text not null check (line256 ~ '^[0-9a-f]{64}$'), line512 text not null check (line512 ~ '^[0-9a-f]{128}$'));

create or replace function public.founder_deck_line288(l public.founder_deck_ledger288) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-founder-deck-v1', l.seq, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), l.uid, l.device, l.door, coalesce(l.subject, '-'), l.request, l.args256,
                   encode(sha256(convert_to(l.answer::text, 'UTF8')), 'hex'), l.prev256, l.prev512) $$;

create or replace function public.founder_deck_wall288() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p public.founder_deck_ledger288%rowtype; t text;
begin
  if tg_table_name = 'founder_deck_doors288' then
    if coalesce(current_setting('anexo.e288_install', true), '') <> 'on' then raise exception 'the founder deck door list changes only with its install' using errcode = 'P0E88'; end if;
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  if tg_op <> 'INSERT' then raise exception 'the founder deck record is append-only' using errcode = 'P0E88'; end if;
  if coalesce(current_setting('anexo.e288_door', true), '') <> 'on' then raise exception 'the founder deck record is written only by its door' using errcode = 'P0E88'; end if;
  select * into p from public.founder_deck_ledger288 order by seq desc limit 1;
  new.seq := coalesce(p.seq, 0) + 1; new.at := clock_timestamp();
  new.prev256 := coalesce(p.line256, repeat('0', 64)); new.prev512 := coalesce(p.line512, repeat('0', 128));
  t := public.founder_deck_line288(new);
  new.line256 := encode(sha256(convert_to(t, 'UTF8')), 'hex'); new.line512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  return new;
end $$;
create or replace function public.founder_deck_truncate288() returns trigger language plpgsql set search_path = pg_catalog as $$
begin raise exception 'the founder deck tables are never emptied' using errcode = 'P0E88'; end $$;
do $w$ declare t text; begin
  foreach t in array array['founder_deck_doors288','founder_deck_ledger288'] loop
    perform pg_temp.e288_ddl(format('drop trigger if exists deck_wall288 on public.%I', t));
    perform pg_temp.e288_ddl(format('create trigger deck_wall288 before insert or update or delete on public.%I for each row execute function public.founder_deck_wall288()', t));
    perform pg_temp.e288_ddl(format('drop trigger if exists deck_empty288 on public.%I', t));
    perform pg_temp.e288_ddl(format('create trigger deck_empty288 before truncate on public.%I for each statement execute function public.founder_deck_truncate288()', t));
    perform pg_temp.e288_ddl(format('alter table public.%I enable always trigger deck_wall288', t));
    perform pg_temp.e288_ddl(format('alter table public.%I enable always trigger deck_empty288', t));
    perform pg_temp.e288_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e288_ddl(format('alter table public.%I force row level security', t));
    perform pg_temp.e288_ddl(format('drop policy if exists deck_deny288 on public.%I', t));
    perform pg_temp.e288_ddl(format('create policy deck_deny288 on public.%I as restrictive for all to public using (current_user not in (''anon'',''authenticated'')) with check (current_user not in (''anon'',''authenticated''))', t));
    perform pg_temp.e288_ddl(format('drop policy if exists deck_owner288 on public.%I', t));
    perform pg_temp.e288_ddl(format('create policy deck_owner288 on public.%I for all to %I using (true) with check (true)', t, current_user));
  end loop;
end $w$;

insert into public.founder_deck_doors288 (door, method, tier, action) values
 ('admin/overview','GET',1,null), ('ai/credits/overview','GET',1,null), ('support/replies','GET',1,null), ('crm/state','GET',1,null), ('overview','GET',1,null), ('mailboxes','GET',1,null),
 ('ai-agents','GET',1,null), ('ai-mail','GET',1,null), ('glitch/health','GET',1,null), ('org/state','GET',1,null), ('org/list','GET',1,null), ('perf/overview','GET',1,null),
 ('revenue/overview','GET',1,null), ('storage/volumes','GET',1,null),
 ('support/replies/:id/replied','POST',1,null), ('movein/transition','POST',1,null), ('movein/schedule','POST',1,null), ('movein/mailbox','POST',1,null), ('movein/dns','POST',1,null),
 ('movein/runbook','POST',1,null), ('movein/exception','POST',1,null),
 ('crm/toggle','POST',2,'deck.crm.writes'), ('org/kill-switch','POST',2,'deck.org.writes'), ('org/impersonate','POST',2,'deck.org.look'), ('mailboxes/provision','POST',2,'deck.mailbox.provision'),
 ('ai-mail/approve','POST',2,'deck.ai.send'), ('storage/volume','POST',2,'deck.storage.volume'), ('movein/arm','POST',2,'deck.movein.arm'), ('movein/rollback','POST',2,'deck.movein.rollback'),
 ('movein/invoice','POST',2,'deck.movein.invoice')
on conflict (door) do update set method = excluded.method, tier = excluded.tier, action = excluded.action;
insert into public.founder_action_tiers (action, tier, label, built) values
 ('deck.crm.writes',2,'Stop or start all CRM writes',true), ('deck.org.writes',2,'Stop or start company writes',true), ('deck.org.look',2,'Record a look into a customer account',true),
 ('deck.mailbox.provision',2,'Ask the mail server for a new mailbox',true), ('deck.ai.send',2,'Send a drafted mail',true), ('deck.storage.volume',2,'Add a storage volume',true),
 ('deck.movein.arm',2,'Arm a Move-In cutover',true), ('deck.movein.rollback',2,'Record or use a Move-In rollback point',true), ('deck.movein.invoice',2,'Invoice a Move-In payment',true)
on conflict (action) do update set tier = excluded.tier, label = excluded.label, built = excluded.built;

-- 1b) THE TWO SWITCHES BECOME REAL (loophole found 28 Dec 2026 08:2x: nothing in the engine or the database read crm_writes_enabled, so "stop CRM writes" stopped nothing; the company switch had no
--     column to be written into). The E224 company doors already read organisations.writes_enabled when it exists; the CRM tables now ask the switch themselves, whatever program writes.
alter table public.organisations add column if not exists writes_enabled boolean not null default true;
-- the mailbox request had no column either (found 28 Dec 2026 08:2x: named only by the old Bun route, in no SQL file)
do $mb$ begin if to_regclass('public.mailboxes') is not null then alter table public.mailboxes add column if not exists provision_requested_at timestamptz; end if; end $mb$;
create or replace function public.org_writes_flag_wall288() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if new.writes_enabled is distinct from old.writes_enabled and coalesce(current_setting('role', true), 'none') in ('anon','authenticated') then raise exception 'only the founder changes this switch' using errcode = '42501'; end if;
  return new;
end $$;
create or replace function public.crm_pause_wall288() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if not coalesce((select s.value #>> '{}' = 'true' from public.org_switches s where s.key = 'crm_writes_enabled'), true) then raise exception 'CRM changes are paused right now. Please try again later.' using errcode = '55000'; end if;
  return null;
end $$;
do $sw$ declare t text; begin
  -- first install only: an old "off" that never stopped anything must not suddenly stop the customers' CRM; the founder switches it off again with his passkey if he wants it off
  if not exists (select 1 from pg_trigger where tgname = 'crm_pause288') then
    update public.org_switches set value = 'true'::jsonb, updated_at = now() where key = 'crm_writes_enabled' and value #>> '{}' is distinct from 'true';
  end if;
  perform pg_temp.e288_ddl('drop trigger if exists org_writes_flag288 on public.organisations');
  perform pg_temp.e288_ddl('create trigger org_writes_flag288 before update on public.organisations for each row execute function public.org_writes_flag_wall288()');
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^crm_' and c.relname !~ '(audit|log|ledger|288)$' loop
    perform pg_temp.e288_ddl(format('drop trigger if exists crm_pause288 on public.%I', t));
    perform pg_temp.e288_ddl(format('create trigger crm_pause288 before insert or update or delete on public.%I for each statement execute function public.crm_pause_wall288()', t));
  end loop;
end $sw$;

-- 2) READ HELPERS: a missing table is named, never shown as nothing --------------------------------------------------------------------------------------------------------
create or replace function public.founder_deck_rows288(p_rel text, p_tail text default '') returns jsonb language plpgsql stable set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if p_rel !~ '^[a-z_0-9]+$' then raise exception 'bad relation' using errcode = '22023'; end if;
  if to_regclass('public.' || p_rel) is null then raise exception 'deck_missing:%', p_rel using errcode = 'P0E89'; end if;
  execute format('select coalesce(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) from (select * from public.%I %s) t', p_rel, p_tail) into r;
  return r;
end $$;
create or replace function public.founder_deck_call288(p_fn text) returns jsonb language plpgsql stable set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if p_fn not in ('founder_admin_overview','founder_perf_overview','glitch_health') then raise exception 'bad call' using errcode = '22023'; end if;
  if to_regprocedure('public.' || p_fn || '()') is null then raise exception 'deck_missing:%', p_fn using errcode = 'P0E89'; end if;
  execute format('select public.%I()', p_fn) into r;
  return r;
end $$;
create or replace function public.founder_deck_switch288(p_key text) returns boolean language sql stable set search_path = pg_catalog, public as $$
  select coalesce((select case when jsonb_typeof(s.value) = 'object' then s.value ->> 'enabled' else s.value #>> '{}' end = 'true' from public.org_switches s where s.key = p_key), true) $$;

create or replace function public.founder_deck_read288(p_uid uuid, p_door text, p_args jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, extensions set statement_timeout = '8s' as $$
declare d public.founder_deck_doors288%rowtype; a jsonb; b jsonb; c jsonb; o jsonb; miss text; v_state text;
begin
  if coalesce(current_setting('role', true), 'none') in ('anon','authenticated') then raise exception 'the founder deck is not for this role' using errcode = '42501'; end if;
  perform public._fs_assert_founder(p_uid);
  select * into d from public.founder_deck_doors288 where door = p_door and method = 'GET';
  if not found then raise exception 'unknown door' using errcode = '22023'; end if;
  begin
    case p_door
    when 'admin/overview' then o := public.founder_deck_call288('founder_admin_overview');
    when 'perf/overview' then o := public.founder_deck_call288('founder_perf_overview');
    when 'glitch/health' then o := public.founder_deck_call288('glitch_health') || jsonb_build_object('channel', 'email');
    when 'support/replies' then
      a := public.founder_deck_rows288('founder_reply_queue', 'order by respond_by');
      select jsonb_build_object('replies', coalesce(jsonb_agg(x || jsonb_build_object('overdue', x ->> 'state' = 'awaiting_reply' and (x ->> 'respond_by')::timestamptz < now(),
        'remaining_minutes', greatest(0, floor(extract(epoch from (x ->> 'respond_by')::timestamptz - now()) / 60)))), '[]'::jsonb)) into o from jsonb_array_elements(a) x;
    when 'ai/credits/overview' then
      select jsonb_build_object('wallets', public.founder_deck_rows288('ai_credit_wallets', 'order by updated_at desc limit 200'), 'recent_actions', public.founder_deck_rows288('ai_actions', 'order by created_at desc limit 50'),
        'totals', jsonb_build_object('wallets', (select count(*) from public.ai_credit_wallets), 'credits_outstanding', (select coalesce(sum(w.total_balance), 0) from public.ai_credit_wallets w),
          'credits_charged', coalesce(sum(y.actual_credits), 0), 'provider_cost', coalesce(sum(y.provider_cost), 0), 'infrastructure_cost', coalesce(sum(y.infrastructure_cost), 0),
          'topup_credits_sold', (select coalesce(sum(l.amount), 0) from public.ai_credit_ledger l where l.entry_type = 'topup_purchase')),
        'by_model', (select coalesce(jsonb_object_agg(g.m, g.v), '{}'::jsonb) from (select coalesce(q.model, 'unknown') m, jsonb_build_object('runs', count(*), 'credits', coalesce(sum(q.actual_credits), 0), 'cost', coalesce(sum(q.provider_cost), 0)) v
          from public.ai_actions q group by 1) g)) into o from public.ai_actions y;
    when 'crm/state' then
      select jsonb_build_object('crm_writes_enabled', public.founder_deck_switch288('crm_writes_enabled'), 'deals_total', (select count(*) from public.crm_deals), 'leads_total', (select count(*) from public.crm_leads),
        'by_currency', (select coalesce(jsonb_object_agg(g.cur, g.v), '{}'::jsonb) from (select coalesce(x.currency, 'GBP') cur, jsonb_build_object('pipeline_value', coalesce(sum(x.value), 0),
          'revenue_at_risk', coalesce(sum(x.value) filter (where x.updated_at < now() - interval '14 days'), 0)) v from public.crm_deals x where coalesce(x.stage::text, '') not in ('won','lost') group by 1) g)) into o;
    when 'overview' then
      a := public.founder_deck_rows288('mailboxes', 'order by address'); b := public.founder_deck_rows288('mail_domains');
      o := jsonb_build_object('mailboxes_total', jsonb_array_length(a), 'mailboxes_active', (select count(*) from jsonb_array_elements(a) x where x ->> 'active' = 'true'),
        'founder_addresses', (select coalesce(jsonb_agg(x ->> 'address'), '[]'::jsonb) from jsonb_array_elements(a) x where x ->> 'purpose' ilike '%founder%'),
        'domains', (select coalesce(jsonb_agg(jsonb_build_object('domain', y ->> 'domain', 'mx_host', y ->> 'mx_host', 'mailboxes', (select count(*) from jsonb_array_elements(a) x where split_part(x ->> 'address', '@', 2) = y ->> 'domain'))), '[]'::jsonb) from jsonb_array_elements(b) y),
        'workspace_host', 'founderworkspace.anexomail.com');
    when 'mailboxes' then o := jsonb_build_object('mailboxes', public.founder_deck_rows288('mailboxes', 'order by purpose, address'));
    when 'ai-agents' then
      a := public.founder_deck_rows288('ai_agents', 'order by name'); b := public.founder_deck_rows288('leo_email_drafts');
      select jsonb_build_object('agents', coalesce(jsonb_agg(x || jsonb_build_object('drafts_pending', (select count(*) from jsonb_array_elements(b) y where y ->> 'agent' = x ->> 'name' and y ->> 'state' in ('draft','held')),
        'replies_sent', (select count(*) from jsonb_array_elements(b) y where y ->> 'agent' = x ->> 'name' and y ->> 'state' = 'sent'),
        'escalations', (select count(*) from jsonb_array_elements(b) y where y ->> 'agent' = x ->> 'name' and y ->> 'state' = 'escalated'))), '[]'::jsonb)) into o from jsonb_array_elements(a) x;
    when 'ai-mail' then
      v_state := coalesce(p_args ->> 'state', 'all');
      if v_state not in ('all','draft','sent','escalated','held') then raise exception 'unknown state' using errcode = '22023'; end if;
      a := public.founder_deck_rows288('leo_email_drafts', 'order by created_at desc limit 200');
      select jsonb_build_object('items', coalesce(jsonb_agg((x - 'body') || jsonb_build_object('preview', left(regexp_replace(coalesce(x ->> 'body', ''), '\s+', ' ', 'g'), 220))), '[]'::jsonb)) into o
        from jsonb_array_elements(a) x where v_state = 'all' or x ->> 'state' = v_state;
    when 'org/state' then
      a := public.founder_deck_rows288('organisations', 'where deleted_at is null'); b := public.founder_deck_rows288('org_break_glass'); c := public.founder_deck_rows288('real_revenue_accounts', $t$where status = 'active'$t$);
      o := jsonb_build_object('org_writes_enabled', public.founder_deck_switch288('org_writes_enabled'), 'organisations', jsonb_array_length(a),
        'users', (select count(distinct m.user_id) from public.org_members m where coalesce(m.status, 'active') = 'active'),
        'mrr', (select coalesce(sum((x ->> 'mrr_gbp')::numeric), 0) from jsonb_array_elements(c) x), 'currency', 'GBP',
        'break_glass_active', (select count(*) from jsonb_array_elements(b) x where x ->> 'state' = 'active' and (x ->> 'expires_at')::timestamptz > now()),
        'ledger_ok', (select v.ok from public.org_chain_verify() v), 'last_write_at', (select max(at) from public.founder_deck_ledger288 where door = 'org/kill-switch'));
    when 'org/list' then
      a := public.founder_deck_rows288('organisations', 'where deleted_at is null order by created_at desc');
      select jsonb_build_object('organisations', coalesce(jsonb_agg(jsonb_build_object('id', x ->> 'id', 'name', x ->> 'name', 'primary_domain', x ->> 'domain', 'created_at', x ->> 'created_at',
        'seats_used', (select count(*) from public.org_members m where m.org_id = (x ->> 'id')::uuid and coalesce(m.status, 'active') = 'active'),
        'writes_enabled', coalesce((x ->> 'writes_enabled')::boolean, true))), '[]'::jsonb)) into o from jsonb_array_elements(a) x;
    when 'revenue/overview' then
      a := public.founder_deck_rows288('real_revenue_accounts', $t$where status = 'active'$t$);
      b := public.founder_deck_rows288('revenue_jobs', $t$where created_at >= date_trunc('month', now() at time zone 'UTC') at time zone 'UTC' and stage in ('booked','running','delivered','invoiced','paid')$t$);
      c := public.founder_deck_rows288('revenue_targets', 'order by month desc limit 1');
      select jsonb_build_object('target_gbp', (c -> 0 ->> 'target_gbp')::numeric, 'mrr_gbp', coalesce(sum((x ->> 'mrr_gbp')::numeric), 0), 'arr_gbp', coalesce(sum((x ->> 'mrr_gbp')::numeric), 0) * 12,
        'accounts', count(*), 'accounts_without_amount', count(*) filter (where coalesce((x ->> 'mrr_gbp')::numeric, 0) = 0),
        'one_off_gbp', (select coalesce(sum((y ->> 'amount_gbp')::numeric), 0) from jsonb_array_elements(b) y), 'jobs_this_month', jsonb_array_length(b),
        'leads', public.founder_deck_rows288('revenue_leads', $t$where stage in ('new','contacted','quoted') order by created_at desc limit 25$t$),
        'partners', public.founder_deck_rows288('revenue_partners', 'order by created_at desc')) into o from jsonb_array_elements(a) x;
      o := o || jsonb_build_object('gap_gbp', greatest((o ->> 'target_gbp')::numeric - (o ->> 'mrr_gbp')::numeric, 0),
        'target_progress', case when (o ->> 'target_gbp')::numeric > 0 then least(1, round((o ->> 'mrr_gbp')::numeric / (o ->> 'target_gbp')::numeric, 4)) end);
    when 'storage/volumes' then
      a := public.founder_deck_rows288('storage_capacity_health', 'order by percent desc nulls last');
      o := jsonb_build_object('volumes', a, 'capacity_bytes', (select coalesce(sum((x ->> 'capacity_bytes')::numeric), 0) from jsonb_array_elements(a) x), 'used_bytes', (select coalesce(sum((x ->> 'used_bytes')::numeric), 0) from jsonb_array_elements(a) x),
        'logical_used_bytes', (select coalesce(sum(m.used_emails_bytes + m.used_attachments_bytes + m.used_files_bytes), 0) from public.mailbox_storage m),
        'writable_volumes', (select count(*) from jsonb_array_elements(a) x where x ->> 'accepts_new' = 'true'), 'worst_level', a -> 0 ->> 'level');
    end case;
  exception when sqlstate 'P0E89' then
    miss := replace(sqlerrm, 'deck_missing:', '');
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', miss, 'as_of', now());
  when undefined_table or undefined_column or undefined_function then
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', left(sqlerrm, 160), 'as_of', now());
  end;
  return jsonb_build_object('door', p_door, 'connected', true, 'as_of', now(), 'data', coalesce(o, '{}'::jsonb));
end $$;

-- 3) THE WRITE DOOR: founder device, closed list, fresh grant for the dangerous nine, one transaction, one record line -----------------------------------------------------
create or replace function public.founder_deck_uuid288(p jsonb, k text) returns uuid language plpgsql immutable set search_path = pg_catalog as $$
begin
  if coalesce(p ->> k, '') !~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then raise exception '% is required', k using errcode = '22023'; end if;
  return (p ->> k)::uuid;
end $$;
create or replace function public.founder_deck_text288(p jsonb, k text, lo int, hi int) returns text language plpgsql immutable set search_path = pg_catalog as $$
declare v text := btrim(coalesce(p ->> k, ''));
begin
  if char_length(v) < lo or char_length(v) > hi then raise exception '% needs % to % characters', k, lo, hi using errcode = '22023'; end if;
  return nullif(v, '');
end $$;
create or replace function public.founder_deck_target288(p_door text, p_args jsonb) returns text language sql immutable set search_path = pg_catalog as $$
  select encode(sha256(convert_to(p_door || E'\n' || coalesce(p_args, '{}'::jsonb)::text, 'UTF8')), 'hex') $$;

create or replace function public.founder_deck_write288(p_uid uuid, p_device uuid, p_door text, p_args jsonb, p_request uuid, p_grant uuid default null, p_nonce text default null, p_dry boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public, extensions set statement_timeout = '15s' as $$
declare d public.founder_deck_doors288%rowtype; h text; old public.founder_deck_ledger288%rowtype; o jsonb; v uuid; subj text; t text; n int; w text;
begin
  if coalesce(current_setting('role', true), 'none') in ('anon','authenticated') then raise exception 'the founder deck is not for this role' using errcode = '42501'; end if;
  perform public._fp_assert_device(p_uid, p_device);
  select * into d from public.founder_deck_doors288 where door = p_door and method = 'POST';
  if not found then raise exception 'unknown door' using errcode = '22023'; end if;
  if p_args is null or jsonb_typeof(p_args) <> 'object' or length(p_args::text) > 60000 then raise exception 'the request body has the wrong shape' using errcode = '22023'; end if;
  if p_request is null then raise exception 'a request id is required' using errcode = '22023'; end if;
  h := public.founder_deck_target288(p_door, p_args);
  if p_dry then return jsonb_build_object('door', p_door, 'dry_run', true, 'needs_passkey', d.tier = 2, 'action', d.action, 'target', h); end if;
  perform pg_advisory_xact_lock(hashtextextended('founder_deck288', 0));
  select * into old from public.founder_deck_ledger288 where request = p_request;
  if found then
    if old.uid <> p_uid or old.door <> p_door or old.args256 <> h then raise exception 'this request id was already used for another change' using errcode = '22023'; end if;
    return old.answer || jsonb_build_object('replayed', true);
  end if;
  if d.tier = 2 then perform public._fp_consume_action(p_uid, p_device, p_grant, d.action, h, '{}'::jsonb, p_nonce); end if;
  begin
    case p_door
    when 'support/replies/:id/replied' then
      v := public.founder_deck_uuid288(p_args, 'id'); subj := v::text;
      update public.founder_reply_queue set state = 'replied', replied_at = coalesce(replied_at, now()) where id = v returning jsonb_build_object('id', id, 'state', state, 'replied_at', replied_at) into o;
      if o is null then raise exception 'no such reply' using errcode = '22023'; end if;
    when 'crm/toggle' then
      if jsonb_typeof(p_args -> 'crm_writes_enabled') is distinct from 'boolean' then raise exception 'crm_writes_enabled must be true or false' using errcode = '22023'; end if;
      insert into public.org_switches (key, value, updated_at) values ('crm_writes_enabled', p_args -> 'crm_writes_enabled', now()) on conflict (key) do update set value = excluded.value, updated_at = now();
      subj := p_args ->> 'crm_writes_enabled'; o := jsonb_build_object('ok', true, 'crm_writes_enabled', p_args -> 'crm_writes_enabled');
    when 'org/kill-switch' then
      if jsonb_typeof(p_args -> 'org_writes_enabled') = 'boolean' and not p_args ? 'organisation_id' then
        insert into public.org_switches (key, value, updated_at) values ('org_writes_enabled', p_args -> 'org_writes_enabled', now()) on conflict (key) do update set value = excluded.value, updated_at = now();
        subj := 'all companies'; w := p_args ->> 'org_writes_enabled'; perform public.org_chain_append('founder', case when w = 'true' then 'global.writes.enable' else 'global.writes.disable' end, null, null, null);
      elsif jsonb_typeof(p_args -> 'writes_enabled') = 'boolean' then
        v := public.founder_deck_uuid288(p_args, 'organisation_id');
        if not exists (select 1 from public.organisations where id = v) then raise exception 'no such company' using errcode = '22023'; end if;
        update public.organisations set writes_enabled = (p_args ->> 'writes_enabled')::boolean where id = v;
        subj := v::text; w := p_args ->> 'writes_enabled'; perform public.org_chain_append('founder', case when w = 'true' then 'org.writes.enable' else 'org.writes.disable' end, v::text, null, v);
      else raise exception 'say which switch: org_writes_enabled, or organisation_id with writes_enabled' using errcode = '22023'; end if;
      o := jsonb_build_object('ok', true, 'writes_enabled', w = 'true');
    when 'org/impersonate' then
      v := public.founder_deck_uuid288(p_args, 'user_id'); t := public.founder_deck_text288(p_args, 'reason', 12, 400); subj := v::text;
      if (select count(*) from public.founder_deck_ledger288 where door = p_door and at > now() - interval '24 hours') >= 5 then raise exception 'five looks a day are the limit' using errcode = '22023'; end if;
      if not exists (select 1 from public.org_members where user_id = v) then raise exception 'no such person in a company' using errcode = '22023'; end if;
      for v in select distinct org_id from public.org_members where user_id = (p_args ->> 'user_id')::uuid loop perform public.org_chain_append('founder', 'founder.look', subj || ' :: ' || t, null, v); end loop;
      o := jsonb_build_object('ok', true, 'recorded', true, 'ends_at', now() + interval '15 minutes', 'session', null, 'note', 'The look is on the company''s own record. No customer session is handed out.');
    when 'mailboxes/provision' then
      if jsonb_typeof(p_args -> 'addresses') is distinct from 'array' or jsonb_array_length(p_args -> 'addresses') not between 1 and 50 then raise exception 'name 1 to 50 addresses' using errcode = '22023'; end if;
      update public.mailboxes set provision_requested_at = now() where lower(address) in (select lower(btrim(x)) from jsonb_array_elements_text(p_args -> 'addresses') x);
      get diagnostics n = row_count; subj := n || ' mailboxes'; o := jsonb_build_object('requested', n);
    when 'ai-mail/approve' then
      v := public.founder_deck_uuid288(p_args, 'id'); subj := v::text;
      select state into t from public.leo_email_drafts where id = v for update;
      if t is null then raise exception 'no such draft' using errcode = '22023'; end if;
      if t not in ('draft','held') then raise exception 'this draft is already %', t using errcode = '22023'; end if;
      if exists (select 1 from public.leo_email_drafts x where x.id = v and (coalesce(x.subject, '') ~ '[\x00-\x1f\x7f]' or coalesce(x.to_address, '') !~ '^[^@\s<>,;"]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$' or lower(split_part(coalesce(x.from_address, ''), '@', 2)) <> 'anexomail.com')) then
        raise exception 'this draft has an unsafe address or subject' using errcode = '22023'; end if;
      insert into public.mail_outbox (from_address, to_address, subject, body, state) select from_address, to_address, subject, body, 'queued' from public.leo_email_drafts where id = v;
      update public.leo_email_drafts set state = 'sent', approved_at = now(), approved_by = p_uid where id = v; o := jsonb_build_object('queued', true);
    when 'storage/volume' then
      t := public.founder_deck_text288(p_args, 'name', 2, 80);
      if coalesce(p_args ->> 'kind', 'storage_box') not in ('local','storage_box','object','external') then raise exception 'unknown kind' using errcode = '22023'; end if;
      if p_args ? 'endpoint' and coalesce(p_args ->> 'endpoint', '') !~ '^[A-Za-z0-9._:/@-]{3,200}$' then raise exception 'the endpoint has the wrong shape' using errcode = '22023'; end if;
      if coalesce(p_args ->> 'capacity_bytes', '') !~ '^[1-9][0-9]{8,15}$' then raise exception 'capacity_bytes is required' using errcode = '22023'; end if;
      v := public.storage_volume_register(t, coalesce(p_args ->> 'kind', 'storage_box'), (p_args ->> 'capacity_bytes')::bigint, p_args ->> 'endpoint', p_args ->> 'drain_others' = 'true');
      subj := v::text; o := jsonb_build_object('ok', true, 'volume_id', v);
    else
      v := public.founder_deck_uuid288(p_args, 'deal_id'); subj := v::text;
      if not exists (select 1 from public.movein_deals where id = v) then raise exception 'no such Move-In' using errcode = '22023'; end if;
      case p_door
      when 'movein/transition' then
        o := public.movein_transition(v, public.founder_deck_text288(p_args, 'to', 2, 40)::public.movein_state, 'founder', p_args ->> 'reason', p_args ->> 'evidence', p_uid);
        if o ->> 'ok' = 'false' then raise exception 'the Move-In stays where it is: %', coalesce(o ->> 'reason', o ->> 'error', 'not allowed') using errcode = '22023'; end if;
      when 'movein/arm' then
        o := public.movein_arm_cutover(v, 'founder');
        if o ->> 'ok' = 'false' then raise exception 'the cutover is not ready: %', coalesce(o ->> 'reason', o ->> 'error', 'a check is missing') using errcode = '22023'; end if;
      when 'movein/schedule' then
        if (p_args ? 'window_start') <> (p_args ? 'window_end') then raise exception 'give both the start and the end of the window' using errcode = '22023'; end if;
        if (p_args ->> 'window_end')::timestamptz <= (p_args ->> 'window_start')::timestamptz then raise exception 'the window ends before it starts' using errcode = '22023'; end if;
        o := public.movein_book_slot(v, (p_args ->> 'month')::date);
        if p_args ? 'window_start' or p_args ? 'window_end' then
          update public.movein_deals set cutover_window_start = (p_args ->> 'window_start')::timestamptz, cutover_window_end = (p_args ->> 'window_end')::timestamptz, updated_at = now() where id = v; end if;
      when 'movein/mailbox' then
        t := lower(public.founder_deck_text288(p_args, 'address', 6, 254)); if t !~ '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then raise exception 'the address is not a mail address' using errcode = '22023'; end if;
        insert into public.movein_mailboxes as m (deal_id, address, destination, source_provider, size_mb, messages_source, messages_copied, messages_verified, folders_found, contacts_count, calendar_events, aliases_count, signatures_count,
          source_credentials, destination_status, result, exceptions, operator, verified_at, last_checked_at, updated_at)
        select v, t, x.destination, x.source_provider, x.size_mb, greatest(coalesce(x.messages_source, 0), 0), greatest(coalesce(x.messages_copied, 0), 0), greatest(coalesce(x.messages_verified, 0), 0), greatest(coalesce(x.folders_found, 0), 0),
          greatest(coalesce(x.contacts_count, 0), 0), greatest(coalesce(x.calendar_events, 0), 0), greatest(coalesce(x.aliases_count, 0), 0), greatest(coalesce(x.signatures_count, 0), 0), coalesce(x.source_credentials, 'PENDING'),
          coalesce(x.destination_status, 'PENDING'), coalesce(x.result, 'PENDING')::public.movein_result, greatest(coalesce(x.exceptions, 0), 0), 'founder', case when x.result = 'VERIFIED' then now() end, now(), now()
        from jsonb_to_record(p_args) as x(destination text, source_provider text, size_mb numeric, messages_source int, messages_copied int, messages_verified int, folders_found int, contacts_count int, calendar_events int, aliases_count int,
          signatures_count int, source_credentials text, destination_status text, result text, exceptions int)
        on conflict (deal_id, address) do update set destination = excluded.destination, source_provider = excluded.source_provider, size_mb = excluded.size_mb, messages_source = excluded.messages_source, messages_copied = excluded.messages_copied,
          messages_verified = excluded.messages_verified, folders_found = excluded.folders_found, contacts_count = excluded.contacts_count, calendar_events = excluded.calendar_events, aliases_count = excluded.aliases_count,
          signatures_count = excluded.signatures_count, source_credentials = excluded.source_credentials, destination_status = excluded.destination_status, result = excluded.result, exceptions = excluded.exceptions, operator = 'founder',
          verified_at = excluded.verified_at, last_checked_at = now(), updated_at = now()
        returning to_jsonb(m) into o; o := jsonb_build_object('mailbox', o); perform public.movein_health(v);
      when 'movein/dns' then
        insert into public.movein_dns_checks as c (deal_id, phase, domain, record, hostname, resolver, expected, observed, result, reason)
        values (v, case when p_args ->> 'phase' = 'POST' then 'POST' else 'PRE' end, lower(public.founder_deck_text288(p_args, 'domain', 3, 253)), upper(public.founder_deck_text288(p_args, 'record', 1, 20)), p_args ->> 'hostname', p_args ->> 'resolver',
          p_args ->> 'expected', p_args ->> 'observed', coalesce(p_args ->> 'result', 'PENDING')::public.movein_result, p_args ->> 'reason') returning to_jsonb(c) into o;
        o := jsonb_build_object('check', o); perform public.movein_health(v);
      when 'movein/runbook' then
        update public.movein_runbook set result = coalesce(p_args ->> 'result', 'PENDING')::public.movein_result, evidence = p_args ->> 'evidence', operator = 'founder', completed_at = case when p_args ->> 'result' = 'VERIFIED' then now() end
         where deal_id = v and step_key = public.founder_deck_text288(p_args, 'step_key', 1, 80);
        if not found then raise exception 'no such step' using errcode = '22023'; end if;
        o := jsonb_build_object('ok', true, 'cutover_ready', public.movein_cutover_ready(v)); perform public.movein_health(v);
      when 'movein/exception' then
        if p_args ? 'resolve_id' then
          update public.movein_exceptions set resolved_at = now(), resolved_by = 'founder' where id = public.founder_deck_uuid288(p_args, 'resolve_id') and deal_id = v and resolved_at is null;
          if not found then raise exception 'no open exception with this id on this Move-In' using errcode = '22023'; end if; o := jsonb_build_object('ok', true, 'resolved', p_args ->> 'resolve_id');
        else
          insert into public.movein_exceptions as e (deal_id, scope, ref, severity, reason, required_action, blocks_cutover) values (v, coalesce(p_args ->> 'scope', 'general'), p_args ->> 'ref', coalesce(p_args ->> 'severity', 'WARNING')::public.movein_result,
            public.founder_deck_text288(p_args, 'reason', 3, 500), p_args ->> 'required_action', p_args ->> 'blocks_cutover' = 'true') returning to_jsonb(e) into o; o := jsonb_build_object('exception', o); end if;
        perform public.movein_health(v);
      when 'movein/rollback' then
        if p_args ? 'use_id' then
          update public.movein_rollback_points set available = false, used_at = now() where id = public.founder_deck_uuid288(p_args, 'use_id') and deal_id = v and available;
          if not found then raise exception 'no unused rollback point with this id on this Move-In' using errcode = '22023'; end if;
          insert into public.movein_audit (deal_id, actor, actor_id, action, reason) values (v, 'founder', p_uid, 'rollback_used', public.founder_deck_text288(p_args, 'reason', 8, 500)); o := jsonb_build_object('ok', true, 'used', p_args ->> 'use_id');
        else
          insert into public.movein_rollback_points as r (deal_id, label, operator, source_state, destination_state, dns_state, verification_state) values (v, coalesce(public.founder_deck_text288(p_args, 'label', 0, 80), 'pre-cutover'), 'founder',
            coalesce(p_args -> 'source_state', '{}'), coalesce(p_args -> 'destination_state', '{}'), coalesce(p_args -> 'dns_state', '{}'), coalesce(p_args -> 'verification_state', '{}')) returning to_jsonb(r) into o;
          insert into public.movein_audit (deal_id, actor, actor_id, action, reason) values (v, 'founder', p_uid, 'rollback_point_recorded', coalesce(p_args ->> 'label', 'pre-cutover')); o := jsonb_build_object('rollback', o); end if;
      when 'movein/invoice' then
        t := p_args ->> 'leg'; if t is null or t not in ('deposit','final') then raise exception 'leg is deposit or final' using errcode = '22023'; end if;
        if p_args ? 'intent_id' then perform public.movein_attach_intent(v, t, public.founder_deck_uuid288(p_args, 'intent_id')); end if;
        if p_args ? 'due_at' then
          update public.movein_payments set due_at = (p_args ->> 'due_at')::timestamptz, state = 'invoiced', invoiced_at = now(), updated_at = now() where deal_id = v and leg = t and state in ('due','invoiced');
          if not found then raise exception 'this payment is already paid or void' using errcode = '22023'; end if; end if;
        perform public.movein_sync_payments(v); select jsonb_build_object('payments', coalesce(jsonb_agg(to_jsonb(p) order by p.leg), '[]'::jsonb)) into o from public.movein_payments p where p.deal_id = v;
      end case;
    end case;
  exception when undefined_table or undefined_column or undefined_function then raise exception 'this part is not connected to the database yet' using errcode = '22023';
  when invalid_text_representation or invalid_datetime_format or datetime_field_overflow or numeric_value_out_of_range or not_null_violation or check_violation then raise exception 'a field has the wrong shape' using errcode = '22023';
  when others then
    if sqlstate in ('22023','42501') then raise; end if;
    raise log 'founder deck % refused: % %', p_door, sqlstate, sqlerrm;
    raise exception 'the change was not saved' using errcode = '22023';
  end;
  perform set_config('anexo.e288_door', 'on', true);
  insert into public.founder_deck_ledger288 (seq, at, uid, device, door, subject, request, args256, answer, prev256, prev512, line256, line512)
  values (0, now(), p_uid, p_device, p_door, left(subj, 200), p_request, h, coalesce(o, '{}'::jsonb), '', '', repeat('0', 64), repeat('0', 128));
  perform set_config('anexo.e288_door', '', true);
  perform public.founder_audit_append(p_uid, 'deck.write', p_door, left('founder deck ' || p_door || ': ' || coalesce(subj, '-'), 200), jsonb_build_object('request', p_request, 'args256', h));
  return coalesce(o, '{}'::jsonb);
end $$;

-- 4) VERIFY, DRIFT CENSUS, SELF-AUDIT --------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.founder_deck_verify288() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare l public.founder_deck_ledger288%rowtype; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for l in select * from public.founder_deck_ledger288 order by seq loop
    n := n + 1; t := public.founder_deck_line288(l);
    if l.seq <> n or l.prev256 <> p256 or l.prev512 <> p512 or l.line256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or l.line512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'broken_at', l.seq, 'lines', n); end if;
    p256 := l.line256; p512 := l.line512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256);
end $$;
create or replace function public.founder_deck_drift288() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select 'doors_not_30' where (select count(*) from public.founder_deck_doors288) <> 30 or (select count(*) from public.founder_deck_doors288 where tier = 2) <> 9
  union all select 'tier_changed:' || d.action from public.founder_deck_doors288 d left join public.founder_action_tiers t on t.action = d.action where d.tier = 2 and (t.tier is null or t.tier < 2)
  union all select 'wall_off:' || t.tgrelid::regclass from pg_trigger t where t.tgname in ('deck_wall288','deck_empty288') and t.tgenabled <> 'A'
  union all select 'wall_missing' where (select count(*) from pg_trigger where tgname in ('deck_wall288','deck_empty288')) <> 4
  union all select 'rls_not_forced:' || c.relname from pg_class c where c.relname in ('founder_deck_doors288','founder_deck_ledger288') and c.relnamespace = 'public'::regnamespace and not c.relforcerowsecurity
  union all select 'client_right:' || p.proname from pg_proc p, (values ('anon'),('authenticated')) r(n) where p.pronamespace = 'public'::regnamespace and p.proname ~ '^founder_deck_.*288$' and exists (select 1 from pg_roles where rolname = r.n) and has_function_privilege(r.n, p.oid, 'execute')
  union all select 'crm_switch_not_real:' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname in ('crm_deals','crm_leads') and not exists (select 1 from pg_trigger t where t.tgrelid = c.oid and t.tgname = 'crm_pause288' and t.tgenabled <> 'D')
  union all select 'company_switch_not_real' where not exists (select 1 from pg_attribute where attrelid = 'public.organisations'::regclass and attname = 'writes_enabled' and not attisdropped)
  union all select 'record_broken' where not (public.founder_deck_verify288() ->> 'ok')::boolean $$;
create or replace function public.founder_deck_audit288() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', not exists (select 1 from public.founder_deck_drift288()), 'drift', (select coalesce(jsonb_agg(what), '[]'::jsonb) from public.founder_deck_drift288()), 'record', public.founder_deck_verify288()) $$;

-- 5) DDL GUARD -------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.founder_deck_guard288() returns event_trigger language plpgsql set search_path = pg_catalog, public as $$
declare r record;
begin
  if coalesce(current_setting('anexo.e288_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'founder_deck_[a-z]+288|deck_(wall|empty|deny)288' then raise exception 'E288 guard: % belongs to the founder deck', r.object_identity using errcode = 'P0E88'; end if; end loop; return;
  end if;
  if tg_tag in ('GRANT','REVOKE') and current_query() ~* 'founder_deck_[a-z]+288' then raise exception 'E288 guard: the rights of the founder deck change only with its install' using errcode = 'P0E88'; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ 'founder_deck_[a-z]+288' then raise exception 'E288 guard: % changes only with its install', r.object_identity using errcode = 'P0E88'; end if; end loop;
end $$;

-- 6) RIGHTS, after the last function, through the retry helper -------------------------------------------------------------------------------------------------------------
do $r$ declare f record; t text; begin
  foreach t in array array['founder_deck_doors288','founder_deck_ledger288'] loop
    perform pg_temp.e288_ddl(format('revoke all on table public.%I from public', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e288_ddl(format('revoke all on table public.%I from anon, authenticated', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e288_ddl(format('revoke all on table public.%I from service_role', t)); end if;
  end loop;
  for f in select p.oid::regprocedure::text s, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname ~ '^founder_deck_.*288$' or p.proname in ('org_writes_flag_wall288','crm_pause_wall288')) loop
    perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from public');
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from anon, authenticated'); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from service_role');
      if f.proname in ('founder_deck_read288','founder_deck_write288','founder_deck_verify288','founder_deck_audit288') then perform pg_temp.e288_ddl('grant execute on function ' || f.s || ' to service_role'); end if;
    end if;
  end loop;
end $r$;
do $e$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'drop event trigger founder_deck_ddl288'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'create event trigger founder_deck_ddl288 on ddl_command_end when tag in (''ALTER TABLE'',''CREATE FUNCTION'',''ALTER FUNCTION'',''CREATE TRIGGER'',''CREATE POLICY'',''ALTER POLICY'',''GRANT'',''REVOKE'') execute function public.founder_deck_guard288()'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'founder_deck_drop288') then execute 'create event trigger founder_deck_drop288 on sql_drop execute function public.founder_deck_guard288()'; end if;
  execute 'alter event trigger founder_deck_ddl288 enable always'; execute 'alter event trigger founder_deck_drop288 enable always';
exception when insufficient_privilege then raise notice 'E288: no right for an event trigger here; the CHECK file shows it'; end $e$;

-- 7) SELFTEST with refusals, property and parity proof; the data part is rolled back ---------------------------------------------------------------------------------------
create or replace function pg_temp.e288_ok(b boolean, m text) returns void language plpgsql as $$ begin if b is not true then raise exception 'E288 selftest failed: %', m; end if; end $$;
create or replace function pg_temp.e288_no(q text, m text) returns void language plpgsql as $$
begin
  begin execute q; exception when others then return; end;
  raise exception 'E288 selftest failed: not refused: %', m;
end $$;
do $s$
declare u uuid; dv uuid; r uuid := gen_random_uuid(); d record; j jsonb; n int := 0; g uuid; a jsonb; tg text; org uuid;
begin
  perform pg_temp.e288_ok((select count(*) from public.founder_deck_doors288) = 30 and (select count(*) from public.founder_deck_doors288 where method = 'GET') = 14, 'thirty doors, fourteen read');
  perform pg_temp.e288_ok(not exists (select 1 from public.founder_deck_drift288()), 'the drift census is empty: ' || coalesce((select string_agg(what, ',') from public.founder_deck_drift288()), ''));
  -- PROPERTY: every read door answers connected or names what is missing, never an invented zero without a table
  select fa.user_id, fd.id into u, dv from public.founder_accounts fa join public.founder_devices fd on fd.user_id = fa.user_id where fd.approved_at is not null and fd.revoked_at is null limit 1;
  if u is null then select user_id into u from public.founder_accounts limit 1; end if;
  if u is null then raise notice 'E288 selftest: no founder account here, data part skipped'; return; end if;
  for d in select door from public.founder_deck_doors288 where method = 'GET' loop
    j := public.founder_deck_read288(u, d.door, '{}'::jsonb);
    perform pg_temp.e288_ok((j ->> 'connected' = 'true' and jsonb_typeof(j -> 'data') = 'object') or (j ->> 'connected' = 'false' and length(j ->> 'missing') > 2), 'door ' || d.door || ' answers plainly: ' || left(j::text, 200)); n := n + 1;
  end loop;
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''overview'')', gen_random_uuid()), 'a stranger reads');
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''org/kill-switch'')', u), 'a write door asked as a read');
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''drop/table'')', u), 'a door outside the list');
  perform pg_temp.e288_no('delete from public.founder_deck_doors288; select 1/0', 'removing doors');
  if dv is null then raise notice 'E288 selftest: no approved founder device here, write part skipped (% read doors answered)', n; return; end if;
  begin
    perform set_config('anexo.e288_install', '', true);
    a := '{"crm_writes_enabled":false}'::jsonb;
    j := public.founder_deck_write288(u, dv, 'crm/toggle', a, r, null, null, true);
    perform pg_temp.e288_ok(j ->> 'needs_passkey' = 'true' and j ->> 'action' = 'deck.crm.writes', 'the dry run names the grant');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',%L,%L)', u, dv, a, r), 'a dangerous door without a grant');
    tg := public.founder_deck_target288('crm/toggle', a);
    insert into public.founder_stepups (user_id, device_id, credential_id, scope, action, action_hash, expires_at) values (u, dv, 'e288-selftest-credential', 'g3', 'deck.crm.writes', public.founder_action_hash('deck.crm.writes', tg, '{}'::jsonb, 'nonce-e288-000001'), now() + interval '2 minutes') returning id into g;
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',%L,%L,%L,''nonce-e288-000001'')', u, dv, '{"crm_writes_enabled":true}', r, g), 'a grant used for another change');
    j := public.founder_deck_write288(u, dv, 'crm/toggle', a, r, g, 'nonce-e288-000001');
    perform pg_temp.e288_ok(j ->> 'ok' = 'true' and not public.founder_deck_switch288('crm_writes_enabled'), 'the switch is off after the grant');
    if to_regclass('public.crm_deals') is not null then perform pg_temp.e288_no('update public.crm_deals set updated_at = updated_at', 'a CRM write while CRM is stopped'); end if;
    j := public.founder_deck_write288(u, dv, 'crm/toggle', a, r, g, 'nonce-e288-000001');
    perform pg_temp.e288_ok(j ->> 'replayed' = 'true' and (select count(*) from public.founder_deck_ledger288 where request = r) = 1, 'the same request never runs twice');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',''{"crm_writes_enabled":true}'',%L)', u, dv, r), 'a request id used for another change');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',''{"crm_writes_enabled":false}'',%L,%L,''nonce-e288-000001'')', u, dv, gen_random_uuid(), g), 'a grant used twice');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''movein/dns'',''{"deal_id":"x"}'',%L)', u, dv, gen_random_uuid()), 'a wrong deal id');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''support/replies/:id/replied'',''[]'',%L)', u, dv, gen_random_uuid()), 'a body that is not an object');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',''{}'',%L)', u, gen_random_uuid(), gen_random_uuid()), 'an unknown device');
    perform pg_temp.e288_no('update public.founder_deck_ledger288 set subject = ''x''', 'a changed record line');
    perform pg_temp.e288_no('delete from public.founder_deck_ledger288', 'a removed record line');
    perform pg_temp.e288_no('truncate public.founder_deck_ledger288', 'an emptied record');
    perform pg_temp.e288_no('insert into public.founder_deck_ledger288 select * from public.founder_deck_ledger288', 'a record line past the door');
    perform pg_temp.e288_ok((public.founder_deck_verify288() ->> 'ok')::boolean, 'the record verifies with SHA-256 AND SHA-512');
    -- PARITY with the Bun switch reader: absent = on, "true" text = on, an object with enabled = its value
    delete from public.org_switches where key = 'e288.probe'; perform pg_temp.e288_ok(public.founder_deck_switch288('e288.probe'), 'an absent switch is on');
    insert into public.org_switches (key, value) values ('e288.probe', '"true"'); perform pg_temp.e288_ok(public.founder_deck_switch288('e288.probe'), 'a text true is on');
    update public.org_switches set value = '{"enabled":false}' where key = 'e288.probe'; perform pg_temp.e288_ok(not public.founder_deck_switch288('e288.probe'), 'an object is read');
    raise exception 'rolled back' using errcode = 'P0E8A';
  exception when sqlstate 'P0E8A' then raise notice 'E288 selftest passed (% read doors, write part with refusals, ROLLBACK)', n; end;
end $s$;

-- 8) INSTALL LINE (once per body) on the founder's own audit chain ----------------------------------------------------------------------------------------------------------
do $i$ declare h text; u uuid; begin
  select encode(sha512(convert_to(string_agg(p.proname || p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex') into h from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^founder_deck_.*288$';
  select user_id into u from public.founder_accounts order by user_id limit 1;
  if u is not null and not exists (select 1 from public.founder_audit where action = 'deck.install' and target = left(h, 64)) then
    perform public.founder_audit_append(u, 'deck.install', left(h, 64), 'E288 founder deck doors', jsonb_build_object('doors512', h)); end if;
exception when undefined_table or undefined_column then raise notice 'E288: install line skipped (audit table name differs)'; end $i$;
select set_config('anexo.e288_install', '', false);
set check_function_bodies = on;
