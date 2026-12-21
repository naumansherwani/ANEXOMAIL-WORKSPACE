-- sim-awam-movein.sql (21 Dec 2026, BL-HUB-MOVEIN): TEST HARNESS ONLY, never run on a real database. The awam Move-In objects AD82 reads, COPIED in their live shapes so tests/sim-awam.sh can run AD82 on a scratch database.
-- SCHEMA-FIRST: sql/phase37_movein_ops.sql (enums, movein_deals, movein_capacity, movein_waitlist, movein_dns_checks + movein_dns_proof, movein_exceptions, movein_mailboxes), E251 (movein_stage_map251 and its 22 rows, movein_intake251, source_intent_id, paid_in_full, billing_intents.kind), E253 (movein_stage_ledger253).
-- ADVANCE-RESEARCH: [BL-HUB-MOVEIN] none of its own: it only rebuilds live shapes; the research is in AD82.sql.
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD82-check.sql
-- The two drift functions are the E251 / E253 kinds (same rules) that AD82 proves parity against; they are REVOKEd FROM PUBLIC like the real ones. SELFTEST at the end (rolls back).
do $$
begin
  if not exists (select 1 from pg_type where typname = 'movein_state') then
    create type public.movein_state as enum (
      'LEAD','QUALIFIED','SCOPE_REQUESTED','SCOPE_CONFIRMED','WRITTEN_PLAN_SENT',
      'PLAN_ACCEPTED','DEPOSIT_INVOICED','DEPOSIT_PAID_50','MIGRATION_PREP',
      'PRECHECK_COMPLETE','DATA_COPY','DATA_VERIFIED','CUTOVER_SCHEDULED',
      'CUTOVER_READY','CUTOVER_EXECUTED','POST_CUTOVER_VERIFIED',
      'FINAL_50_INVOICED','FINAL_50_PAID','HANDOVER_COMPLETE','CLOSED',
      'ON_HOLD','CANCELLED'
    );
  end if;
  if not exists (select 1 from pg_type where typname = 'movein_result') then
    create type public.movein_result as enum (
      'PENDING','IN_PROGRESS','VERIFIED','WARNING','BLOCKED','FAILED',
      'RETRY_REQUIRED','CUSTOMER_ACTION_REQUIRED','ROLLBACK_REQUIRED','SKIPPED'
    );
  end if;
end $$;
create table if not exists public.movein_deals (
  id                uuid primary key default gen_random_uuid(),
  reference         text unique,                       -- MOVE-IN-2026-001
  user_id           uuid,                              -- customer (portal access)
  owner_id          uuid,                              -- founder/operator
  company           text not null,
  contact_name      text,
  contact_email     text not null,
  domain            text,
  source_provider   text,                              -- gmail | outlook | zoho | imap | other
  mailbox_count     int  not null default 1,
  band              text,                              -- 1-5 | 6-15 | 16-29 | 30plus
  price_gbp         numeric(12,2) not null default 500,
  deposit_gbp       numeric(12,2),
  final_gbp         numeric(12,2),
  state             public.movein_state not null default 'LEAD',
  scheduled_month   date,                              -- capacity slot month (1st of month)
  cutover_window_start timestamptz,
  cutover_window_end   timestamptz,
  cutover_armed_at  timestamptz,
  cutover_executed_at timestamptz,
  waitlisted        boolean not null default false,
  deposit_intent_id uuid,                              -- Phase 36 billing_intents.id
  final_intent_id   uuid,
  deposit_paid_at   timestamptz,
  final_paid_at     timestamptz,
  health_score      int not null default 0,
  closed_at         timestamptz,
  notes             text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);
alter table public.movein_deals add column if not exists source_intent_id uuid;
alter table public.movein_deals add column if not exists paid_in_full boolean not null default false;
create table if not exists public.movein_capacity (
  month       date primary key,                -- 1st of month
  slots_total int not null default 2,
  notes       text,
  created_at  timestamptz not null default now()
);
create table if not exists public.movein_waitlist (
  id         uuid primary key default gen_random_uuid(),
  deal_id    uuid not null references public.movein_deals(id) on delete cascade,
  month      date not null,
  position   int  not null,
  released_at timestamptz,
  created_at timestamptz not null default now(),
  unique (deal_id, month)
);
create table if not exists public.movein_dns_checks (
  id             uuid primary key default gen_random_uuid(),
  deal_id        uuid not null references public.movein_deals(id) on delete cascade,
  verification_id text not null default encode(gen_random_bytes(8), 'hex'),
  phase          text not null default 'PRE',        -- PRE | POST
  domain         text not null,
  record         text not null,                       -- MX | SPF | DKIM | DMARC
  hostname       text,
  resolver       text,
  expected       text,
  observed       text,
  result         public.movein_result not null default 'PENDING',
  reason         text,
  checked_at     timestamptz not null default now()
);
create or replace view public.movein_dns_proof as
  select deal_id, phase, record,
         (array_agg(result order by checked_at desc))[1]     as result,
         (array_agg(observed order by checked_at desc))[1]   as observed,
         (array_agg(resolver order by checked_at desc))[1]   as resolver,
         (array_agg(verification_id order by checked_at desc))[1] as verification_id,
         max(checked_at) as checked_at
    from public.movein_dns_checks
   group by deal_id, phase, record;
create table if not exists public.movein_exceptions (
  id          uuid primary key default gen_random_uuid(),
  deal_id     uuid not null references public.movein_deals(id) on delete cascade,
  scope       text not null default 'general',       -- mailbox | dns | payment | cutover | general
  ref         text,                                   -- address / record / intent
  severity    public.movein_result not null default 'WARNING',
  reason      text not null,
  required_action text,
  blocks_cutover boolean not null default false,
  resolved_at timestamptz,
  resolved_by text,
  created_at  timestamptz not null default now()
);
create table if not exists public.movein_mailboxes (
  id                 uuid primary key default gen_random_uuid(),
  deal_id            uuid not null references public.movein_deals(id) on delete cascade,
  address            text not null,
  destination        text,
  source_provider    text,
  size_mb            numeric(14,2),
  messages_source    int  not null default 0,
  messages_copied    int  not null default 0,
  messages_verified  int  not null default 0,
  folders_found      int  not null default 0,
  contacts_count     int  not null default 0,
  calendar_events    int  not null default 0,
  aliases_count      int  not null default 0,
  signatures_count   int  not null default 0,
  source_credentials text not null default 'PENDING',   -- PENDING | OK | INVALID
  destination_status text not null default 'PENDING',    -- PENDING | CREATED | READY
  result             public.movein_result not null default 'PENDING',
  exceptions         int not null default 0,
  operator           text,
  verified_at        timestamptz,
  last_checked_at    timestamptz,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (deal_id, address)
);
alter table public.billing_intents add column if not exists kind text;
create table if not exists public.movein_stage_map251 (state public.movein_state primary key, step smallint not null check (step between 0 and 11), title text not null, next_text text not null, waiting_on text not null check (waiting_on in ('anexomail', 'customer', 'nobody')));
alter table public.movein_stage_map251 enable row level security; alter table public.movein_stage_map251 force row level security;
insert into public.movein_stage_map251 (state, step, title, next_text, waiting_on) values
  ('LEAD',                  1, 'Move-In booked',          'We confirm your booking and the planning call by email within one working day.', 'anexomail'),
  ('QUALIFIED',             1, 'Move-In booked and paid', 'We email you a few short questions about your mailboxes and a date window that suits you.', 'anexomail'),
  ('SCOPE_REQUESTED',       2, 'Your details',            'Please answer the short questions about your mailboxes, your old provider and your date window.', 'customer'),
  ('SCOPE_CONFIRMED',       2, 'Details received',        'Our engineers are writing your move plan.', 'anexomail'),
  ('WRITTEN_PLAN_SENT',     3, 'Written plan sent',       'Please read the written plan and accept it, or ask us to change it.', 'customer'),
  ('PLAN_ACCEPTED',         4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('DEPOSIT_INVOICED',      4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('DEPOSIT_PAID_50',       4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('MIGRATION_PREP',        5, 'Preparing',               'We create your mailboxes and check access to your old provider.', 'anexomail'),
  ('PRECHECK_COMPLETE',     5, 'Ready to copy',           'Checks passed. Copying your mail starts next.', 'anexomail'),
  ('DATA_COPY',             6, 'Copying your mail',       'Mail, folders, contacts and calendars are being copied. Your old mailbox keeps working.', 'anexomail'),
  ('DATA_VERIFIED',         7, 'Copy checked',            'Every mailbox was counted and checked. We agree the switch date with you.', 'anexomail'),
  ('CUTOVER_SCHEDULED',     8, 'Switch date set',         'Your switch is booked overnight in the window you chose.', 'anexomail'),
  ('CUTOVER_READY',         8, 'Ready to switch',         'All checks are clear. We switch on the booked night.', 'anexomail'),
  ('CUTOVER_EXECUTED',      9, 'Switched',                'New mail now arrives in ANEXOMAIL. We are checking your domain records.', 'anexomail'),
  ('POST_CUTOVER_VERIFIED', 10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('FINAL_50_INVOICED',     10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('FINAL_50_PAID',         10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('HANDOVER_COMPLETE',     11, 'Handed over',            'Your move is complete. The item-by-item move log is in your account.', 'nobody'),
  ('CLOSED',                11, 'Complete',               'Your move is complete. The item-by-item move log is in your account.', 'nobody'),
  ('ON_HOLD',               0, 'On hold',                 'Your move is paused. We have emailed you what is needed to continue.', 'anexomail'),
  ('CANCELLED',             0, 'Cancelled',               'This move was cancelled. Write to moveyourbusiness at anexomail.com with any question.', 'nobody');

create table if not exists public.movein_intake251 (intent_id uuid primary key, deal_id uuid, outcome text not null);
create table if not exists public.movein_stage_ledger253 (seq bigint primary key, deal_id uuid not null, kind text not null, step integer not null, from_state text, to_state text not null, at timestamptz not null);
alter table public.movein_stage_ledger253 enable row level security; alter table public.movein_stage_ledger253 force row level security;
create or replace function public.movein_m4_drift253() returns table (kind text, ref text, detail text) language sql stable as $f$
  select 'state_without_line', d.id::text, d.state::text from public.movein_deals d
   where exists (select 1 from public.movein_stage_map251 m where m.state = d.state)
     and coalesce((select e.to_state from public.movein_stage_ledger253 e where e.deal_id = d.id order by e.seq desc limit 1), '') <> d.state::text $f$;
create or replace function public.movein_intake_drift251() returns table (kind text, ref uuid, detail text) language sql stable as $f$
  select 'paid_movein_without_deal', b.id, 'paid more than 5 minutes ago, no deal and no review' from public.billing_intents b
   where b.kind = 'movein' and b.state in ('paid', 'entitled') and coalesce(b.paid_at, b.updated_at) < now() - interval '5 minutes'
     and not exists (select 1 from public.movein_intake251 x where x.intent_id = b.id)
     and not exists (select 1 from public.movein_deals d where d.source_intent_id = b.id) $f$;
-- one real old deal with a ledger line, one paid Move-In intent with no deal: so the parity proofs compare non-zero numbers
insert into public.movein_deals (id, company, contact_email, state, updated_at) values ('00000000-0000-4000-8000-0000000000a1', 'sim', 'sim@sim.invalid', 'DATA_VERIFIED', now() - interval '2 days');
insert into public.movein_stage_ledger253 values (1, '00000000-0000-4000-8000-0000000000a1', 'opened', 6, null, 'DATA_COPY', now() - interval '2 days');
insert into public.billing_intents (kind, state, paid_at) values ('movein', 'paid', now() - interval '1 hour');
revoke all on function public.movein_m4_drift253(), public.movein_intake_drift251() from public;
-- SELFTEST (rolls back): the seed rows give both drift kinds a real non-zero answer, and the step map has every state of the enum
do $$ begin
  if (select count(*) from public.movein_stage_map251) <> (select count(*) from pg_enum e join pg_type t on t.oid = e.enumtypid where t.typname = 'movein_state') then raise exception 'harness: the step map does not cover every state'; end if;
  if (select count(*) from public.movein_m4_drift253()) <> 1 or (select count(*) from public.movein_intake_drift251()) <> 1 then raise exception 'harness: the seed rows must give one drift row each'; end if;
  insert into public.movein_deals (company, contact_email, state) values ('harness', 'h@h.invalid', 'LEAD');
  if (select count(*) from public.movein_m4_drift253()) <> 2 then raise exception 'harness: a deal without a ledger line must be drift'; end if;
  raise exception 'harness selftest passed, rolling back' using errcode = 'P0HM1';
exception when sqlstate 'P0HM1' then raise notice 'sim-awam-movein selftest: passed (rows rolled back)';
end $$;
