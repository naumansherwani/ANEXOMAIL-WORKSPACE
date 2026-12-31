
-- SCHEMA-FIRST: E284 (trust_receipts284, trust_heads284 with their shape rules and walls), E273 (mail_trust_mth273, the RFC 9162 tree)
-- ADVANCE-RESEARCH: [AW-CRM-SCREEN] RFC 9162 section 2.1.1 as E273 and E284 already apply it: every filled head is the true root of the lines before it, so the older checks read real data; no new page was read
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E284.sql
-- SANDBOX ONLY (never run by sql-run.sh, never on his server): fills a throwaway copy with as many signed answers and heads as a live company has.
-- WHY (31 Dec 2026, E293 on his server: "canceling statement due to statement timeout" inside trust_guard284): the sandbox tables were empty, so a guard that
-- worked out every signed head again on each change cost nothing here and minutes there. An install test on empty tables proves nothing about a live database.
-- the limit counts from the start of a statement, so it is lifted before the block; the E-file after it keeps the 20 second limit of the database
set statement_timeout = 0;
do $l$ declare o uuid := gen_random_uuid(); t text; b2 text; b5 text; c text; x text; l2 text; l5 text; p2 text := repeat('0', 64); p5 text := repeat('0', 128);
  sg text := 'v1.' || repeat('a', 16) || '.1798000000.' || repeat('A', 86) || '.' || repeat('A', 4412);
  i text := 'sig1=("@status" "content-digest");created=1798000000;keyid="load";alg="ed25519+ml-dsa-65"';
begin
  if to_regclass('public.trust_heads284') is null or current_database() !~ '^(sbx_|load)' then return; end if;
  perform set_config('statement_timeout', '0', true); perform set_config('anexo.e284_install', 'on', true);
  foreach t in array array['trust_receipts284', 'trust_heads284'] loop execute format('alter table public.%I disable trigger user', t); end loop;
  for g in 1..3000 loop
    b2 := encode(sha256(g::text::bytea), 'hex'); b5 := encode(sha512(g::text::bytea), 'hex'); c := 'sha-512=:' || replace(encode(sha512(g::text::bytea), 'base64'), E'\n', '') || ':';
    x := public.trust_receipt_text284(o, g, 'load-' || lpad(g::text, 16, '0'), 200, i, c, b2, b5, sg, p2, p5);
    l2 := public.trust_h256_284(x); l5 := public.trust_h512_284(x);
    insert into public.trust_receipts284 (org_id, seq, request_id, status, sig_input, content_digest, body256, body512, sig, prev256, prev512, line256, line512)
      values (o, g, 'load-' || lpad(g::text, 16, '0'), 200, i, c, b2, b5, sg, p2, p5, l2, l5);
    p2 := l2; p5 := l5;
    if g % 10 = 0 then
      x := public.mail_trust_mth273(public.trust_leaves284(o, g));
      insert into public.trust_heads284 (org_id, size, root, last512, sig, head_text, head512)
        values (o, g, x, l5, sg, public.trust_head_text284(o, g, x, l5), public.trust_h512_284(public.trust_head_text284(o, g, x, l5)));
    end if;
  end loop;
  -- the walls stand again exactly as they stood
  foreach t in array array['trust_receipts284', 'trust_heads284'] loop
    execute (select format('alter table public.%I ', t) || string_agg(format('enable always trigger %I', tgname), ', ') from pg_trigger where tgrelid = to_regclass('public.' || t) and not tgisinternal);
  end loop;
  -- selftest: the filled heads are true, and a false one is caught, then taken back
  if exists (select 1 from public.trust_drift284() d where d.item like 'a head does not equal%') then raise exception 'sandbox load: a filled head is not true'; end if;
  begin
    alter table public.trust_heads284 disable trigger user;
    update public.trust_heads284 h set root = z.r, head_text = public.trust_head_text284(h.org_id, h.size, z.r, h.last512), head512 = public.trust_h512_284(public.trust_head_text284(h.org_id, h.size, z.r, h.last512))
      from (select repeat('0', 64) r) z where h.org_id = o and h.size = 10;
    if not exists (select 1 from public.trust_drift284() d where d.item like 'a head does not equal%') then raise exception 'sandbox load: a false head was not caught'; end if;
    raise exception 'back' using errcode = 'P0R84';
  exception when sqlstate 'P0R84' then null; end;
end $l$;
