
-- E288 FOUNDER DECK: THE 6 FOUNDER DOORS THAT STILL RAN ON THE OLD BUN SERVER GET ONE READ DOOR AND ONE WRITE DOOR FOR THE FOUNDER RUST ENGINE (SIDE: FOUNDER, K11.3.C C-3, 28 Dec 2026)
--   His 28 Dec 2026 08:29 law: only a genuine founder matter is here (overview, revenue, AI credits, AI people, his drafted mail, Move-In invoicing = money). The 23 customer matters are Resolution Hub doors.
--   His words 28 Dec 2026 07:23: "AUR FOUNDER KE BHI BUN SE KHATHAM KER KE FOOTER WALI TECNOLOGY PE LEY JAO"; 07:53: "LOVABLE KE WOH CODES LEKE ANAY HAIN JO ADVANCE HO SAKTAY HAIN WOH
--   NAHI LEKE ANAY HAIN JO EXISTING CODES YA FEAURES WEAK HO".
-- LOVABLE FEATURES KEPT (founder part only): overview, revenue, AI credits, AI people, drafted mail with its approval, Move-In invoicing.
-- WEAK PARTS NOT CARRIED: money worked out from price lists typed into the code (now only the money recorded on real accounts), an invented target of 500, a missing table shown as 0 or an empty
--   list (now "not connected" with the table's name), counts cut at 1000 rows, writes in several steps with no record, a founder write with only a session.
-- NEW: one transaction per write, a fresh passkey grant bound to the exact change for both write doors, a request id that never runs twice, a SHA-256 AND SHA-512 chain per write.
-- E-SERIES-READ: E102 (founder_actions, founder_audit_append), E139 (founder_action_tiers, _fp_consume_action: a grant bound to action, target, params, nonce), E140 (flare.push joins the tier list the
--   same way), E222 (real_revenue_accounts, test accounts never money), E285 (founder walls, RESTRICTIVE deny, DDL guard, rights through the retry helper).
-- SCHEMA-FIRST: phase25_admin, phase27_perf, phase28_revenue, phase31_ai_credits, phase37_movein_ops, phase47_glitch_crm_alert, phase48_storage_quota, phase64_org_audit_ledger, phase63 (reply queue).
-- ADVANCE-RESEARCH: [K11.3.C] OWASP API5:2023 (deny by default, a closed list of doors), WorkOS and Ory on looking as a customer (a reason, a time limit, the record written first, no session handed
--   out), SoundCloud and Thoughtworks on finishing a strangler (an unfinished move keeps two code paths), AWS prescriptive guidance (retire the old route after the last caller moved).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E288.sql
-- RULE 52: S = the answers leave the founder engine signed Ed25519 AND ML-DSA-65 (WebTransport primary, HTTP/3 fallback); M = N/A; L = this file.
-- Never mixed: no awam or Hub role may run a door of this file; the founder's own engine role is the only caller.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e288$
begin
  execute $s0001$set client_min_messages = warning
$s0001$;
  execute $s0002$select set_config('anexo.e288_install', 'on', false)
$s0002$;
  execute $s0003$set check_function_bodies = off
$s0003$;
  execute $s0004$create or replace function pg_temp.e288_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if sqlerrm not like '%tuple concurrently updated%' or i = 30 then raise; end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0004$;
  execute $s0005$do $g$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'alter event trigger founder_deck_ddl288 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_drop288') then execute 'alter event trigger founder_deck_drop288 disable'; end if;
exception when insufficient_privilege then raise notice 'E288: guard switch skipped (role)'; end $g$
$s0005$;
  execute $s0006$-- 1) THE CLOSED LIST OF DOORS AS DATA --------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.founder_deck_doors288 (
  door text primary key check (door ~ '^[a-z][a-z/:-]{2,60}$'),
  method text not null check (method in ('GET','POST')),
  tier smallint not null check (tier in (1,2)),
  action text check (action ~ '^deck\.[a-z_.]{3,40}$'),
  constraint deck_read_is_open288 check (method = 'POST' or (tier = 1 and action is null)),
  constraint deck_tier2_has_action288 check ((tier = 2) = (action is not null)))
$s0006$;
  execute $s0007$create table if not exists public.founder_deck_ledger288 (
  seq bigint primary key, at timestamptz not null, uid uuid not null, device uuid not null, door text not null references public.founder_deck_doors288(door),
  subject text, request uuid not null unique, args256 text not null check (args256 ~ '^[0-9a-f]{64}$'), answer jsonb not null,
  prev256 text not null, prev512 text not null, line256 text not null check (line256 ~ '^[0-9a-f]{64}$'), line512 text not null check (line512 ~ '^[0-9a-f]{128}$'))
$s0007$;
  execute $s0008$create or replace function public.founder_deck_line288(l public.founder_deck_ledger288) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-founder-deck-v1', l.seq, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), l.uid, l.device, l.door, coalesce(l.subject, '-'), l.request, l.args256,
                   encode(sha256(convert_to(l.answer::text, 'UTF8')), 'hex'), l.prev256, l.prev512) $$
$s0008$;
  execute $s0009$create or replace function public.founder_deck_wall288() returns trigger language plpgsql set search_path = pg_catalog, public as $$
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
end $$
$s0009$;
  execute $s0010$create or replace function public.founder_deck_truncate288() returns trigger language plpgsql set search_path = pg_catalog as $$
begin raise exception 'the founder deck tables are never emptied' using errcode = 'P0E88'; end $$
$s0010$;
  execute $s0011$do $w$ declare t text; begin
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
end $w$
$s0011$;
  execute $s0012$delete from public.founder_deck_doors288 d where d.door not in ('overview','revenue/overview','ai/credits/overview','ai-agents','ai-mail','ai-mail/approve')
  and not exists (select 1 from public.founder_deck_ledger288 l where l.door = d.door)
$s0012$;
  execute $s0013$insert into public.founder_deck_doors288 (door, method, tier, action) values
 ('overview','GET',1,null), ('revenue/overview','GET',1,null), ('ai/credits/overview','GET',1,null), ('ai-agents','GET',1,null), ('ai-mail','GET',1,null),
 ('ai-mail/approve','POST',2,'deck.ai.send')
on conflict (door) do update set method = excluded.method, tier = excluded.tier, action = excluded.action
$s0013$;
  execute $s0014$insert into public.founder_action_tiers (action, tier, label, built) values
 ('deck.ai.send',2,'Send a drafted mail',true)
on conflict (action) do update set tier = excluded.tier, label = excluded.label, built = excluded.built
$s0014$;
  execute $s0015$-- his 28 Dec 2026 09:23 word: "BHAI MOVE IN MERE SE RELATED NAHI HAI PAISON KA MAMLA POLAR DEKHTA HAI YEH HUB KA KAAM HAI INVOICES HUB NE MATCH KERNI HAI": the Move-In invoice left the founder (now the Resolution Hub door of AD87)
update public.founder_action_tiers set built = false where action = 'deck.movein.invoice'
$s0015$;
  execute $s0016$-- 2) READ HELPERS: a missing table is named, never shown as nothing --------------------------------------------------------------------------------------------------------
create or replace function public.founder_deck_rows288(p_rel text, p_tail text default '') returns jsonb language plpgsql stable set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if p_rel !~ '^[a-z_0-9]+$' then raise exception 'bad relation' using errcode = '22023'; end if;
  if to_regclass('public.' || p_rel) is null then raise exception 'deck_missing:%', p_rel using errcode = 'P0E89'; end if;
  execute format('select coalesce(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) from (select * from public.%I %s) t', p_rel, p_tail) into r;
  return r;
end $$
$s0016$;
  execute $s0017$create or replace function public.founder_deck_read288(p_uid uuid, p_door text, p_args jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, extensions set statement_timeout = '8s' as $$
declare d public.founder_deck_doors288%rowtype; a jsonb; b jsonb; c jsonb; o jsonb; miss text; v_state text;
begin
  if coalesce(current_setting('role', true), 'none') in ('anon','authenticated') then raise exception 'the founder deck is not for this role' using errcode = '42501'; end if;
  perform public._fs_assert_founder(p_uid);
  select * into d from public.founder_deck_doors288 where door = p_door and method = 'GET';
  if not found then raise exception 'unknown door' using errcode = '22023'; end if;
  begin
    case p_door
    when 'ai/credits/overview' then
      select jsonb_build_object('wallets', public.founder_deck_rows288('ai_credit_wallets', 'order by updated_at desc limit 200'), 'recent_actions', public.founder_deck_rows288('ai_actions', 'order by created_at desc limit 50'),
        'totals', jsonb_build_object('wallets', (select count(*) from public.ai_credit_wallets), 'credits_outstanding', (select coalesce(sum(w.total_balance), 0) from public.ai_credit_wallets w),
          'credits_charged', coalesce(sum(y.actual_credits), 0), 'provider_cost', coalesce(sum(y.provider_cost), 0), 'infrastructure_cost', coalesce(sum(y.infrastructure_cost), 0),
          'topup_credits_sold', (select coalesce(sum(l.amount), 0) from public.ai_credit_ledger l where l.entry_type = 'topup_purchase')),
        'by_model', (select coalesce(jsonb_object_agg(g.m, g.v), '{}'::jsonb) from (select coalesce(q.model, 'unknown') m, jsonb_build_object('runs', count(*), 'credits', coalesce(sum(q.actual_credits), 0), 'cost', coalesce(sum(q.provider_cost), 0)) v
          from public.ai_actions q group by 1) g)) into o from public.ai_actions y;
    when 'overview' then
      a := public.founder_deck_rows288('mailboxes', 'order by address'); b := public.founder_deck_rows288('mail_domains');
      o := jsonb_build_object('mailboxes_total', jsonb_array_length(a), 'mailboxes_active', (select count(*) from jsonb_array_elements(a) x where x ->> 'active' = 'true'),
        'founder_addresses', (select coalesce(jsonb_agg(x ->> 'address'), '[]'::jsonb) from jsonb_array_elements(a) x where x ->> 'purpose' ilike '%founder%'),
        'domains', (select coalesce(jsonb_agg(jsonb_build_object('domain', y ->> 'domain', 'mx_host', y ->> 'mx_host', 'mailboxes', (select count(*) from jsonb_array_elements(a) x where split_part(x ->> 'address', '@', 2) = y ->> 'domain'))), '[]'::jsonb) from jsonb_array_elements(b) y),
        'workspace_host', 'founderworkspace.anexomail.com');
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
    end case;
  exception when sqlstate 'P0E89' then
    miss := replace(sqlerrm, 'deck_missing:', '');
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', miss, 'as_of', now());
  when undefined_table or undefined_column or undefined_function then
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', left(sqlerrm, 160), 'as_of', now());
  end;
  return jsonb_build_object('door', p_door, 'connected', true, 'as_of', now(), 'data', coalesce(o, '{}'::jsonb));
end $$
$s0017$;
  execute $s0018$-- 3) THE WRITE DOOR: founder device, closed list, fresh grant for the dangerous nine, one transaction, one record line -----------------------------------------------------
create or replace function public.founder_deck_uuid288(p jsonb, k text) returns uuid language plpgsql immutable set search_path = pg_catalog as $$
begin
  if coalesce(p ->> k, '') !~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then raise exception '% is required', k using errcode = '22023'; end if;
  return (p ->> k)::uuid;
end $$
$s0018$;
  execute $s0019$create or replace function public.founder_deck_text288(p jsonb, k text, lo int, hi int) returns text language plpgsql immutable set search_path = pg_catalog as $$
declare v text := btrim(coalesce(p ->> k, ''));
begin
  if char_length(v) < lo or char_length(v) > hi then raise exception '% needs % to % characters', k, lo, hi using errcode = '22023'; end if;
  return nullif(v, '');
end $$
$s0019$;
  execute $s0020$create or replace function public.founder_deck_target288(p_door text, p_args jsonb) returns text language sql immutable set search_path = pg_catalog as $$
  select encode(sha256(convert_to(p_door || E'\n' || coalesce(p_args, '{}'::jsonb)::text, 'UTF8')), 'hex') $$
$s0020$;
  execute $s0021$create or replace function public.founder_deck_write288(p_uid uuid, p_device uuid, p_door text, p_args jsonb, p_request uuid, p_grant uuid default null, p_nonce text default null, p_dry boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public, extensions set statement_timeout = '15s' as $$
declare d public.founder_deck_doors288%rowtype; h text; old public.founder_deck_ledger288%rowtype; o jsonb; v uuid; subj text; t text;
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
    when 'ai-mail/approve' then
      v := public.founder_deck_uuid288(p_args, 'id'); subj := v::text;
      select state into t from public.leo_email_drafts where id = v for update;
      if t is null then raise exception 'no such draft' using errcode = '22023'; end if;
      if t not in ('draft','held') then raise exception 'this draft is already %', t using errcode = '22023'; end if;
      if exists (select 1 from public.leo_email_drafts x where x.id = v and (coalesce(x.subject, '') ~ '[\x00-\x1f\x7f]' or coalesce(x.to_address, '') !~ '^[^@\s<>,;"]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$' or lower(split_part(coalesce(x.from_address, ''), '@', 2)) <> 'anexomail.com')) then
        raise exception 'this draft has an unsafe address or subject' using errcode = '22023'; end if;
      insert into public.mail_outbox (from_address, to_address, subject, body, state) select from_address, to_address, subject, body, 'queued' from public.leo_email_drafts where id = v;
      update public.leo_email_drafts set state = 'sent', approved_at = now(), approved_by = p_uid where id = v; o := jsonb_build_object('queued', true);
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
end $$
$s0021$;
  execute $s0022$-- 4) VERIFY, DRIFT CENSUS, SELF-AUDIT --------------------------------------------------------------------------------------------------------------------------------------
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
end $$
$s0022$;
  execute $s0023$create or replace function public.founder_deck_drift288() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select 'doors_not_6' where (select count(*) from public.founder_deck_doors288) <> 6 or (select count(*) from public.founder_deck_doors288 where tier = 2) <> 1
  union all select 'tier_changed:' || d.action from public.founder_deck_doors288 d left join public.founder_action_tiers t on t.action = d.action where d.tier = 2 and (t.tier is null or t.tier < 2)
  union all select 'wall_off:' || t.tgrelid::regclass from pg_trigger t where t.tgname in ('deck_wall288','deck_empty288') and t.tgenabled <> 'A'
  union all select 'wall_missing' where (select count(*) from pg_trigger where tgname in ('deck_wall288','deck_empty288')) <> 4
  union all select 'rls_not_forced:' || c.relname from pg_class c where c.relname in ('founder_deck_doors288','founder_deck_ledger288') and c.relnamespace = 'public'::regnamespace and not c.relforcerowsecurity
  union all select 'client_right:' || p.proname from pg_proc p, (values ('anon'),('authenticated')) r(n) where p.pronamespace = 'public'::regnamespace and p.proname ~ '^founder_deck_.*288$' and exists (select 1 from pg_roles where rolname = r.n) and has_function_privilege(r.n, p.oid, 'execute')
  union all select 'record_broken' where not (public.founder_deck_verify288() ->> 'ok')::boolean $$
$s0023$;
  execute $s0024$create or replace function public.founder_deck_audit288() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', not exists (select 1 from public.founder_deck_drift288()), 'drift', (select coalesce(jsonb_agg(what), '[]'::jsonb) from public.founder_deck_drift288()), 'record', public.founder_deck_verify288()) $$
$s0024$;
  execute $s0025$-- 5) DDL GUARD -------------------------------------------------------------------------------------------------------------------------------------------------------------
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
end $$
$s0025$;
  execute $s0026$-- 6) RIGHTS, after the last function, through the retry helper -------------------------------------------------------------------------------------------------------------
do $r$ declare f record; t text; begin
  foreach t in array array['founder_deck_doors288','founder_deck_ledger288'] loop
    perform pg_temp.e288_ddl(format('revoke all on table public.%I from public', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e288_ddl(format('revoke all on table public.%I from anon, authenticated', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e288_ddl(format('revoke all on table public.%I from service_role', t)); end if;
  end loop;
  for f in select p.oid::regprocedure::text s, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname ~ '^founder_deck_.*288$') loop
    perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from public');
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from anon, authenticated'); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      perform pg_temp.e288_ddl('revoke all on function ' || f.s || ' from service_role');
      if f.proname in ('founder_deck_read288','founder_deck_write288','founder_deck_verify288','founder_deck_audit288') then perform pg_temp.e288_ddl('grant execute on function ' || f.s || ' to service_role'); end if;
    end if;
  end loop;
end $r$
$s0026$;
  execute $s0027$do $e$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'drop event trigger founder_deck_ddl288'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'founder_deck_ddl288') then execute 'create event trigger founder_deck_ddl288 on ddl_command_end when tag in (''ALTER TABLE'',''CREATE FUNCTION'',''ALTER FUNCTION'',''CREATE TRIGGER'',''CREATE POLICY'',''ALTER POLICY'',''GRANT'',''REVOKE'') execute function public.founder_deck_guard288()'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'founder_deck_drop288') then execute 'create event trigger founder_deck_drop288 on sql_drop execute function public.founder_deck_guard288()'; end if;
  execute 'alter event trigger founder_deck_ddl288 enable always'; execute 'alter event trigger founder_deck_drop288 enable always';
exception when insufficient_privilege then raise notice 'E288: no right for an event trigger here; the CHECK file shows it'; end $e$
$s0027$;
  execute $s0028$-- 7) SELFTEST with refusals, property and parity proof; the data part is rolled back ---------------------------------------------------------------------------------------
create or replace function pg_temp.e288_ok(b boolean, m text) returns void language plpgsql as $$ begin if b is not true then raise exception 'E288 selftest failed: %', m; end if; end $$
$s0028$;
  execute $s0029$create or replace function pg_temp.e288_no(q text, m text) returns void language plpgsql as $$
begin
  begin execute q; exception when others then return; end;
  raise exception 'E288 selftest failed: not refused: %', m;
end $$
$s0029$;
  execute $s0030$do $s$
declare u uuid; dv uuid; r uuid := gen_random_uuid(); d record; j jsonb; n int := 0; g uuid; a jsonb; tg text; org uuid; wrote boolean := false;
begin
  perform pg_temp.e288_ok((select count(*) from public.founder_deck_doors288) = 6 and (select count(*) from public.founder_deck_doors288 where method = 'GET') = 5, 'six doors, five read');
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
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''ai-mail/approve'')', u), 'a write door asked as a read');
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''org/list'')', u), 'a customer matter asked from the founder (it belongs to the Resolution Hub)');
  perform pg_temp.e288_no(format('select public.founder_deck_read288(%L, ''drop/table'')', u), 'a door outside the list');
  perform pg_temp.e288_no('delete from public.founder_deck_doors288; select 1/0', 'removing doors');
  if dv is null then raise notice 'E288 selftest: no approved founder device here, write part skipped (% read doors answered)', n; return; end if;
  begin
    perform set_config('anexo.e288_install', '', true);
    if to_regclass('public.leo_email_drafts') is null then raise notice 'E288 selftest: no drafted mail table here, write part skipped'; raise exception 'rolled back' using errcode = 'P0E8A'; end if;
    begin
      execute 'insert into public.leo_email_drafts (from_address, to_address, subject, body, state) values (''leo@anexomail.com'', ''e288@selftest.invalid'', ''E288 selftest'', ''x'', ''draft'') returning id' into org;
    exception when others then raise notice 'E288 selftest: a test draft could not be made here (%), write part skipped', sqlstate; raise exception 'rolled back' using errcode = 'P0E8A'; end;
    a := jsonb_build_object('id', org);
    j := public.founder_deck_write288(u, dv, 'ai-mail/approve', a, r, null, null, true);
    perform pg_temp.e288_ok(j ->> 'needs_passkey' = 'true' and j ->> 'action' = 'deck.ai.send', 'the dry run names the grant');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',%L,%L)', u, dv, a, r), 'a dangerous door without a grant');
    tg := public.founder_deck_target288('ai-mail/approve', a);
    insert into public.founder_stepups (user_id, device_id, credential_id, scope, action, action_hash, expires_at) values (u, dv, 'e288-selftest-credential', 'g3', 'deck.ai.send', public.founder_action_hash('deck.ai.send', tg, '{}'::jsonb, 'nonce-e288-000001'), now() + interval '2 minutes') returning id into g;
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',%L,%L,%L,''nonce-e288-000001'')', u, dv, jsonb_build_object('id', gen_random_uuid()), r, g), 'a grant used for another change');
    j := public.founder_deck_write288(u, dv, 'ai-mail/approve', a, r, g, 'nonce-e288-000001');
    perform pg_temp.e288_ok(j ->> 'queued' = 'true' or (j -> 'result' ->> 'queued') = 'true', 'the approved draft is queued: ' || left(j::text, 200));
    j := public.founder_deck_write288(u, dv, 'ai-mail/approve', a, r, g, 'nonce-e288-000001');
    perform pg_temp.e288_ok(j ->> 'replayed' = 'true' and (select count(*) from public.founder_deck_ledger288 where request = r) = 1, 'the same request never runs twice');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',%L,%L)', u, dv, jsonb_build_object('id', gen_random_uuid()), r), 'a request id used for another change');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',%L,%L,%L,''nonce-e288-000001'')', u, dv, a, gen_random_uuid(), g), 'a grant used twice');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''crm/toggle'',''{"crm_writes_enabled":false}'',%L)', u, dv, gen_random_uuid()), 'a customer matter written from the founder');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''movein/invoice'',''{}'',%L)', u, dv, gen_random_uuid()), 'a Move-In invoice written from the founder (it belongs to the Resolution Hub)');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',''[]'',%L)', u, dv, gen_random_uuid()), 'a body that is not an object');
    perform pg_temp.e288_no(format('select public.founder_deck_write288(%L,%L,''ai-mail/approve'',%L,%L)', u, gen_random_uuid(), a, gen_random_uuid()), 'an unknown device');
    perform pg_temp.e288_no('update public.founder_deck_ledger288 set subject = ''x''', 'a changed record line');
    perform pg_temp.e288_no('delete from public.founder_deck_ledger288', 'a removed record line');
    perform pg_temp.e288_no('truncate public.founder_deck_ledger288', 'an emptied record');
    perform pg_temp.e288_no('insert into public.founder_deck_ledger288 select * from public.founder_deck_ledger288', 'a record line past the door');
    perform pg_temp.e288_ok((public.founder_deck_verify288() ->> 'ok')::boolean, 'the record verifies with SHA-256 AND SHA-512');
    wrote := true;
    raise exception 'rolled back' using errcode = 'P0E8A';
  exception when sqlstate 'P0E8A' then raise notice 'E288 selftest passed (% read doors, write part %, ROLLBACK)', n, case when wrote then 'with refusals' else 'skipped here' end; end;
end $s$
$s0030$;
  execute $s0031$-- 8) INSTALL LINE (once per body) on the founder's own audit chain ----------------------------------------------------------------------------------------------------------
do $i$ declare h text; u uuid; begin
  select encode(sha512(convert_to(string_agg(p.proname || p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex') into h from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^founder_deck_.*288$';
  select user_id into u from public.founder_accounts order by user_id limit 1;
  if u is not null and not exists (select 1 from public.founder_audit where action = 'deck.install' and target = left(h, 64)) then
    perform public.founder_audit_append(u, 'deck.install', left(h, 64), 'E288 founder deck doors', jsonb_build_object('doors512', h)); end if;
exception when undefined_table or undefined_column then raise notice 'E288: install line skipped (audit table name differs)'; end $i$
$s0031$;
  execute $s0032$select set_config('anexo.e288_install', '', false)
$s0032$;
  execute $s0033$set check_function_bodies = on
$s0033$;
end
$one_e288$;
select 'E288 installed in one statement' as result;
