
-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL CONTROL PLANE AD82 (Hub phase BL-HUB-MOVEIN = M5 Managed Move-In card, R4-11), 21 Dec 2026 PKT: the ONE read-only MOVE-IN door of the Control Plane on the awam database.
-- SCHEMA-FIRST: AD21 (cp.lookup, role cp_lookup), AD23 (cp.deliverability: counts-only door, closed signal list, 5 s / 1 s timeouts), AD24 (cp.census, the selftest that tests DELTAS on the live database),
--   the awam Move-In SQL: sql/phase37_movein_ops.sql (movein_deals, movein_capacity, movein_waitlist, movein_exceptions, movein_dns_checks + movein_dns_proof, movein_mailboxes, movein_state / movein_result enums),
--   E251 (movein_stage_map251 = the 11 customer steps and who is waited on; movein_intake251; movein_intake_drift251 kind paid_movein_without_deal; billing_intents.kind 'movein'),
--   E253 (movein_stage_ledger253 = the APPEND-ONLY SHA-256 AND SHA-512 chain of every step change; movein_m4_drift253 kind state_without_line).
-- CARRIED FORWARD: AD23 and AD24 (one SECURITY DEFINER function, fixed search_path, 5 s statement and 1 s lock timeout, EXECUTE only for cp_lookup, REVOKE FROM PUBLIC, delta selftest that rolls back); nothing of them is changed.
-- ADVANCE-RESEARCH: [BL-HUB-MOVEIN] Google Workspace Migrate monitor page (status groups with a count each), Zendesk SLA (the clock pauses while the customer is waited on), Microsoft FastTrack data migration (plan, schedule, migrate, monitor, report),
--   Microsoft Customer Lockbox (looking inside needs the customer's own yes): applied as six counts, the 11 steps split by who is waited on, six months of move slots, a closed "needs a look" list and NO company name, address, mail or money.
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD82-check.sql
-- WHAT IT ADDS (nothing else changes):
--   1. cp.movein_window(p_months int) returns date[]: the first day of p_months UTC months starting with this one; refuses fewer than 1 or more than 12 (check_violation). The answer is AS OF its generated_at.
--   2. cp.movein() returns jsonb, COUNTS ONLY. Role cp_lookup gets EXECUTE on these two functions and nothing else (still no table right).
--      open_moves (every PAID move not handed over, closed or cancelled; an unpaid enquiry is never a move, his 21 Dec 2026 20:06 word), stuck_ours_24h (open, waiting on Anexomail, no step change for 24 hours: the newest line of the APPEND-ONLY E253 chain, else the deal's updated_at),
--      waiting_customer (open, waiting on the customer: the clock is paused), due_this_month (open, booked, this month), slots_left_month, waitlist, handed_over,
--      steps (12 rows, step 0..11 of E251: count, ours, theirs), slots (6 months: booked, total; total = movein_capacity.slots_total or the column default that movein_book_slot uses for a month without a row),
--      look (closed list: open_problems, dns_failing, copy_failed, step_without_receipt, paid_without_move).
--   It NEVER returns a company name, a domain, an address, a reference, a deal id, a person or an amount. The two "must be 0" counts use EXACTLY the definitions of movein_m4_drift253 and movein_intake_drift251 (parity is proven in the selftest).

create schema if not exists cp;
do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$;

create or replace function cp.movein_window(p_months int) returns date[]
language plpgsql stable security definer set search_path = pg_catalog, pg_temp as $f$
declare m0 date := date_trunc('month', now() at time zone 'utc')::date;
begin
  if p_months is null or p_months < 1 or p_months > 12 then
    raise exception 'AD82: the move slot window is 1 to 12 months (asked: %)', p_months using errcode = 'check_violation';
  end if;
  return array(select (m0 + make_interval(months => g))::date from generate_series(0, p_months - 1) g order by g);
end $f$;

create or replace function cp.movein() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare r jsonb; win date[] := cp.movein_window(6); dflt int;
begin
  -- the slots a month without a capacity row gets: the same column default movein_book_slot inserts (never a number written here)
  select (regexp_match(pg_get_expr(d.adbin, d.adrelid), '^\(?([0-9]+)\)?$'))[1]::int into dflt
    from pg_attrdef d join pg_attribute a on a.attrelid = d.adrelid and a.attnum = d.adnum
   where d.adrelid = 'public.movein_capacity'::regclass and a.attname = 'slots_total';
  if dflt is null then raise exception 'AD82: movein_capacity.slots_total has no numeric default' using errcode = 'data_exception'; end if;
  with
  dl as (select d.id, d.state::text as state, d.waitlisted, d.scheduled_month, d.updated_at, m.step, m.waiting_on,
                d.state::text not in ('HANDOVER_COMPLETE', 'CLOSED', 'CANCELLED') as open
           from public.movein_deals d join public.movein_stage_map251 m on m.state = d.state
          -- his 21 Dec 2026 20:06 word: a move counts only when it is PAID (paid in full at checkout, or the deposit leg paid); an unpaid enquiry (LEAD) is never shown as a move
          where (d.paid_in_full or d.deposit_paid_at is not null)),
  la as (select e.deal_id, max(e.at) as at from public.movein_stage_ledger253 e group by e.deal_id),
  op as (select dl.*, coalesce(la.at, dl.updated_at) as moved_at from dl left join la on la.deal_id = dl.id where dl.open),
  st as (select g.step, (select count(*) from dl where dl.step = g.step and dl.state <> 'CANCELLED')::int as cnt,
                (select count(*) from op where op.step = g.step and op.waiting_on = 'anexomail')::int as ours,
                (select count(*) from op where op.step = g.step and op.waiting_on = 'customer')::int as theirs
           from generate_series(0, 11) g(step)),
  sl as (select w.m, coalesce((select c.slots_total from public.movein_capacity c where c.month = w.m), dflt) as total,
                (select count(*) from public.movein_deals d where d.scheduled_month = w.m and d.waitlisted = false and d.state::text <> 'CANCELLED' and (d.paid_in_full or d.deposit_paid_at is not null))::int as booked, w.o
           from unnest(win) with ordinality w(m, o)),
  cnt as (select
      (select count(*) from op)::int as open_moves,
      (select count(*) from op where op.waiting_on = 'anexomail' and op.moved_at < now() - interval '24 hours')::int as stuck_ours_24h,
      (select count(*) from op where op.waiting_on = 'customer')::int as waiting_customer,
      (select count(*) from op where op.waitlisted = false and op.scheduled_month = win[1])::int as due_this_month,
      (select greatest(sl.total - sl.booked, 0) from sl where sl.o = 1)::int as slots_left_month,
      (select count(*) from public.movein_waitlist w join public.movein_deals d on d.id = w.deal_id where w.released_at is null and (d.paid_in_full or d.deposit_paid_at is not null))::int as waitlist,
      (select count(*) from dl where dl.state in ('HANDOVER_COMPLETE', 'CLOSED'))::int as handed_over,
      (select count(*) from public.movein_exceptions e join op on op.id = e.deal_id where e.resolved_at is null)::int as open_problems,
      (select count(distinct p.deal_id) from public.movein_dns_proof p join op on op.id = p.deal_id
        where p.phase = 'POST' and p.result::text in ('FAILED', 'BLOCKED', 'WARNING', 'RETRY_REQUIRED', 'ROLLBACK_REQUIRED'))::int as dns_failing,
      (select count(distinct x.deal_id) from public.movein_mailboxes x join op on op.id = x.deal_id
        where x.result::text in ('FAILED', 'BLOCKED', 'RETRY_REQUIRED', 'ROLLBACK_REQUIRED'))::int as copy_failed,
      -- E253 movein_m4_drift253, kind state_without_line (same rule, word for word)
      (select count(*) from public.movein_deals d
        where exists (select 1 from public.movein_stage_map251 m where m.state = d.state)
          and coalesce((select e.to_state from public.movein_stage_ledger253 e where e.deal_id = d.id order by e.seq desc limit 1), '') <> d.state::text)::int as step_without_receipt,
      -- E251 movein_intake_drift251, kind paid_movein_without_deal (same rule, word for word)
      (select count(*) from public.billing_intents b
        where b.kind = 'movein' and b.state in ('paid', 'entitled') and coalesce(b.paid_at, b.updated_at) < now() - interval '5 minutes'
          and not exists (select 1 from public.movein_intake251 x where x.intent_id = b.id)
          and not exists (select 1 from public.movein_deals d where d.source_intent_id = b.id))::int as paid_without_move)
  select jsonb_build_object(
    'generated_at', to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'open_moves', cnt.open_moves, 'stuck_ours_24h', cnt.stuck_ours_24h, 'waiting_customer', cnt.waiting_customer, 'due_this_month', cnt.due_this_month,
    'slots_left_month', cnt.slots_left_month, 'waitlist', cnt.waitlist, 'handed_over', cnt.handed_over,
    'steps', (select jsonb_agg(jsonb_build_object('step', st.step, 'count', st.cnt, 'ours', st.ours, 'theirs', st.theirs) order by st.step) from st),
    'slots', (select jsonb_agg(jsonb_build_object('month', to_char(sl.m, 'YYYY-MM'), 'booked', sl.booked, 'total', sl.total) order by sl.o) from sl),
    'look', jsonb_build_object('open_problems', cnt.open_problems, 'dns_failing', cnt.dns_failing, 'copy_failed', cnt.copy_failed,
                               'step_without_receipt', cnt.step_without_receipt, 'paid_without_move', cnt.paid_without_move))
  into r from cnt;
  return r;
end $f$;
comment on function cp.movein() is 'AD82 (BL-HUB-MOVEIN, M5): Managed Move-In census, COUNTS ONLY, read-only over the awam Move-In tables, the E251 step map and the append-only E253 chain. SECURITY DEFINER, fixed search_path, 5 s statement and 1 s lock timeout. EXECUTE only for cp_lookup.';
comment on function cp.movein_window(int) is 'AD82: the first day of 1..12 UTC months from this one; anything else is refused.';
revoke all on function cp.movein(), cp.movein_window(int) from public;
grant usage on schema cp to cp_lookup;
grant execute on function cp.movein(), cp.movein_window(int) to cp_lookup;

-- SELFTEST (rolls back; success is the exception P0CM3). It runs on the LIVE database too, so every count is a DELTA of the rows it adds. Needs a superuser installer (replica mode for synthetic rows; the E251 and E253 walls are ENABLE ALWAYS and still run).
create function pg_temp.ad82_ok(c boolean, msg text) returns void language plpgsql as $f$ begin if c is not true then raise exception 'AD82 selftest: %', msg using errcode = 'P0CM1'; end if; end $f$;
do $$
declare c0 jsonb; c1 jsonb; w date[]; m0 date; a uuid; b uuid; h uuid; k uuid; x uuid; u uuid; led boolean;
  s0 int; s1 int; t0 int; t1 int;
begin
  begin set local session_replication_role = replica; exception when insufficient_privilege then raise notice 'AD82 selftest: skipped (needs a superuser installer)'; return; end;
  w := cp.movein_window(6); m0 := w[1];
  perform pg_temp.ad82_ok(array_length(w, 1) = 6 and m0 = date_trunc('month', now() at time zone 'utc')::date and w[2] = (m0 + interval '1 month')::date, 'the window is six UTC months starting with this one');
  begin perform cp.movein_window(0); RAISE EXCEPTION 'no refusal'; exception when check_violation then null; end;
  begin perform cp.movein_window(13); RAISE EXCEPTION 'no refusal'; exception when check_violation then null; end;
  c0 := cp.movein();
  perform pg_temp.ad82_ok(c0 is not null and jsonb_array_length(c0->'steps') = 12 and jsonb_array_length(c0->'slots') = 6, 'twelve step rows (0..11) and six slot months');
  perform pg_temp.ad82_ok((select count(*) from jsonb_object_keys(c0)) = 11 and (select count(*) from jsonb_object_keys(c0->'look')) = 5, 'closed key lists: 11 top keys and 5 look keys');
  -- four synthetic moves: a waiting on the customer (step 2), b waiting on us and old (step 6, booked this month), h on hold (step 0), k handed over (step 11), and one cancelled that is never counted
  insert into public.movein_deals (company, contact_email, state, scheduled_month, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest A', 'ad82-a@selftest.invalid', 'SCOPE_REQUESTED', null, false, now(), true) returning id into a;
  -- an UNPAID enquiry (LEAD, booked this month, on the waiting list, with a problem): it must change NO count (his 21 Dec 20:06 word: an unpaid row on the card is mock)
  insert into public.movein_deals (company, contact_email, state, scheduled_month, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest U', 'ad82-u@selftest.invalid', 'LEAD', m0, false, now() - interval '3 days', false) returning id into u;
  insert into public.movein_deals (company, contact_email, state, scheduled_month, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest B', 'ad82-b@selftest.invalid', 'DATA_COPY', m0, false, now() - interval '3 days', true) returning id into b;
  insert into public.movein_deals (company, contact_email, state, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest H', 'ad82-h@selftest.invalid', 'ON_HOLD', false, now(), true) returning id into h;
  insert into public.movein_deals (company, contact_email, state, scheduled_month, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest K', 'ad82-k@selftest.invalid', 'HANDOVER_COMPLETE', m0, false, now(), true) returning id into k;
  insert into public.movein_deals (company, contact_email, state, scheduled_month, waitlisted, updated_at, paid_in_full)
    values ('AD82 selftest X', 'ad82-x@selftest.invalid', 'CANCELLED', m0, false, now(), true) returning id into x;
  insert into public.movein_waitlist (deal_id, month, position) values (a, (m0 + interval '1 month')::date, 1), (u, (m0 + interval '1 month')::date, 2);
  insert into public.movein_exceptions (deal_id, scope, severity, reason) values (u, 'general', 'BLOCKED', 'AD82 selftest problem on an unpaid enquiry');
  insert into public.movein_exceptions (deal_id, scope, severity, reason) values (b, 'mailbox', 'BLOCKED', 'AD82 selftest problem');
  insert into public.movein_exceptions (deal_id, scope, severity, reason, resolved_at) values (b, 'mailbox', 'WARNING', 'AD82 selftest solved', now());
  insert into public.movein_exceptions (deal_id, scope, severity, reason) values (k, 'general', 'WARNING', 'AD82 selftest on a handed-over move');
  insert into public.movein_dns_checks (deal_id, phase, domain, record, result) values (b, 'POST', 'ad82.invalid', 'MX', 'FAILED'), (b, 'POST', 'ad82.invalid', 'SPF', 'VERIFIED'), (a, 'PRE', 'ad82.invalid', 'MX', 'FAILED');
  insert into public.movein_mailboxes (deal_id, address, result) values (b, 'one@ad82.invalid', 'FAILED'), (b, 'two@ad82.invalid', 'BLOCKED'), (a, 'three@ad82.invalid', 'VERIFIED');
  c1 := cp.movein();
  led := exists (select 1 from public.movein_stage_ledger253 e where e.deal_id = b);
  perform pg_temp.ad82_ok((c1->>'open_moves')::int - (c0->>'open_moves')::int = 3, 'three open moves (customer, ours, on hold); handed over, cancelled and the unpaid enquiry are not open');
  perform pg_temp.ad82_ok((c1->>'waiting_customer')::int - (c0->>'waiting_customer')::int = 1, 'one move waits on the customer');
  perform pg_temp.ad82_ok((c1->>'stuck_ours_24h')::int - (c0->>'stuck_ours_24h')::int = case when led then 0 else 1 end,
    'stuck 24 h follows the newest line of the E253 chain when there is one (written now = not stuck), else the deal''s last change (3 days = stuck)');
  perform pg_temp.ad82_ok((c1->>'due_this_month')::int - (c0->>'due_this_month')::int = 1, 'one open move is booked this month (the handed-over and the cancelled one are not due)');
  perform pg_temp.ad82_ok((c1->>'handed_over')::int - (c0->>'handed_over')::int = 1, 'one move is handed over');
  perform pg_temp.ad82_ok((c1->>'waitlist')::int - (c0->>'waitlist')::int = 1, 'one waiting-list place (the unpaid enquiry''s place is not counted)');
  perform pg_temp.ad82_ok((c1->'slots'->0->>'booked')::int - (c0->'slots'->0->>'booked')::int = 2, 'this month books the open and the handed-over move, never the cancelled one or the unpaid enquiry');
  perform pg_temp.ad82_ok((c1->>'slots_left_month')::int = greatest((c1->'slots'->0->>'total')::int - (c1->'slots'->0->>'booked')::int, 0), 'slots left this month = total minus booked, never below zero');
  perform pg_temp.ad82_ok((c1->'steps'->2->>'theirs')::int - (c0->'steps'->2->>'theirs')::int = 1 and (c1->'steps'->6->>'ours')::int - (c0->'steps'->6->>'ours')::int = 1
    and (c1->'steps'->0->>'count')::int - (c0->'steps'->0->>'count')::int = 1 and (c1->'steps'->11->>'count')::int - (c0->'steps'->11->>'count')::int = 1, 'each move sits on its own step; the cancelled one on none');
  perform pg_temp.ad82_ok((c1->'look'->>'open_problems')::int - (c0->'look'->>'open_problems')::int = 1, 'one open problem: a solved one and one on a handed-over move do not count');
  perform pg_temp.ad82_ok((c1->'look'->>'dns_failing')::int - (c0->'look'->>'dns_failing')::int = 1 and (c1->'look'->>'copy_failed')::int - (c0->'look'->>'copy_failed')::int = 1,
    'one move fails its domain records after the switch (a PRE check does not count) and one fails its copy check (counted once, not per mailbox)');
  select coalesce(sum((e->>'count')::int), 0) into s1 from jsonb_array_elements(c1->'steps') with ordinality q(e, o) where o <= 11;
  select coalesce(sum((e->>'theirs')::int), 0) into t1 from jsonb_array_elements(c1->'steps') e;
  perform pg_temp.ad82_ok(s1 = (c1->>'open_moves')::int and t1 = (c1->>'waiting_customer')::int and (c1->'steps'->11->>'count')::int = (c1->>'handed_over')::int, 'property: steps 0..10 add up to the open moves, theirs adds up to the waiting count, step 11 = handed over');
  if to_regprocedure('public.movein_m4_drift253()') is not null then
    perform pg_temp.ad82_ok((c1->'look'->>'step_without_receipt')::int = (select count(*) from public.movein_m4_drift253() z where z.kind = 'state_without_line'), 'parity with E253: a step change without its signed receipt');
  end if;
  if to_regprocedure('public.movein_intake_drift251()') is not null then
    perform pg_temp.ad82_ok((c1->'look'->>'paid_without_move')::int = (select count(*) from public.movein_intake_drift251() z where z.kind = 'paid_movein_without_deal'), 'parity with E251: a paid move with no move opened');
  end if;
  perform pg_temp.ad82_ok(c1::text !~* '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|@|ad82|selftest|invalid|MOVE-IN-|gbp|price)', 'counts only: no deal id, company, address, domain, reference or money in the answer');
  perform pg_temp.ad82_ok(has_function_privilege('cp_lookup', 'cp.movein()', 'EXECUTE') and has_function_privilege('cp_lookup', 'cp.movein_window(int)', 'EXECUTE')
    and not has_function_privilege('public', 'cp.movein()', 'EXECUTE') and not has_table_privilege('cp_lookup', 'public.movein_deals', 'SELECT'), 'cp_lookup may run the door, PUBLIC may not, cp_lookup has no table right');
  perform pg_temp.ad82_ok((select bool_and(c.relforcerowsecurity) from pg_class c where c.oid in ('public.movein_stage_ledger253'::regclass, 'public.movein_stage_map251'::regclass)), 'the chain and the step map it reads keep FORCE ROW LEVEL SECURITY');
  raise exception 'AD82 selftest passed, rolling back' using errcode = 'P0CM3';
exception when sqlstate 'P0CM3' then raise notice 'AD82 selftest: ALL RULES PASSED (rows rolled back)';
end $$;
