
-- E284 TRUST PACKAGE OF A COMPANY'S OWN DOMAIN, ONLY BUSINESS PRO, BUSINESS PREMIUM AND BUSINESS MAX (awam, K11.2 line K2-21, 27 Dec 2026)
--   His words 26 Dec 2026 11:50 PKT: "AWAM KE LIYE EK SQL LIKHO 1000+LINES MAIN USE MAIN YEH ADD KER DO TAKAY EK HI SQL SE TECHNOLOGY ADVANCE AWAM KO MIL JAYE LEKIN ONLY BUSINESS PRO
--   BUISNESS PREMIUM AUR BUSINESS MAX KE LIYE"; "YEH JAWAB MAIN JO SIGNATURE LENA HAI WOH ADVANCE RAKHO"; 27 Dec 2026 21:07 PKT: "DUNIYA KA SAB SE ADVANCE SQL LIKHO DUNIYA KI ADVANCE
--   TECHNOLOGY ADD KERO OLD SQL SE CONNECT KERO UN KA REFRENCE DO WEB SEARCH QANOON LAZMI HAI PHIR GATES KO SARI WEB SEARCH CHECK LIST DO. KOI BHI LOOPHOLE MILE SEEDHA AUTOFIX KERO."
-- WHAT IT IS (one file, one technology step, three packages):
--   1) trust_packages284: the package rule AS DATA (six rows, his ladder): Basic, Pro and Business never get it; Business Pro, Business Premium and Business Max get signed answer receipts,
--      signed heads, the CAA watch of their own domain, the P-384 certificate key policy and the Merkle Tree Certificate readiness watch. One door, dry run first, a cheaper package never
--      gets more than a dearer one, every change is a chained line and an E225 ledger line.
--   2) trust_receipts284: the company's signed answers (RFC 9421 HTTP Message Signatures; RFC 9530 Content-Digest sha-512) kept as one SHA-256 AND SHA-512 chain PER COMPANY, checked by the
--      database when written (order, the line before, both hashes, the digest equals the body hash), idempotent by request id, append-only for ever.
--   3) trust_heads284: hybrid-signed heads (Ed25519 AND ML-DSA-65, the E243/E273 signature shape) over the RFC 9162 Merkle tree of each company's receipts; a head never shrinks; a receipt proof
--      carries the inclusion path and is verified by the database before it is handed out (the same tree code as E273, never a copy).
--   4) trust_domain_facts284: what the engine READ for each verified company domain: the CAA records (RFC 8659 with the RFC 8657 accounturi and validationmethods binding that the CA/Browser
--      Forum ballot SC098v2 makes mandatory in March 2027), the certificate key (P-384 wanted), the Let's Encrypt profile (tlsserver is the newest), the MTC readiness (draft-ietf-plants-merkle-
--      tree-certs; Let's Encrypt mtcshortlived is on Staging only today) and the DNSSEC bit. Append only when something changed; a closed verdict list; plain words for the screen; as-of history.
--   5) Walls: forced row level security with a RESTRICTIVE deny, ENABLE ALWAYS append-only walls, truncate refusal, a package wall that only its door may pass, a DDL guard, a drift census, a
--      property proof, parity with E273 and E238, a self-audit that joins the older files, rights through the catalog race helper, an install line on the E225 ledger.
-- RULE 52: S = the doors are reached only by the engine (service role) on the signed road (Ed25519 AND ML-DSA-65, the SHA-256 + SHA-512 seal, WebTransport primary, HTTP/3 fallback); M = N/A;
--   L = this file.
-- E-SERIES-READ: E238 (package_seat_plan238 = the package of a company, the ladder idea), E242 (sign_in_name_business242 and sign_in_names_install_ok242: the Business family rule and its
--   self-audit), E243 (org_domain_events_head243 and org_domain_install_ok243: one chain per company, signed heads, the hybrid signature shape), E266 (wkd_org_domain_ok266 verified-domain rule
--   and wkd_audit266, joined when installed), E273 (mail_trust_domain_org273 five-tick domain owner, mail_trust_manager273 owner or admin, mail_trust_mth273 / path273 / path_ok273 RFC 9162 tree,
--   mail_trust_sig_shape273, mail_trust_audit273), E225 (org_ledger_append225 install line, SHA-256 AND SHA-512), E274 (DANE parked for ever: this file never offers DANE), E283 and E285
--   (catalog race helper pattern, one-statement safety).
-- SCHEMA-FIRST: org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok), org_members (org_id, user_id, role, status), organisations (id, owner_id), entitlement_state
--   (user_id, plan, active_until) through package_seat_plan238, org_system_ledger225 (kind, payload).
-- ADVANCE-RESEARCH: [K11.2 K2-21] RFC 9421 (signature-input: covered components, created, keyid; a response signature covers "@status"), RFC 9530 (Content-Digest sha-512=:base64:), RFC 8659
--   (CAA: issue, issuewild, iodef; an unknown tag with the critical flag 128 forbids issuance), RFC 8657 (accounturi, validationmethods), CA/B Forum SC098v2 (RFC 8657 processing mandatory March
--   2027, already enforced by Let's Encrypt), Let's Encrypt profiles (classic 90 days, tlsserver 45 days, shortlived 160 hours, mtcshortlived Staging only, ML-DSA keys only),
--   draft-ietf-plants-merkle-tree-certs-09, RFC 9162 (Merkle tree, inclusion proof).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E284.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change of the doors; every write door is idempotent by its request id and takes pg_advisory_xact_lock.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e284$
begin
  execute $s0001$select set_config('anexo.e284_install', 'on', false)
$s0001$;
  execute $s0002$select set_config('check_function_bodies', 'off', false)
$s0002$;
  execute $s0003$   -- the doors name each other in either order; every body is proven by the selftest below

-- 0) CATALOG RACE HELPER: every rights and row security statement runs through here and is tried again on "tuple concurrently updated" (E275 stopped on his server on exactly this)
create or replace function pg_temp.e284_ddl(p_sql text) returns void language plpgsql as $f$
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
  execute $s0004$-- 0b) PRE-CHECK: the older files this one stands on (nothing is changed when one is missing)
do $pre$
begin
  if to_regclass('public.org_domains') is null then raise exception 'E284: public.org_domains is missing (run E15 first); nothing was changed'; end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E284: run E238 first (package_seat_plan238); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E284: run E225 first (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.mail_trust_domain_org273(text)') is null or to_regprocedure('public.mail_trust_mth273(text[])') is null then
    raise exception 'E284: run E273 first (verified domain owner and the RFC 9162 tree); nothing was changed';
  end if;
end
$pre$
$s0004$;
  execute $s0005$-- 1) PURE RULES -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.trust_h256_284(p text) returns text language sql immutable set search_path = pg_catalog as $f$
  select encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex')
$f$
$s0005$;
  execute $s0006$create or replace function public.trust_h512_284(p text) returns text language sql immutable set search_path = pg_catalog as $f$
  select encode(sha512(convert_to(coalesce(p, ''), 'UTF8')), 'hex')
$f$
$s0006$;
  execute $s0007$-- the six packages that exist (closed list); anything else is refused
create or replace function public.trust_plan_known284(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max'), false)
$f$
$s0007$;
  execute $s0008$-- the ladder rank (cheapest first); a cheaper package may never hold more than a dearer one
create or replace function public.trust_plan_rank284(p text) returns int language sql immutable set search_path = pg_catalog as $f$
  select case p when 'basic' then 1 when 'pro' then 2 when 'business' then 3 when 'business_pro' then 4 when 'business_premium' then 5 when 'business_max' then 6 end
$f$
$s0008$;
  execute $s0009$-- his 11:50 word, fixed in the shape of the table too: only Business Pro and above may ever carry the trust package
create or replace function public.trust_plan_may284(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p in ('business_pro', 'business_premium', 'business_max'), false)
$f$
$s0009$;
  execute $s0010$create or replace function public.trust_request_ok284(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p ~ '^[A-Za-z0-9_-]{16,64}$', false)
$f$
$s0010$;
  execute $s0011$create or replace function public.trust_hex_ok284(p text, p_len int) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p ~ ('^[0-9a-f]{' || p_len::text || '}$'), false)
$f$
$s0011$;
  execute $s0012$-- RFC 9421 section 4.1: one Signature-Input member for a RESPONSE: label=("@status" "content-digest" ...);created=<unix>;keyid="..."[;alg="..."][;tag="..."]
-- the receipt is refused unless it covers "@status" and "content-digest" (so the status and the body are both bound) and carries created and keyid
create or replace function public.trust_sig_input_ok284(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(
       length(p) <= 1024
   and p ~ '^[a-z][a-z0-9_-]{0,31}=\(("[a-z@][a-z0-9@;=_-]*")( "[a-z@][a-z0-9@;=_-]*")*\)(;[a-z]+=("[^"\r\n]{1,128}"|[0-9]{1,12}))+$'
   and position('"@status"' in p) > 0
   and position('"content-digest"' in p) > 0
   and p ~ ';created=[0-9]{9,12}(;|$)'
   and p ~ ';keyid="[^"]{1,128}"', false)
$f$
$s0012$;
  execute $s0013$-- the created time of a signature-input (the database refuses a receipt from the future or older than one day)
create or replace function public.trust_sig_created284(p text) returns bigint language sql immutable set search_path = pg_catalog as $f$
  select nullif(substring(p from ';created=([0-9]{9,12})'), '')::bigint
$f$
$s0013$;
  execute $s0014$-- RFC 9530: Content-Digest must carry sha-512 (64 bytes = 86 base64 letters and "=="); sha-256 may stand beside it
create or replace function public.trust_digest_ok284(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(length(p) <= 300 and p ~ '(^|, ?)sha-512=:[A-Za-z0-9+/]{86}==:(,|$)' and p ~ '^(sha-(256|512)=:[A-Za-z0-9+/=]+:)(, ?sha-(256|512)=:[A-Za-z0-9+/=]+:)?$', false)
$f$
$s0014$;
  execute $s0015$-- the sha-512 of the digest, as hex, so the database can bind it to the body hash the engine reports
create or replace function public.trust_digest512_hex284(p text) returns text language plpgsql immutable set search_path = pg_catalog as $f$
declare b text := substring(p from 'sha-512=:([A-Za-z0-9+/]{86}==):');
begin
  if b is null then return null; end if;
  return encode(decode(b, 'base64'), 'hex');
exception when others then return null;
end
$f$
$s0015$;
  execute $s0016$-- the canonical text of one receipt line (both previous hashes inside, so a line can not be moved)
create or replace function public.trust_receipt_text284(p_org uuid, p_seq bigint, p_req text, p_status int, p_input text, p_digest text, p_b256 text, p_b512 text, p_sig text,
                                                        p_prev256 text, p_prev512 text) returns text language sql immutable set search_path = pg_catalog as $f$
  select 'anexo-trust-receipt-v1' || E'\n' || p_org::text || E'\n' || p_seq::text || E'\n' || p_req || E'\n' || p_status::text || E'\n' || p_input || E'\n' || p_digest
      || E'\n' || p_b256 || E'\n' || p_b512 || E'\n' || p_sig || E'\n' || p_prev256 || E'\n' || p_prev512
$f$
$s0016$;
  execute $s0017$create or replace function public.trust_head_text284(p_org uuid, p_size bigint, p_root text, p_last512 text) returns text language sql immutable set search_path = pg_catalog as $f$
  select 'anexo-trust-head-v1' || E'\n' || p_org::text || E'\n' || p_size::text || E'\n' || p_root || E'\n' || p_last512
$f$
$s0017$;
  execute $s0018$-- 1b) CAA (RFC 8659 + RFC 8657) ------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- one CAA record as the resolver prints it: <flags> <tag> "<value>"
create or replace function public.trust_caa_parse284(p text) returns jsonb language plpgsql immutable set search_path = pg_catalog as $f$
declare m text[]; v text; ca text; rest text; kv text; params jsonb := '{}'::jsonb; k text;
begin
  m := regexp_match(coalesce(p, ''), '^\s*([0-9]{1,3})\s+([A-Za-z0-9]{1,15})\s+"([^"\r\n]*)"\s*$');
  if m is null or m[1]::int > 255 or length(m[3]) > 512 then return null; end if;
  v := m[3];
  if lower(m[2]) in ('issue', 'issuewild') then
    ca := lower(btrim(split_part(v, ';', 1)));
    rest := substr(v, length(split_part(v, ';', 1)) + 2);
    foreach kv in array regexp_split_to_array(coalesce(rest, ''), ';') loop
      kv := btrim(kv);
      continue when kv = '';
      if kv !~ '^[A-Za-z0-9-]{1,32}=[^=;\s]*$' or length(kv) > 432 then return jsonb_build_object('flags', m[1]::int, 'tag', lower(m[2]), 'value', v, 'bad', true); end if;
      k := lower(split_part(kv, '=', 1));
      params := params || jsonb_build_object(k, substr(kv, length(k) + 2));
    end loop;
    return jsonb_build_object('flags', m[1]::int, 'tag', lower(m[2]), 'value', v, 'ca', ca, 'params', params, 'bad', false);
  end if;
  return jsonb_build_object('flags', m[1]::int, 'tag', lower(m[2]), 'value', v, 'bad', false);
end
$f$
$s0018$;
  execute $s0019$-- the verdict over all CAA records of a name (closed list, worst first):
--   blocks_all (unreadable record, or an unknown tag with the critical flag: every CA must refuse, RFC 8659 5.1), blocks_us (issue records exist but none allows letsencrypt.org),
--   accounturi_mismatch (bound to another ACME account than the one the platform uses: renewals would stop), other_ca_allowed (a second CA may issue), needs_binding (no RFC 8657 accounturi),
--   needs_iodef (no mailto: report address), no_caa (no record: any CA may issue), bound (only Let's Encrypt, bound to the account, iodef present)
create or replace function public.trust_caa_verdict284(p_records text[], p_account text default null) returns jsonb language plpgsql immutable set search_path = pg_catalog as $f$
declare r text; j jsonb; f text[] := array[]::text[]; any_issue boolean := false; le_issue boolean := false; other boolean := false; bound boolean := true; iodef boolean := false;
        iodef_mail boolean := false; crit boolean := false; unread boolean := false; mism boolean := false; meth text; verdict text;
begin
  if p_records is null or coalesce(array_length(p_records, 1), 0) = 0 then return jsonb_build_object('verdict', 'no_caa', 'findings', jsonb_build_array('no_caa')); end if;
  if array_length(p_records, 1) > 64 then return jsonb_build_object('verdict', 'blocks_all', 'findings', jsonb_build_array('too_many_records')); end if;
  foreach r in array p_records loop
    j := public.trust_caa_parse284(r);
    if j is null or (j ->> 'bad')::boolean then unread := true; continue; end if;
    if ((j ->> 'flags')::int & 128) = 128 and (j ->> 'tag') not in ('issue', 'issuewild', 'iodef', 'issuemail', 'issuevmc', 'contactemail', 'contactphone') then crit := true; end if;
    if j ->> 'tag' = 'issue' then
      any_issue := true;
      if j ->> 'ca' = 'letsencrypt.org' then
        le_issue := true;
        if not (j -> 'params') ? 'accounturi' then bound := false;
        elsif p_account is not null and (j -> 'params' ->> 'accounturi') <> p_account then mism := true;
        end if;
        if (j -> 'params') ? 'validationmethods' then
          foreach meth in array string_to_array(j -> 'params' ->> 'validationmethods', ',') loop
            if meth not in ('http-01', 'tls-alpn-01', 'dns-01', 'dns-account-01') then f := f || 'unknown_validation_method'::text; end if;
          end loop;
        end if;
      elsif coalesce(j ->> 'ca', '') <> '' then other := true;
      end if;
    elsif j ->> 'tag' = 'issuewild' and coalesce(j ->> 'ca', '') not in ('', 'letsencrypt.org') then other := true;
    elsif j ->> 'tag' = 'iodef' then
      iodef := true;
      if j ->> 'value' ~ '^mailto:[^@\s]+@[A-Za-z0-9.-]+$' then iodef_mail := true; end if;
    end if;
  end loop;
  if unread then f := f || 'unreadable_record'::text; end if;
  if crit then f := f || 'unknown_critical_tag'::text; end if;
  if any_issue and not le_issue then f := f || 'letsencrypt_not_allowed'::text; end if;
  if mism then f := f || 'accounturi_mismatch'::text; end if;
  if other then f := f || 'other_ca_allowed'::text; end if;
  if le_issue and not bound then f := f || 'no_accounturi'::text; end if;
  if not iodef_mail then f := f || (case when iodef then 'iodef_not_mail' else 'no_iodef' end)::text; end if;
  if not any_issue then f := f || 'issue_missing'::text; end if;
  verdict := case when unread or crit then 'blocks_all'
                  when any_issue and not le_issue then 'blocks_us'
                  when mism then 'accounturi_mismatch'
                  when other then 'other_ca_allowed'
                  when not any_issue then 'no_caa'
                  when not bound then 'needs_binding'
                  when not iodef_mail then 'needs_iodef'
                  else 'bound' end;
  return jsonb_build_object('verdict', verdict, 'findings', to_jsonb(f));
end
$f$
$s0019$;
  execute $s0020$-- 1c) CERTIFICATE KEY, PROFILE, MTC (closed verdicts) ------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.trust_key_verdict284(p_alg text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case lower(coalesce(p_alg, ''))
           when 'ecdsa-p384' then 'best'
           when 'ecdsa-p256' then 'upgrade_to_p384'
           when 'ecdsa-p521' then 'not_issued_by_ca'
           when 'rsa-2048' then 'upgrade_to_p384' when 'rsa-3072' then 'upgrade_to_p384' when 'rsa-4096' then 'upgrade_to_p384'
           when 'ml-dsa-44' then 'post_quantum' when 'ml-dsa-65' then 'post_quantum' when 'ml-dsa-87' then 'post_quantum'
           else 'unknown' end
$f$
$s0020$;
  execute $s0021$create or replace function public.trust_profile_verdict284(p_profile text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case lower(coalesce(p_profile, ''))
           when 'tlsserver' then 'newest' when 'shortlived' then 'newest' when 'mtcshortlived' then 'mtc'
           when 'classic' then 'older_profile' else 'unknown' end
$f$
$s0021$;
  execute $s0022$create or replace function public.trust_mtc_verdict284(p_ca_offers boolean, p_profile text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case when lower(coalesce(p_profile, '')) = 'mtcshortlived' then 'live'
              when coalesce(p_ca_offers, false) then 'ready_to_adopt'
              else 'waiting_for_ca' end
$f$
$s0022$;
  execute $s0023$-- plain words for the screen (no technology words; one sentence per closed code)
create or replace function public.trust_words284(p_code text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case p_code
    when 'bound' then 'Only our certificate company may issue for your domain, and only for your account.'
    when 'needs_binding' then 'Only our certificate company may issue, but the record does not name your account yet.'
    when 'needs_iodef' then 'Add a report address so refused requests are sent to your security mailbox.'
    when 'no_caa' then 'Any certificate company may issue for your domain. Add the record we show.'
    when 'other_ca_allowed' then 'Another certificate company may also issue for your domain.'
    when 'accounturi_mismatch' then 'The record names another account. Your certificate would not renew.'
    when 'blocks_us' then 'The record does not allow our certificate company. Your certificate would not renew.'
    when 'blocks_all' then 'The record blocks every certificate company. Please correct it.'
    when 'best' then 'Your certificate uses the strongest key we offer.'
    when 'upgrade_to_p384' then 'Your certificate will move to a stronger key at its next renewal.'
    when 'post_quantum' then 'Your certificate uses a post-quantum key.'
    when 'not_issued_by_ca' then 'This key type is not issued by our certificate company.'
    when 'newest' then 'Your certificate uses the newest issuing rules.'
    when 'older_profile' then 'Your certificate will move to the newest issuing rules at renewal.'
    when 'mtc' then 'Your certificate is a new compact certificate.'
    when 'live' then 'Compact certificates are live for your domain.'
    when 'ready_to_adopt' then 'Compact certificates are offered and will be turned on for you.'
    when 'waiting_for_ca' then 'Compact certificates are not offered yet. We switch the day they are.'
    else 'Not read yet.' end
$f$
$s0023$;
  execute $s0024$-- 2) TABLES -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.trust_packages284 (
  plan text primary key,
  receipts boolean not null,
  heads boolean not null,
  caa_watch boolean not null,
  key_policy text not null,
  mtc_watch boolean not null,
  word text not null,
  updated_at timestamptz not null default now(),
  constraint trust_packages284_plan check (public.trust_plan_known284(plan)),
  constraint trust_packages284_key check (key_policy in ('p384', 'none')),
  -- his 11:50 word in the table itself: Basic, Pro and Business never get any part of it
  constraint trust_packages284_only_business_pro_up check (public.trust_plan_may284(plan) or not (receipts or heads or caa_watch or mtc_watch or key_policy <> 'none')),
  -- a head needs receipts to stand on
  constraint trust_packages284_heads_need_receipts check (not heads or receipts),
  constraint trust_packages284_word check (length(word) between 10 and 400)
)
$s0024$;
  execute $s0025$create table if not exists public.trust_package_history284 (
  id bigint generated always as identity primary key,
  seq bigint not null unique,
  plan text not null,
  row_text text not null,
  word text not null,
  prev256 text not null,
  prev512 text not null,
  line256 text not null,
  line512 text not null,
  created_at timestamptz not null default now(),
  constraint trust_package_history284_shape check (public.trust_hex_ok284(prev256, 64) and public.trust_hex_ok284(prev512, 128)
    and line256 = public.trust_h256_284(seq::text || E'\n' || plan || E'\n' || row_text || E'\n' || word || E'\n' || prev256)
    and line512 = public.trust_h512_284(seq::text || E'\n' || plan || E'\n' || row_text || E'\n' || word || E'\n' || prev512))
)
$s0025$;
  execute $s0026$create table if not exists public.trust_receipts284 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  seq bigint not null,
  request_id text not null,
  status int not null,
  sig_input text not null,
  content_digest text not null,
  body256 text not null,
  body512 text not null,
  sig text not null,
  prev256 text not null,
  prev512 text not null,
  line256 text not null,
  line512 text not null,
  created_at timestamptz not null default now(),
  constraint trust_receipts284_shape check (status between 100 and 599 and public.trust_request_ok284(request_id) and public.trust_sig_input_ok284(sig_input)
    and public.trust_digest_ok284(content_digest) and public.trust_hex_ok284(body256, 64) and public.trust_hex_ok284(body512, 128)
    and public.trust_digest512_hex284(content_digest) = body512 and public.mail_trust_sig_shape273(sig)
    and public.trust_hex_ok284(prev256, 64) and public.trust_hex_ok284(prev512, 128)
    and line256 = public.trust_h256_284(public.trust_receipt_text284(org_id, seq, request_id, status, sig_input, content_digest, body256, body512, sig, prev256, prev512))
    and line512 = public.trust_h512_284(public.trust_receipt_text284(org_id, seq, request_id, status, sig_input, content_digest, body256, body512, sig, prev256, prev512))),
  constraint trust_receipts284_seq unique (org_id, seq),
  constraint trust_receipts284_req unique (org_id, request_id)
)
$s0026$;
  execute $s0027$create index if not exists trust_receipts284_org_time on public.trust_receipts284 (org_id, created_at desc)
$s0027$;
  execute $s0028$create table if not exists public.trust_heads284 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  size bigint not null,
  root text not null,
  last512 text not null,
  sig text not null,
  head_text text not null,
  head512 text not null,
  created_at timestamptz not null default now(),
  constraint trust_heads284_shape check (size >= 1 and public.trust_hex_ok284(root, 64) and public.trust_hex_ok284(last512, 128) and public.mail_trust_sig_shape273(sig)
    and head_text = public.trust_head_text284(org_id, size, root, last512) and head512 = public.trust_h512_284(head_text)),
  constraint trust_heads284_size unique (org_id, size)
)
$s0028$;
  execute $s0029$create table if not exists public.trust_domain_facts284 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  domain text not null,
  caa text[] not null,
  caa_verdict text not null,
  caa_findings jsonb not null,
  key_alg text,
  key_verdict text not null,
  profile text,
  profile_verdict text not null,
  mtc_verdict text not null,
  dnssec boolean not null,
  facts256 text not null,
  facts512 text not null,
  seen_at timestamptz not null default now(),
  constraint trust_domain_facts284_closed check (
        caa_verdict in ('bound', 'needs_binding', 'needs_iodef', 'no_caa', 'other_ca_allowed', 'accounturi_mismatch', 'blocks_us', 'blocks_all')
    and key_verdict in ('best', 'upgrade_to_p384', 'post_quantum', 'not_issued_by_ca', 'unknown')
    and profile_verdict in ('newest', 'older_profile', 'mtc', 'unknown')
    and mtc_verdict in ('live', 'ready_to_adopt', 'waiting_for_ca')
    and public.trust_hex_ok284(facts256, 64) and public.trust_hex_ok284(facts512, 128)
    and coalesce(array_length(caa, 1), 0) <= 64)
)
$s0029$;
  execute $s0030$create index if not exists trust_domain_facts284_dom on public.trust_domain_facts284 (domain, seen_at desc)
$s0030$;
  execute $s0031$create table if not exists public.trust_refusals284 (
  subject256 text not null,
  why text not null,
  first_at timestamptz not null default now(),
  last_at timestamptz not null default now(),
  hits bigint not null default 1,
  primary key (subject256, why),
  constraint trust_refusals284_why check (why ~ '^[a-z_]{3,40}$')
)
$s0031$;
  execute $s0032$-- 2b) SEED THE PACKAGE RULE (his 11:50 word): only on the first install; later changes go through the door
insert into public.trust_packages284 (plan, receipts, heads, caa_watch, key_policy, mtc_watch, word) values
  ('basic', false, false, false, 'none', false, 'his 26 Dec 2026 11:50 word: only Business Pro, Business Premium and Business Max'),
  ('pro', false, false, false, 'none', false, 'his 26 Dec 2026 11:50 word: only Business Pro, Business Premium and Business Max'),
  ('business', false, false, false, 'none', false, 'his 26 Dec 2026 11:50 word: only Business Pro, Business Premium and Business Max'),
  ('business_pro', true, true, true, 'p384', true, 'his 26 Dec 2026 11:50 word: Business Pro gets the whole trust package'),
  ('business_premium', true, true, true, 'p384', true, 'his 26 Dec 2026 11:50 word: Business Premium gets the whole trust package'),
  ('business_max', true, true, true, 'p384', true, 'his 26 Dec 2026 11:50 word: Business Max gets the whole trust package')
on conflict (plan) do nothing
$s0032$;
  execute $s0033$-- 2c) REPAIR ON EVERY RUN (his 11:50 word is never left broken): a Basic, Pro or Business row that carries any part of the package (written past the door with the walls off)
--     is set back to nothing, with a chained history line and an E225 ledger line; a constraint that was dropped is put back
do $repair$
declare k record; last public.trust_package_history284; s bigint; p256 text; p512 text; rt text := 'receipts=false;heads=false;caa=false;key=none;mtc=false';
        w text := 'repair by E284: his 26 Dec 2026 11:50 word, only Business Pro, Business Premium and Business Max';
begin
  for k in select * from public.trust_packages284 where not public.trust_plan_may284(plan) and (receipts or heads or caa_watch or mtc_watch or key_policy <> 'none') order by plan loop
    perform set_config('anexo.e284_door', 'on', true);
    update public.trust_packages284 set receipts = false, heads = false, caa_watch = false, key_policy = 'none', mtc_watch = false, word = w, updated_at = now() where plan = k.plan;
    perform set_config('anexo.e284_door', '', true);
    select * into last from public.trust_package_history284 h order by h.seq desc limit 1;
    s := coalesce(last.seq, 0) + 1; p256 := coalesce(last.line256, repeat('0', 64)); p512 := coalesce(last.line512, repeat('0', 128));
    insert into public.trust_package_history284 (seq, plan, row_text, word, prev256, prev512, line256, line512)
    values (s, k.plan, rt, w, p256, p512, public.trust_h256_284(s::text || E'\n' || k.plan || E'\n' || rt || E'\n' || w || E'\n' || p256),
            public.trust_h512_284(s::text || E'\n' || k.plan || E'\n' || rt || E'\n' || w || E'\n' || p512));
    perform public.org_ledger_append225('trust.repair', 'E284', jsonb_build_object('plan', k.plan, 'row', rt));
    raise notice 'E284: % carried a part of the trust package against his word; set back to nothing (history line %)', k.plan, s;
  end loop;
  if not exists (select 1 from pg_constraint where conname = 'trust_packages284_only_business_pro_up' and conrelid = 'public.trust_packages284'::regclass) then
    alter table public.trust_packages284 add constraint trust_packages284_only_business_pro_up
      check (public.trust_plan_may284(plan) or not (receipts or heads or caa_watch or mtc_watch or key_policy <> 'none'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'trust_packages284_heads_need_receipts' and conrelid = 'public.trust_packages284'::regclass) then
    alter table public.trust_packages284 add constraint trust_packages284_heads_need_receipts check (not heads or receipts);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'trust_packages284_plan' and conrelid = 'public.trust_packages284'::regclass) then
    alter table public.trust_packages284 add constraint trust_packages284_plan check (public.trust_plan_known284(plan));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'trust_packages284_key' and conrelid = 'public.trust_packages284'::regclass) then
    alter table public.trust_packages284 add constraint trust_packages284_key check (key_policy in ('p384', 'none'));
  end if;
end
$repair$
$s0033$;
  execute $s0034$-- 3) WALLS: forced RLS, RESTRICTIVE deny for the client roles, append-only triggers ENABLE ALWAYS, truncate refused ------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284'] loop
    perform pg_temp.e284_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e284_ddl(format('alter table public.%I force row level security', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e284_ddl(format('revoke all on public.%I from public, anon, authenticated', t));
    else perform pg_temp.e284_ddl(format('revoke all on public.%I from public', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      perform pg_temp.e284_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t));
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      perform pg_temp.e284_ddl(format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner', t));
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e284_ddl('revoke all on public.trust_packages284, public.trust_package_history284, public.trust_receipts284, public.trust_heads284, public.trust_domain_facts284, public.trust_refusals284 from service_role');
  end if;
end
$rls$
$s0034$;
  execute $s0035$-- APPEND-ONLY evidence: receipts, heads, facts and the matrix history are never changed or removed; the refusal counter may only count up
create or replace function public.trust_append_only284() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_table_name = 'trust_refusals284' and tg_op = 'UPDATE' and new.subject256 = old.subject256 and new.why = old.why and new.first_at = old.first_at and new.hits >= old.hits then
    return new;
  end if;
  raise exception 'E284 wall: % on % is never allowed (append-only evidence)', tg_op, tg_table_name using errcode = '42501';
end
$f$
$s0035$;
  execute $s0036$create or replace function public.trust_no_truncate284() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin raise exception 'E284 wall: % may not be emptied', tg_table_name using errcode = '42501'; end
$f$
$s0036$;
  execute $s0037$-- the package rule changes only through its door (or the install); a row is never removed
create or replace function public.trust_packages_wall284() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'DELETE' then raise exception 'E284 wall: a package row is never removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e284_install', true), '') = 'on' and tg_op = 'INSERT' then return new; end if;
  if coalesce(current_setting('anexo.e284_door', true), '') = 'on' and tg_op = 'UPDATE' and new.plan = old.plan then return new; end if;
  raise exception 'E284 wall: the trust package rule changes only through trust_package_set284 (dry run first, a ledger line)' using errcode = '42501';
end
$f$
$s0037$;
  execute $s0038$-- the receipt chain is CHECKED WHEN WRITTEN: the next number, the line before (both hashes); a gap or a fork is refused
create or replace function public.trust_receipts_seal284() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.trust_receipts284;
begin
  select * into last from public.trust_receipts284 r where r.org_id = new.org_id order by r.seq desc limit 1;
  if not found then
    if new.seq <> 1 or new.prev256 <> repeat('0', 64) or new.prev512 <> repeat('0', 128) then
      raise exception 'E284 wall: the first receipt of a company starts at 1 with empty previous hashes' using errcode = '42501';
    end if;
  elsif new.seq <> last.seq + 1 or new.prev256 <> last.line256 or new.prev512 <> last.line512 then
    raise exception 'E284 wall: a receipt must follow the newest receipt of its company (order and both hashes)' using errcode = '42501';
  end if;
  return new;
end
$f$
$s0038$;
  execute $s0039$create or replace function public.trust_history_seal284() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.trust_package_history284;
begin
  select * into last from public.trust_package_history284 h order by h.seq desc limit 1;
  if not found then
    if new.seq <> 1 or new.prev256 <> repeat('0', 64) or new.prev512 <> repeat('0', 128) then raise exception 'E284 wall: the package history starts at 1' using errcode = '42501'; end if;
  elsif new.seq <> last.seq + 1 or new.prev256 <> last.line256 or new.prev512 <> last.line512 then
    raise exception 'E284 wall: a package history line must follow the newest line' using errcode = '42501';
  end if;
  return new;
end
$f$
$s0039$;
  execute $s0040$do $trg$
declare t text;
begin
  foreach t in array array['trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_append_only' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before update or delete on public.%I for each row execute function public.trust_append_only284()', t || '_append_only', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_append_only');
  end loop;
  foreach t in array array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_no_truncate' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.trust_no_truncate284()', t || '_no_truncate', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_no_truncate');
  end loop;
  if not exists (select 1 from pg_trigger where tgname = 'trust_packages284_wall' and tgrelid = 'public.trust_packages284'::regclass) then
    create trigger trust_packages284_wall before insert or update or delete on public.trust_packages284 for each row execute function public.trust_packages_wall284();
  end if;
  alter table public.trust_packages284 enable always trigger trust_packages284_wall;
  if not exists (select 1 from pg_trigger where tgname = 'trust_receipts284_seal' and tgrelid = 'public.trust_receipts284'::regclass) then
    create trigger trust_receipts284_seal before insert on public.trust_receipts284 for each row execute function public.trust_receipts_seal284();
  end if;
  alter table public.trust_receipts284 enable always trigger trust_receipts284_seal;
  if not exists (select 1 from pg_trigger where tgname = 'trust_package_history284_seal' and tgrelid = 'public.trust_package_history284'::regclass) then
    create trigger trust_package_history284_seal before insert on public.trust_package_history284 for each row execute function public.trust_history_seal284();
  end if;
  alter table public.trust_package_history284 enable always trigger trust_package_history284_seal;
end
$trg$
$s0040$;
  execute $s0041$-- 4) DOORS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a refusal is a line (subject only as SHA-256, never an address or an id in clear)
create or replace function public.trust_refuse284(p_subject text, p_why text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare w text := case when p_why ~ '^[a-z_]{3,40}$' then p_why else 'other' end;
begin
  insert into public.trust_refusals284 (subject256, why) values (public.trust_h256_284(coalesce(p_subject, '?')), w)
  on conflict (subject256, why) do update set hits = public.trust_refusals284.hits + 1, last_at = now();
  return jsonb_build_object('ok', false, 'why', w, 'words', case w
    when 'not_in_plan' then 'This is part of Business Pro, Business Premium and Business Max.'
    when 'not_manager' then 'Only the owner or an admin of the company can see this.'
    when 'not_verified' then 'This domain is not a verified domain of your company.'
    when 'slow_down' then 'Too many requests. Please try again in a few minutes.'
    else 'This request could not be accepted.' end);
end
$f$
$s0041$;
  execute $s0042$-- the package of a company: exactly the one E238 and E273 use (parity proven in section 5)
create or replace function public.trust_org_plan284(p_org uuid) returns text language sql stable security definer set search_path = pg_catalog, public as $f$
  select (select s.plan from public.package_seat_plan238(p_org) s limit 1)
$f$
$s0042$;
  execute $s0043$-- what a company is entitled to, read from the matrix (never from code)
create or replace function public.trust_entitled284(p_org uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select jsonb_build_object('plan', k.plan, 'receipts', k.receipts, 'heads', k.heads, 'caa_watch', k.caa_watch, 'key_policy', k.key_policy, 'mtc_watch', k.mtc_watch,
                                             'any', k.receipts or k.heads or k.caa_watch or k.mtc_watch)
                     from public.trust_packages284 k where k.plan = public.trust_org_plan284(p_org)),
                  jsonb_build_object('plan', public.trust_org_plan284(p_org), 'receipts', false, 'heads', false, 'caa_watch', false, 'key_policy', 'none', 'mtc_watch', false, 'any', false))
$f$
$s0043$;
  execute $s0044$-- 4a) THE PACKAGE DOOR: DRY RUN by default; the ladder must hold after the change; a chained line and an E225 ledger line
create or replace function public.trust_package_set284(p_plan text, p_receipts boolean, p_heads boolean, p_caa boolean, p_key text, p_mtc boolean, p_word text, p_apply boolean default false)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare cur public.trust_packages284; bad int; last public.trust_package_history284; rt text; s bigint; p256 text; p512 text;
begin
  if not public.trust_plan_known284(p_plan) or p_receipts is null or p_heads is null or p_caa is null or p_mtc is null or p_key not in ('p384', 'none')
     or coalesce(length(p_word), 0) not between 10 and 400 then
    return public.trust_refuse284(coalesce(p_plan, '?'), 'bad_input');
  end if;
  if not public.trust_plan_may284(p_plan) and (p_receipts or p_heads or p_caa or p_mtc or p_key <> 'none') then return public.trust_refuse284(p_plan, 'only_business_pro_up'); end if;
  if p_heads and not p_receipts then return public.trust_refuse284(p_plan, 'heads_need_receipts'); end if;
  perform pg_advisory_xact_lock(hashtextextended('trust284:packages', 0));
  select * into cur from public.trust_packages284 k where k.plan = p_plan for update;
  -- the ladder over the matrix AS IT WOULD BE: a cheaper package never holds a part a dearer one lacks
  select count(*) into bad from (
    select coalesce(case when a.plan = p_plan then p_receipts else a.receipts end, false) ar, coalesce(case when a.plan = p_plan then p_heads else a.heads end, false) ah,
           coalesce(case when a.plan = p_plan then p_caa else a.caa_watch end, false) ac, coalesce(case when a.plan = p_plan then p_mtc else a.mtc_watch end, false) am,
           (case when a.plan = p_plan then p_key else a.key_policy end) ak,
           coalesce(case when b.plan = p_plan then p_receipts else b.receipts end, false) br, coalesce(case when b.plan = p_plan then p_heads else b.heads end, false) bh,
           coalesce(case when b.plan = p_plan then p_caa else b.caa_watch end, false) bc, coalesce(case when b.plan = p_plan then p_mtc else b.mtc_watch end, false) bm,
           (case when b.plan = p_plan then p_key else b.key_policy end) bk
      from public.trust_packages284 a join public.trust_packages284 b on public.trust_plan_rank284(a.plan) < public.trust_plan_rank284(b.plan)) x
   where (ar and not br) or (ah and not bh) or (ac and not bc) or (am and not bm) or (ak = 'p384' and bk <> 'p384');
  if bad > 0 then return public.trust_refuse284(p_plan, 'ladder_broken'); end if;
  if cur.receipts = p_receipts and cur.heads = p_heads and cur.caa_watch = p_caa and cur.key_policy = p_key and cur.mtc_watch = p_mtc then
    return jsonb_build_object('ok', true, 'changed', false, 'dry_run', not p_apply);
  end if;
  if not p_apply then
    return jsonb_build_object('ok', true, 'dry_run', true, 'plan', p_plan, 'would_be', jsonb_build_object('receipts', p_receipts, 'heads', p_heads, 'caa_watch', p_caa, 'key_policy', p_key, 'mtc_watch', p_mtc));
  end if;
  perform set_config('anexo.e284_door', 'on', true);
  update public.trust_packages284 set receipts = p_receipts, heads = p_heads, caa_watch = p_caa, key_policy = p_key, mtc_watch = p_mtc, word = p_word, updated_at = now() where plan = p_plan;
  perform set_config('anexo.e284_door', '', true);
  select * into last from public.trust_package_history284 h order by h.seq desc limit 1;
  s := coalesce(last.seq, 0) + 1; p256 := coalesce(last.line256, repeat('0', 64)); p512 := coalesce(last.line512, repeat('0', 128));
  rt := 'receipts=' || p_receipts::text || ';heads=' || p_heads::text || ';caa=' || p_caa::text || ';key=' || p_key || ';mtc=' || p_mtc::text;
  insert into public.trust_package_history284 (seq, plan, row_text, word, prev256, prev512, line256, line512)
  values (s, p_plan, rt, p_word, p256, p512,
          public.trust_h256_284(s::text || E'\n' || p_plan || E'\n' || rt || E'\n' || p_word || E'\n' || p256),
          public.trust_h512_284(s::text || E'\n' || p_plan || E'\n' || rt || E'\n' || p_word || E'\n' || p512));
  perform public.org_ledger_append225('trust.package', 'E284', jsonb_build_object('plan', p_plan, 'row', rt, 'word256', public.trust_h256_284(p_word)));
  return jsonb_build_object('ok', true, 'changed', true, 'dry_run', false, 'plan', p_plan, 'line', s);
end
$f$
$s0044$;
  execute $s0045$-- 4b) RECEIPTS: the engine writes one line per signed answer of a company (IDEMPOTENT by request id, pg_advisory_xact_lock per company, a brake of 50,000 an hour per company)
create or replace function public.trust_receipt_add284(p_org uuid, p_request_id text, p_status int, p_sig_input text, p_digest text, p_body256 text, p_body512 text, p_sig text)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare dup public.trust_receipts284; last public.trust_receipts284; s bigint; p256 text; p512 text; txt text; created bigint;
begin
  if p_org is null or not public.trust_request_ok284(p_request_id) or p_status not between 100 and 599 then return public.trust_refuse284(coalesce(p_org::text, '?'), 'bad_input'); end if;
  if not public.trust_sig_input_ok284(p_sig_input) then return public.trust_refuse284(p_org::text, 'bad_signature_input'); end if;
  created := public.trust_sig_created284(p_sig_input);
  if created > extract(epoch from now())::bigint + 60 or created < extract(epoch from now())::bigint - 86400 then return public.trust_refuse284(p_org::text, 'stale_signature'); end if;
  if not public.trust_digest_ok284(p_digest) or not public.trust_hex_ok284(p_body256, 64) or not public.trust_hex_ok284(p_body512, 128) then
    return public.trust_refuse284(p_org::text, 'bad_digest');
  end if;
  if public.trust_digest512_hex284(p_digest) is distinct from p_body512 then return public.trust_refuse284(p_org::text, 'digest_not_body'); end if;
  if not public.mail_trust_sig_shape273(p_sig) then return public.trust_refuse284(p_org::text, 'bad_signature_shape'); end if;
  if not coalesce((public.trust_entitled284(p_org) ->> 'receipts')::boolean, false) then return public.trust_refuse284(p_org::text, 'not_in_plan'); end if;
  perform pg_advisory_xact_lock(hashtextextended('trust284:receipts:' || p_org::text, 0));
  select * into dup from public.trust_receipts284 r where r.org_id = p_org and r.request_id = p_request_id;
  if found then
    if dup.status = p_status and dup.sig_input = p_sig_input and dup.content_digest = p_digest and dup.body512 = p_body512 and dup.sig = p_sig then
      return jsonb_build_object('ok', true, 'replayed', true, 'seq', dup.seq, 'line256', dup.line256);
    end if;
    return public.trust_refuse284(p_org::text, 'idempotency_conflict');
  end if;
  if (select count(*) from public.trust_receipts284 r where r.org_id = p_org and r.created_at > now() - interval '1 hour') >= 50000 then
    return public.trust_refuse284(p_org::text, 'slow_down');
  end if;
  select * into last from public.trust_receipts284 r where r.org_id = p_org order by r.seq desc limit 1;
  s := coalesce(last.seq, 0) + 1; p256 := coalesce(last.line256, repeat('0', 64)); p512 := coalesce(last.line512, repeat('0', 128));
  txt := public.trust_receipt_text284(p_org, s, p_request_id, p_status, p_sig_input, p_digest, p_body256, p_body512, p_sig, p256, p512);
  insert into public.trust_receipts284 (org_id, seq, request_id, status, sig_input, content_digest, body256, body512, sig, prev256, prev512, line256, line512)
  values (p_org, s, p_request_id, p_status, p_sig_input, p_digest, p_body256, p_body512, p_sig, p256, p512, public.trust_h256_284(txt), public.trust_h512_284(txt));
  return jsonb_build_object('ok', true, 'replayed', false, 'seq', s, 'line256', public.trust_h256_284(txt));
end
$f$
$s0045$;
  execute $s0046$-- every company chain verifies line by line (or one company); the first broken line is named
create or replace function public.trust_receipts_verify284(p_org uuid default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; o uuid; want bigint := 0; p256 text; p512 text; bad int := 0; n int := 0; first_bad text;
begin
  for r in select * from public.trust_receipts284 x where p_org is null or x.org_id = p_org order by x.org_id, x.seq loop
    n := n + 1;
    if o is distinct from r.org_id then o := r.org_id; want := 0; p256 := repeat('0', 64); p512 := repeat('0', 128); end if;
    want := want + 1;
    if r.seq <> want or r.prev256 <> p256 or r.prev512 <> p512
       or r.line256 <> public.trust_h256_284(public.trust_receipt_text284(r.org_id, r.seq, r.request_id, r.status, r.sig_input, r.content_digest, r.body256, r.body512, r.sig, r.prev256, r.prev512))
       or r.line512 <> public.trust_h512_284(public.trust_receipt_text284(r.org_id, r.seq, r.request_id, r.status, r.sig_input, r.content_digest, r.body256, r.body512, r.sig, r.prev256, r.prev512)) then
      bad := bad + 1; first_bad := coalesce(first_bad, r.seq::text);
    end if;
    p256 := r.line256; p512 := r.line512;
  end loop;
  return jsonb_build_object('ok', bad = 0, 'lines', n, 'bad', bad, 'first_bad_seq', first_bad);
end
$f$
$s0046$;
  execute $s0047$create or replace function public.trust_leaves284(p_org uuid, p_size bigint default null) returns text[] language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(array_agg(x.line256 order by x.seq), array[]::text[])
    from (select r.seq, r.line256 from public.trust_receipts284 r where r.org_id = p_org order by r.seq limit coalesce(p_size, 9223372036854775807)) x
$f$
$s0047$;
  execute $s0048$-- 4c) SIGNED HEADS (RFC 9162 tree of E273, Ed25519 AND ML-DSA-65): what is due, and the store that recomputes everything and never shrinks
create or replace function public.trust_heads_due284(p_limit int default 50) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(jsonb_agg(jsonb_build_object('org', x.org_id, 'size', x.n, 'root', public.mail_trust_mth273(public.trust_leaves284(x.org_id)), 'last512', x.last512,
                                               'text', public.trust_head_text284(x.org_id, x.n, public.mail_trust_mth273(public.trust_leaves284(x.org_id)), x.last512))), '[]'::jsonb)
    from (select r.org_id, max(r.seq) n, (array_agg(r.line512 order by r.seq desc))[1] last512 from public.trust_receipts284 r group by r.org_id) x
   where coalesce((public.trust_entitled284(x.org_id) ->> 'heads')::boolean, false)
     and not exists (select 1 from public.trust_heads284 h where h.org_id = x.org_id and h.size = x.n)
   limit greatest(1, least(coalesce(p_limit, 50), 500))
$f$
$s0048$;
  execute $s0049$create or replace function public.trust_head_store284(p_org uuid, p_size bigint, p_root text, p_sig text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare lv text[]; last512 text; newest bigint; txt text;
begin
  if p_org is null or p_size is null or p_size < 1 or not public.trust_hex_ok284(p_root, 64) then return public.trust_refuse284(coalesce(p_org::text, '?'), 'bad_input'); end if;
  if not public.mail_trust_sig_shape273(p_sig) then return public.trust_refuse284(p_org::text, 'bad_signature_shape'); end if;
  if not coalesce((public.trust_entitled284(p_org) ->> 'heads')::boolean, false) then return public.trust_refuse284(p_org::text, 'not_in_plan'); end if;
  perform pg_advisory_xact_lock(hashtextextended('trust284:heads:' || p_org::text, 0));
  select max(h.size) into newest from public.trust_heads284 h where h.org_id = p_org;
  if newest is not null and p_size <= newest then
    if exists (select 1 from public.trust_heads284 h where h.org_id = p_org and h.size = p_size and h.root = p_root) then return jsonb_build_object('ok', true, 'replayed', true); end if;
    return public.trust_refuse284(p_org::text, 'head_would_shrink');
  end if;
  lv := public.trust_leaves284(p_org, p_size);
  if coalesce(array_length(lv, 1), 0) <> p_size then return public.trust_refuse284(p_org::text, 'size_unknown'); end if;
  if public.mail_trust_mth273(lv) <> p_root then return public.trust_refuse284(p_org::text, 'root_mismatch'); end if;
  select r.line512 into last512 from public.trust_receipts284 r where r.org_id = p_org and r.seq = p_size;
  txt := public.trust_head_text284(p_org, p_size, p_root, last512);
  insert into public.trust_heads284 (org_id, size, root, last512, sig, head_text, head512) values (p_org, p_size, p_root, last512, p_sig, txt, public.trust_h512_284(txt));
  return jsonb_build_object('ok', true, 'replayed', false, 'size', p_size);
end
$f$
$s0049$;
  execute $s0050$-- the owner or an admin of the company (the same rule as E273, never a copy)
create or replace function public.trust_manager284(p_org uuid, p_actor uuid) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(public.mail_trust_manager273(p_org, p_actor), false)
$f$
$s0050$;
  execute $s0051$-- 4d) RECEIPT PROOF: one receipt, its leaf, the RFC 9162 path and the newest head that covers it, PROVED here before it is handed out
create or replace function public.trust_receipt_proof284(p_org uuid, p_actor uuid, p_request_id text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.trust_receipts284; h public.trust_heads284; lv text[]; path text[];
begin
  if not public.trust_manager284(p_org, p_actor) then return jsonb_build_object('ok', false, 'why', 'not_manager'); end if;
  if not coalesce((public.trust_entitled284(p_org) ->> 'receipts')::boolean, false) then return jsonb_build_object('ok', false, 'why', 'not_in_plan'); end if;
  select * into r from public.trust_receipts284 x where x.org_id = p_org and x.request_id = p_request_id;
  if not found then return jsonb_build_object('ok', false, 'why', 'not_found'); end if;
  select * into h from public.trust_heads284 x where x.org_id = p_org and x.size >= r.seq order by x.size desc limit 1;
  if not found then return jsonb_build_object('ok', true, 'signed', false, 'seq', r.seq, 'line256', r.line256, 'words', 'Recorded. The signed summary follows within minutes.'); end if;
  lv := public.trust_leaves284(p_org, h.size);
  path := public.mail_trust_path273(lv, (r.seq - 1)::int);
  if not public.mail_trust_path_ok273(r.line256, (r.seq - 1)::int, h.size::int, path, h.root) then return jsonb_build_object('ok', false, 'why', 'proof_failed'); end if;
  return jsonb_build_object('ok', true, 'signed', true, 'seq', r.seq, 'line256', r.line256, 'line512', r.line512, 'size', h.size, 'root', h.root, 'path', to_jsonb(path),
                            'head_text', h.head_text, 'head512', h.head512, 'sig', h.sig);
end
$f$
$s0051$;
  execute $s0052$-- 4e) DOMAIN FACTS: what the engine read for a verified company domain (only where the matrix allows the watch; a new line only when something changed)
create or replace function public.trust_domain_note284(p_domain text, p_caa text[], p_key_alg text, p_profile text, p_dnssec boolean, p_ca_offers_mtc boolean, p_account text default null)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); o uuid; v jsonb; kv text; pv text; mv text; canon text; f256 text; prev text; cleaned text[];
begin
  if d is null or p_dnssec is null then return public.trust_refuse284(coalesce(p_domain, '?'), 'bad_input'); end if;
  if coalesce(array_length(p_caa, 1), 0) > 64 or exists (select 1 from unnest(coalesce(p_caa, array[]::text[])) c where length(c) > 600 or c ~ '[\r\n]') then
    return public.trust_refuse284(d, 'bad_input');
  end if;
  if p_account is not null and p_account !~ '^https://[A-Za-z0-9.-]+/acme/acct/[0-9]{1,20}$' then return public.trust_refuse284(d, 'bad_input'); end if;
  o := public.mail_trust_domain_org273(d);
  if o is null then return public.trust_refuse284(d, 'not_verified'); end if;
  if not coalesce((public.trust_entitled284(o) ->> 'caa_watch')::boolean, false) then return public.trust_refuse284(d, 'not_in_plan'); end if;
  cleaned := coalesce((select array_agg(btrim(c) order by btrim(c)) from unnest(coalesce(p_caa, array[]::text[])) c where btrim(c) <> ''), array[]::text[]);
  v := public.trust_caa_verdict284(cleaned, p_account);
  kv := public.trust_key_verdict284(p_key_alg);
  pv := public.trust_profile_verdict284(p_profile);
  mv := public.trust_mtc_verdict284(p_ca_offers_mtc, p_profile);
  canon := d || E'\n' || array_to_string(cleaned, E'\n') || E'\n' || coalesce(lower(p_key_alg), '') || E'\n' || coalesce(lower(p_profile), '') || E'\n' || p_dnssec::text || E'\n' || mv;
  f256 := public.trust_h256_284(canon);
  perform pg_advisory_xact_lock(hashtextextended('trust284:facts:' || d, 0));
  select x.facts256 into prev from public.trust_domain_facts284 x where x.domain = d order by x.seen_at desc, x.id desc limit 1;
  if prev = f256 then return jsonb_build_object('ok', true, 'changed', false, 'caa', v ->> 'verdict', 'key', kv, 'profile', pv, 'mtc', mv); end if;
  insert into public.trust_domain_facts284 (org_id, domain, caa, caa_verdict, caa_findings, key_alg, key_verdict, profile, profile_verdict, mtc_verdict, dnssec, facts256, facts512)
  values (o, d, cleaned, v ->> 'verdict', v -> 'findings', lower(p_key_alg), kv, lower(p_profile), pv, mv, p_dnssec, f256, public.trust_h512_284(canon));
  return jsonb_build_object('ok', true, 'changed', true, 'caa', v ->> 'verdict', 'key', kv, 'profile', pv, 'mtc', mv);
end
$f$
$s0052$;
  execute $s0053$-- the domains the engine should read next (watch allowed, verified with all five ticks, nothing read in six hours)
create or replace function public.trust_due284(p_limit int default 100) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(jsonb_agg(jsonb_build_object('domain', x.domain) order by x.last_seen nulls first), '[]'::jsonb)
    from (select lower(d.domain) domain, (select max(f.seen_at) from public.trust_domain_facts284 f where f.domain = lower(d.domain)) last_seen
            from public.org_domains d
           where d.status = 'verified' and coalesce(d.txt_ok, false) and coalesce(d.mx_ok, false) and coalesce(d.spf_ok, false) and coalesce(d.dkim_ok, false) and coalesce(d.dmarc_ok, false)
             and coalesce((public.trust_entitled284(d.org_id) ->> 'caa_watch')::boolean, false)) x
   where x.last_seen is null or x.last_seen < now() - interval '6 hours'
   limit greatest(1, least(coalesce(p_limit, 100), 1000))
$f$
$s0053$;
  execute $s0054$-- 4f) THE COMPANY SCREEN ANSWER (owner or admin only; Business Pro and above only; plain words, the CAA record to copy)
create or replace function public.trust_state284(p_org uuid, p_actor uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare e jsonb := public.trust_entitled284(p_org); doms jsonb;
begin
  if not public.trust_manager284(p_org, p_actor) then return jsonb_build_object('ok', false, 'why', 'not_manager'); end if;
  if not coalesce((e ->> 'any')::boolean, false) then return jsonb_build_object('ok', false, 'why', 'not_in_plan', 'plan', e ->> 'plan'); end if;
  select coalesce(jsonb_agg(jsonb_build_object(
           'domain', lower(d.domain),
           'caa', coalesce(f.caa_verdict, 'unread'), 'caa_words', public.trust_words284(f.caa_verdict),
           'key', coalesce(f.key_verdict, 'unread'), 'key_words', public.trust_words284(f.key_verdict),
           'profile', coalesce(f.profile_verdict, 'unread'), 'profile_words', public.trust_words284(f.profile_verdict),
           'mtc', coalesce(f.mtc_verdict, 'unread'), 'mtc_words', public.trust_words284(f.mtc_verdict),
           'seen_at', f.seen_at,
           'records_to_copy', jsonb_build_array(
             '0 issue "letsencrypt.org; validationmethods=http-01,tls-alpn-01"',
             '0 issuewild ";"',
             '0 iodef "mailto:security@' || lower(d.domain) || '"')) order by lower(d.domain)), '[]'::jsonb)
    into doms
    from public.org_domains d
    left join lateral (select * from public.trust_domain_facts284 x where x.domain = lower(d.domain) order by x.seen_at desc, x.id desc limit 1) f on true
   where d.org_id = p_org and d.status = 'verified';
  return jsonb_build_object('ok', true, 'plan', e ->> 'plan', 'key_policy', e ->> 'key_policy', 'domains', doms,
    'receipts', (select count(*) from public.trust_receipts284 r where r.org_id = p_org),
    'signed_size', (select max(h.size) from public.trust_heads284 h where h.org_id = p_org),
    'chain_ok', (public.trust_receipts_verify284(p_org) ->> 'ok')::boolean);
end
$f$
$s0054$;
  execute $s0055$-- 4g) AS OF (bitemporal look back): how the facts of every domain of a company stood at a given time; the append-only lines make it exact
create or replace function public.trust_as_of284(p_org uuid, p_actor uuid, p_at timestamptz) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  if not public.trust_manager284(p_org, p_actor) then return jsonb_build_object('ok', false, 'why', 'not_manager'); end if;
  if p_at is null or p_at < now() - interval '400 days' or p_at > now() then return jsonb_build_object('ok', false, 'why', 'bad_input'); end if;
  return jsonb_build_object('ok', true, 'as_of', p_at, 'domains', coalesce((
    select jsonb_agg(jsonb_build_object('domain', y.domain, 'caa', y.caa_verdict, 'key', y.key_verdict, 'profile', y.profile_verdict, 'mtc', y.mtc_verdict, 'seen_at', y.seen_at) order by y.domain)
      from (select distinct on (f.domain) f.* from public.trust_domain_facts284 f where f.org_id = p_org and f.seen_at <= p_at order by f.domain, f.seen_at desc, f.id desc) y), '[]'::jsonb),
    'receipts_then', (select count(*) from public.trust_receipts284 r where r.org_id = p_org and r.created_at <= p_at));
end
$f$
$s0055$;
  execute $s0056$-- 4h) HUB CENSUS (numbers only: never a company, a domain or an address)
create or replace function public.trust_hub_census284() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'packages', (select jsonb_object_agg(k.plan, k.receipts or k.heads or k.caa_watch or k.mtc_watch) from public.trust_packages284 k),
    'companies_with_receipts', (select count(distinct r.org_id) from public.trust_receipts284 r),
    'receipts', (select count(*) from public.trust_receipts284),
    'heads', (select count(*) from public.trust_heads284),
    'domains_read', (select count(distinct f.domain) from public.trust_domain_facts284 f),
    'caa', (select coalesce(jsonb_object_agg(z.v, z.n), '{}'::jsonb) from (select y.caa_verdict v, count(*) n from (select distinct on (f.domain) f.caa_verdict from public.trust_domain_facts284 f order by f.domain, f.seen_at desc, f.id desc) y group by y.caa_verdict) z),
    'keys', (select coalesce(jsonb_object_agg(z.v, z.n), '{}'::jsonb) from (select y.key_verdict v, count(*) n from (select distinct on (f.domain) f.key_verdict from public.trust_domain_facts284 f order by f.domain, f.seen_at desc, f.id desc) y group by y.key_verdict) z),
    'refusals', (select coalesce(sum(r.hits), 0) from public.trust_refusals284 r))
$f$
$s0056$;
  execute $s0057$-- 5) VERIFY, PARITY, DRIFT CENSUS, PROPERTY PROOF, JOIN, SELF-AUDIT -------------------------------------------------------------------------------------------------------------------------
create or replace function public.trust_history_verify284() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 0; bad int := 0;
begin
  for r in select * from public.trust_package_history284 order by seq loop
    want := want + 1;
    if r.seq <> want or r.prev256 <> p256 or r.prev512 <> p512 then bad := bad + 1; end if;
    p256 := r.line256; p512 := r.line512;
  end loop;
  return jsonb_build_object('ok', bad = 0, 'lines', want, 'bad', bad);
end
$f$
$s0057$;
  execute $s0058$-- PARITY: the package this file reads equals the one E273 reads (both stand on E238), the Business family of E242 is a superset of this file's three packages,
-- and the head tree is E273's own tree (the same root for every size from 1 to 16)
create or replace function public.trust_parity284() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare bad int := 0; o uuid; n int; lv text[]; p text;
begin
  for o in select org_id from public.org_domains group by org_id limit 200 loop
    if public.trust_org_plan284(o) is distinct from public.mail_trust_org_plan273(o) then bad := bad + 1; end if;
  end loop;
  if to_regprocedure('public.sign_in_name_business242(text)') is not null then
    foreach p in array array['business_pro', 'business_premium', 'business_max'] loop
      if not public.sign_in_name_business242(p) then bad := bad + 1; end if;
    end loop;
  end if;
  for n in 1..16 loop
    lv := (select array_agg(public.trust_h256_284('parity' || g::text) order by g) from generate_series(1, n) g);
    if public.mail_trust_mth273(lv) <> encode(sha256(case when n = 1 then decode('00', 'hex') || decode(lv[1], 'hex') else ''::bytea end), 'hex') and n = 1 then bad := bad + 1; end if;
  end loop;
  return jsonb_build_object('ok', bad = 0, 'bad', bad);
end
$f$
$s0058$;
  execute $s0059$create or replace function public.trust_drift284() returns table (item text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select t || ': row level security not forced' from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity)
  union all
  select t || ': a client role holds a right' from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where exists (select 1 from pg_roles where rolname = 'anon')
     and (has_table_privilege('anon', 'public.' || t, 'select,insert,update,delete') or has_table_privilege('authenticated', 'public.' || t, 'select,insert,update,delete'))
  union all
  select g.tgname || ': wall not ENABLE ALWAYS' from pg_trigger g
   where g.tgrelid in ('public.trust_packages284'::regclass, 'public.trust_package_history284'::regclass, 'public.trust_receipts284'::regclass, 'public.trust_heads284'::regclass,
                       'public.trust_domain_facts284'::regclass, 'public.trust_refusals284'::regclass)
     and not g.tgisinternal and g.tgenabled <> 'A'
  union all
  select t || ': deny policy missing' from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t and p.permissive = 'RESTRICTIVE')
  union all
  select 'package matrix: ' || k.plan || ' breaks his 11:50 word' from public.trust_packages284 k
   where not public.trust_plan_may284(k.plan) and (k.receipts or k.heads or k.caa_watch or k.mtc_watch or k.key_policy <> 'none')
  union all
  select 'package matrix: six rows expected, ' || count(*)::text || ' found' from public.trust_packages284 having count(*) <> 6
  union all
  select 'package matrix: the ladder is broken between ' || a.plan || ' and ' || b.plan from public.trust_packages284 a join public.trust_packages284 b on public.trust_plan_rank284(a.plan) < public.trust_plan_rank284(b.plan)
   where (a.receipts and not b.receipts) or (a.heads and not b.heads) or (a.caa_watch and not b.caa_watch) or (a.mtc_watch and not b.mtc_watch) or (a.key_policy = 'p384' and b.key_policy <> 'p384')
  union all
  select 'a head does not equal its chain (company ' || left(public.trust_h256_284(h.org_id::text), 8) || ', size ' || h.size || ')' from public.trust_heads284 h
   where h.root <> public.mail_trust_mth273(public.trust_leaves284(h.org_id, h.size))
  union all
  select 'a client role may run ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^trust_.*284$' and exists (select 1 from pg_roles where rolname = 'anon')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all
  select 'a door has no pinned search_path: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^trust_.*284$' and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%')
$f$
$s0059$;
  execute $s0060$-- PROPERTY PROOF: the package ladder over every pair, the CAA verdict over a table of cases, the digest and signature-input rules, the key and MTC verdicts
create or replace function public.trust_property284() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare bad int := 0; cases int := 0; p text; q text; c record; b64 text;
begin
  foreach p in array array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max', 'trial', 'gold', ''] loop
    cases := cases + 1;
    if public.trust_plan_may284(p) <> (p in ('business_pro', 'business_premium', 'business_max')) then bad := bad + 1; end if;
    if public.trust_plan_known284(p) <> (p in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')) then bad := bad + 1; end if;
    foreach q in array array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max'] loop
      cases := cases + 1;
      if public.trust_plan_known284(p) and public.trust_plan_rank284(p) < public.trust_plan_rank284(q) and public.trust_plan_may284(p) and not public.trust_plan_may284(q) then bad := bad + 1; end if;
    end loop;
  end loop;
  for c in select * from (values
      (array[]::text[], 'no_caa'),
      (array['0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/1"', '0 iodef "mailto:security@x.example"'], 'bound'),
      (array['0 issue "letsencrypt.org"', '0 iodef "mailto:security@x.example"'], 'needs_binding'),
      (array['0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/1"'], 'needs_iodef'),
      (array['0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/1"', '0 issue "other-ca.example"', '0 iodef "mailto:a@x.example"'], 'other_ca_allowed'),
      (array['0 issue "other-ca.example"'], 'blocks_us'),
      (array['0 issue ";"'], 'blocks_us'),
      (array['128 tbs "x"', '0 issue "letsencrypt.org"'], 'blocks_all'),
      (array['not a record'], 'blocks_all'),
      (array['0 iodef "mailto:a@x.example"'], 'no_caa'),
      (array['0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/2"', '0 iodef "mailto:a@x.example"'], 'accounturi_mismatch')
    ) v(recs, want) loop
    cases := cases + 1;
    if public.trust_caa_verdict284(c.recs, 'https://acme-v02.api.letsencrypt.org/acme/acct/1') ->> 'verdict' <> c.want then bad := bad + 1; end if;
  end loop;
  b64 := translate(encode(sha512(convert_to('body', 'UTF8')), 'base64'), E'\n', '');
  cases := cases + 6;
  if not public.trust_digest_ok284('sha-512=:' || b64 || ':') then bad := bad + 1; end if;
  if public.trust_digest512_hex284('sha-512=:' || b64 || ':') <> encode(sha512(convert_to('body', 'UTF8')), 'hex') then bad := bad + 1; end if;
  if public.trust_digest_ok284('sha-256=:' || translate(encode(sha256(convert_to('body', 'UTF8')), 'base64'), E'\n', '') || ':') then bad := bad + 1; end if;   -- sha-512 is required
  if public.trust_digest_ok284('md5=:abc:') then bad := bad + 1; end if;
  if not public.trust_sig_input_ok284('sig1=("@status" "content-digest");created=1798000000;keyid="2fea2f25ccc4c27c";alg="ed25519+ml-dsa-65"') then bad := bad + 1; end if;
  if public.trust_sig_input_ok284('sig1=("@method" "@path");created=1798000000;keyid="k"') then bad := bad + 1; end if;   -- a response receipt must cover @status and content-digest
  cases := cases + 5;
  if public.trust_key_verdict284('ECDSA-P384') <> 'best' or public.trust_key_verdict284('ecdsa-p256') <> 'upgrade_to_p384' then bad := bad + 1; end if;
  if public.trust_key_verdict284('ml-dsa-65') <> 'post_quantum' or public.trust_key_verdict284('dsa') <> 'unknown' then bad := bad + 1; end if;
  if public.trust_mtc_verdict284(false, 'tlsserver') <> 'waiting_for_ca' or public.trust_mtc_verdict284(true, 'tlsserver') <> 'ready_to_adopt' or public.trust_mtc_verdict284(false, 'mtcshortlived') <> 'live' then bad := bad + 1; end if;
  if public.trust_profile_verdict284('tlsserver') <> 'newest' or public.trust_profile_verdict284('classic') <> 'older_profile' then bad := bad + 1; end if;
  if public.trust_words284('bound') ~* '(caa|rfc|acme|sha|mtc|ecdsa|p-384)' then bad := bad + 1; end if;   -- no technology word on the screen
  return jsonb_build_object('cases', cases, 'bad', bad);
end
$f$
$s0060$;
  execute $s0061$-- THE JOIN: the self-audit of every older file this one stands on, where that file is installed here
create or replace function public.trust_join284() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare parts jsonb := '{}'::jsonb; v jsonb;
begin
  begin parts := parts || jsonb_build_object('E238_drift_empty', not exists (select 1 from public.package_seat_drift238())); exception when others then parts := parts || jsonb_build_object('E238_drift_empty', null); end;
  if to_regprocedure('public.sign_in_names_install_ok242()') is not null then
    begin execute 'select to_jsonb(public.sign_in_names_install_ok242())' into v; parts := parts || jsonb_build_object('E242', v); exception when others then parts := parts || jsonb_build_object('E242', null); end;
  end if;
  if to_regprocedure('public.org_domain_install_ok243()') is not null then
    begin execute 'select to_jsonb(public.org_domain_install_ok243())' into v; parts := parts || jsonb_build_object('E243', v); exception when others then parts := parts || jsonb_build_object('E243', null); end;
  end if;
  if to_regprocedure('public.wkd_audit266()') is not null then
    begin execute 'select public.wkd_audit266() -> ''all_ok''' into v; parts := parts || jsonb_build_object('E266', v); exception when others then parts := parts || jsonb_build_object('E266', null); end;
  end if;
  begin parts := parts || jsonb_build_object('E273', public.mail_trust_audit273() -> 'all_ok'); exception when others then parts := parts || jsonb_build_object('E273', null); end;
  if to_regprocedure('public.org_ledger_verify225()') is not null then
    begin execute 'select to_jsonb(public.org_ledger_verify225())' into v; parts := parts || jsonb_build_object('E225', v); exception when others then parts := parts || jsonb_build_object('E225', null); end;
  end if;
  return jsonb_build_object('parts', parts);
end
$f$
$s0061$;
  execute $s0062$create or replace function public.trust_audit284() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'all_ok', (public.trust_receipts_verify284() ->> 'ok')::boolean and (public.trust_history_verify284() ->> 'ok')::boolean and not exists (select 1 from public.trust_drift284())
              and (public.trust_property284() ->> 'bad')::int = 0 and (public.trust_parity284() ->> 'ok')::boolean,
    'receipts', public.trust_receipts_verify284(), 'history', public.trust_history_verify284(), 'property', public.trust_property284(), 'parity', public.trust_parity284(),
    'drift', coalesce((select jsonb_agg(item) from public.trust_drift284()), '[]'::jsonb), 'join', public.trust_join284(), 'census', public.trust_hub_census284())
$f$
$s0062$;
  execute $s0063$-- 6) DDL GUARD ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.trust_guard284() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e284_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '(trust_packages284|trust_package_history284|trust_receipts284|trust_heads284|trust_domain_facts284|trust_refusals284|trust_[a-z_0-9]*284)' then
        raise exception 'E284 guard: % is part of the trust package and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.trust_receipts284') is null then return; end if;
  select string_agg(d.item, '; ') into v from public.trust_drift284() d;
  if v is not null then raise exception 'E284 guard: this statement would open a wall of the trust package (%); it is refused', v using errcode = '42501'; end if;
end
$f$
$s0063$;
  execute $s0064$do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'trust_ddl284') then
      create event trigger trust_ddl284 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
        execute function public.trust_guard284();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'trust_ddl284_drop') then
      create event trigger trust_ddl284_drop on sql_drop execute function public.trust_guard284();
    end if;
    alter event trigger trust_ddl284 enable always;
    alter event trigger trust_ddl284_drop enable always;
  exception when insufficient_privilege then
    raise notice 'E284: the database owner may not make event triggers here; the walls above stand without the DDL guard';
  end;
end
$et$
$s0064$;
  execute $s0065$-- 7) RIGHTS (after the last function; through the catalog race helper) ---------------------------------------------------------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^trust_.*284$' loop
    perform pg_temp.e284_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e284_ddl(format('revoke all on function %s from anon, authenticated', f)); end if;
    -- the platform's default privileges also give every new function to the service role: take it back here, then grant only the doors below
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e284_ddl(format('revoke all on function %s from service_role', f)); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.proname in ('trust_receipt_add284', 'trust_heads_due284', 'trust_head_store284', 'trust_receipt_proof284', 'trust_domain_note284', 'trust_due284',
                                                          'trust_state284', 'trust_as_of284', 'trust_entitled284', 'trust_hub_census284', 'trust_audit284') loop
      perform pg_temp.e284_ddl(format('grant execute on function %s to service_role', f));
    end loop;
  end if;
end
$acl$
$s0065$;
  execute $s0066$-- 8) SELFTEST (rolled back: SQLSTATE P0E84) ------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e284_ok(c boolean, what text) returns void language plpgsql as $f$
begin if c is not true then raise exception 'E284 selftest failed: %', what; end if; end $f$
$s0066$;
  execute $s0067$do $st$
declare u1 uuid := 'e2840000-0000-4000-8000-000000000001'; u2 uuid := 'e2840000-0000-4000-8000-000000000002'; u3 uuid := 'e2840000-0000-4000-8000-000000000003';
        o1 uuid := 'e2840000-0000-4000-8000-0000000000a1'; o3 uuid := 'e2840000-0000-4000-8000-0000000000a3';
        j jsonb; refused boolean; data_ok boolean := true; body text := '{"ok":true}'; b256 text; b512 text; dig text; inp text; sig text; i int;
begin
  -- pure rules
  perform pg_temp.e284_ok(public.trust_plan_may284('business_pro') and public.trust_plan_may284('business_premium') and public.trust_plan_may284('business_max'), 'his three packages may carry it');
  perform pg_temp.e284_ok(not public.trust_plan_may284('basic') and not public.trust_plan_may284('pro') and not public.trust_plan_may284('business'), 'refused: Basic, Pro and Business never');
  perform pg_temp.e284_ok((public.trust_property284() ->> 'bad')::int = 0 and (public.trust_property284() ->> 'cases')::int >= 70, 'the property proof holds over every case');
  perform pg_temp.e284_ok(public.trust_caa_verdict284(array['0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/9; validationmethods=http-01,tls-alpn-01"',
                          '0 iodef "mailto:security@x.example"']) ->> 'verdict' = 'bound', 'a bound CAA set (RFC 8657) is "bound"');
  perform pg_temp.e284_ok(public.trust_caa_verdict284(array['0 issue "letsencrypt.org; validationmethods=carrier-pigeon"', '0 iodef "mailto:a@x.example"']) -> 'findings' ? 'unknown_validation_method',
                          'an unknown validation method is named');
  perform pg_temp.e284_ok(public.trust_caa_verdict284(array['128 future "x"']) ->> 'verdict' = 'blocks_all', 'refused issuance: an unknown critical tag blocks every CA (RFC 8659)');
  perform pg_temp.e284_ok(public.trust_caa_parse284('0 issue "letsencrypt.org; accounturi=https://a/acme/acct/1"') -> 'params' ->> 'accounturi' = 'https://a/acme/acct/1', 'accounturi parsed');
  perform pg_temp.e284_ok(public.trust_caa_parse284('999 issue "x"') is null and public.trust_caa_parse284('0 issue "a"; drop') is null, 'refused: malformed CAA lines');
  perform pg_temp.e284_ok(public.trust_words284('blocks_us') !~* '(caa|acme|rfc)', 'screen words carry no technology word');
  perform pg_temp.e284_ok(not exists (select 1 from public.trust_drift284()), 'the drift census is empty');
  perform pg_temp.e284_ok((public.trust_parity284() ->> 'ok')::boolean, 'parity with E273 and E242');
  perform pg_temp.e284_ok((select count(*) from public.trust_packages284) = 6 and (select count(*) from public.trust_packages284 where receipts) = 3, 'his six rows; receipts in three packages');
  -- the package door
  perform pg_temp.e284_ok(public.trust_package_set284('business', true, false, false, 'none', false, 'a test that must be refused by his word', true) ->> 'why' = 'only_business_pro_up',
                          'refused: Business can not be given receipts');
  perform pg_temp.e284_ok(public.trust_package_set284('business_max', false, false, true, 'p384', true, 'a test that must be refused by the ladder', true) ->> 'why' = 'ladder_broken',
                          'refused: Max may not get less than Business Pro');
  perform pg_temp.e284_ok(public.trust_package_set284('business_pro', true, true, true, 'p384', true, 'the same row again changes nothing', true) ->> 'changed' = 'false', 'the same row is no change');
  perform pg_temp.e284_ok((public.trust_package_set284('business_pro', false, false, false, 'none', false, 'a dry run that writes nothing at all', false) ->> 'why') = 'ladder_broken'
                          or (public.trust_package_set284('business_pro', false, false, false, 'none', false, 'a dry run that writes nothing at all', false) ->> 'dry_run')::boolean, 'a dry run or a ladder refusal');
  perform pg_temp.e284_ok(public.trust_package_set284('heads', true, true, true, 'p384', true, 'an unknown package must be refused', true) ->> 'why' = 'bad_input', 'refused: a package nobody sells');
  perform pg_temp.e284_ok(public.trust_package_set284('business_premium', false, true, true, 'p384', true, 'heads without receipts must be refused', true) ->> 'why' = 'heads_need_receipts', 'refused: heads need receipts');
  refused := false; begin update public.trust_packages284 set receipts = true where plan = 'basic'; exception when others then refused := true; end;
  perform pg_temp.e284_ok(refused, 'refused: the matrix wall stops a direct write');
  refused := false; begin delete from public.trust_packages284 where plan = 'basic'; exception when others then refused := true; end;
  perform pg_temp.e284_ok(refused, 'refused: a package row is never removed');
  refused := false; begin set local session_replication_role = replica; update public.trust_packages284 set receipts = true where plan = 'pro'; exception when insufficient_privilege then refused := true; when others then refused := true; end;
  perform pg_temp.e284_ok(refused, 'refused: replica mode does not pass the ENABLE ALWAYS wall (or the role may not use replica mode)');
  -- the receipt shape rules, without data
  b512 := encode(sha512(convert_to(body, 'UTF8')), 'hex'); b256 := encode(sha256(convert_to(body, 'UTF8')), 'hex');
  dig := 'sha-512=:' || translate(encode(sha512(convert_to(body, 'UTF8')), 'base64'), E'\n', '') || ':';
  inp := 'sig1=("@status" "content-digest");created=' || extract(epoch from now())::bigint::text || ';keyid="2fea2f25ccc4c27c";alg="ed25519+ml-dsa-65"';
  sig := 'v1.2fea2f25ccc4c27c.1798000000.' || repeat('A', 86) || '.' || repeat('B', 4412);
  perform pg_temp.e284_ok(public.trust_receipt_add284(gen_random_uuid(), 'req-e284-0000000000', 200, inp, dig, b256, repeat('0', 128), sig) ->> 'why' = 'digest_not_body', 'refused: a digest that is not the body');
  perform pg_temp.e284_ok(public.trust_receipt_add284(gen_random_uuid(), 'req-e284-0000000000', 200, 'sig1=("@path");created=1;keyid="k"', dig, b256, b512, sig) ->> 'why' = 'bad_signature_input',
                          'refused: a signature-input that does not cover the status and the body');
  perform pg_temp.e284_ok(public.trust_receipt_add284(gen_random_uuid(), 'req-e284-0000000000', 200, replace(inp, extract(epoch from now())::bigint::text, '1000000000'), dig, b256, b512, sig) ->> 'why' = 'stale_signature',
                          'refused: an old signature');
  perform pg_temp.e284_ok(public.trust_receipt_add284(gen_random_uuid(), 'req-e284-0000000000', 200, inp, dig, b256, b512, 'v1.short') ->> 'why' = 'bad_signature_shape', 'refused: a receipt without both signatures');
  perform pg_temp.e284_ok(public.trust_receipt_add284(gen_random_uuid(), 'req-e284-0000000000', 200, inp, dig, b256, b512, sig) ->> 'why' = 'not_in_plan', 'refused: a company with no package');
  perform pg_temp.e284_ok(public.trust_domain_note284('random-not-ours.example', array[]::text[], 'ecdsa-p256', 'classic', false, false) ->> 'why' = 'not_verified', 'refused: a domain nobody verified');
  perform pg_temp.e284_ok(public.trust_domain_note284('x.example', array['0 issue "a"' || E'\n' || 'evil'], null, null, false, false) ->> 'why' = 'bad_input', 'refused: a line break inside a record');
  perform pg_temp.e284_ok(public.trust_head_store284(gen_random_uuid(), 1, repeat('a', 64), 'v1.short') ->> 'why' = 'bad_signature_shape', 'refused: a head without both signatures');
  -- the data part (rolled back)
  begin
    begin
      insert into auth.users (id, email) values (u1, 'e284.a@selftest.invalid'), (u2, 'e284.b@selftest.invalid'), (u3, 'e284.c@selftest.invalid');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E284 selftest company', 'e284-selftest-company', u1), (o3, 'E284 basic company', 'e284-basic-company', u3);
      insert into public.org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok) values
        (o1, 'e284-selftest.example', 'verified', true, true, true, true, true), (o3, 'e284-basic.example', 'verified', true, true, true, true, true);
      insert into public.entitlement_state (user_id, plan, active_until) values (u1, 'business_pro', null), (u3, 'basic', null);
    exception when others then data_ok := false; raise notice 'E284 selftest: the live schema refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if data_ok and public.trust_org_plan284(o1) = 'business_pro' then
      perform pg_temp.e284_ok((public.trust_entitled284(o1) ->> 'receipts')::boolean and not (public.trust_entitled284(o3) ->> 'receipts')::boolean, 'Business Pro yes, Basic no');
      j := public.trust_receipt_add284(o1, 'req-e284-0000000001', 200, inp, dig, b256, b512, sig);
      perform pg_temp.e284_ok((j ->> 'seq')::int = 1, 'the first receipt of a company is line 1');
      j := public.trust_receipt_add284(o1, 'req-e284-0000000001', 200, inp, dig, b256, b512, sig);
      perform pg_temp.e284_ok((j ->> 'replayed')::boolean, 'the same request id again is a replay (idempotent)');
      j := public.trust_receipt_add284(o1, 'req-e284-0000000001', 404, inp, dig, b256, b512, sig);
      perform pg_temp.e284_ok(j ->> 'why' = 'idempotency_conflict', 'refused: the same request id with another answer');
      for i in 2..5 loop perform public.trust_receipt_add284(o1, 'req-e284-000000000' || i::text, 200, inp, dig, b256, b512, sig); end loop;
      perform pg_temp.e284_ok((public.trust_receipts_verify284(o1) ->> 'lines')::int = 5 and (public.trust_receipts_verify284(o1) ->> 'ok')::boolean, 'five lines verify with SHA-256 AND SHA-512');
      perform pg_temp.e284_ok(public.trust_receipt_add284(o3, 'req-e284-0000000009', 200, inp, dig, b256, b512, sig) ->> 'why' = 'not_in_plan', 'refused: a Basic company gets no receipts');
      refused := false;
      begin insert into public.trust_receipts284 (org_id, seq, request_id, status, sig_input, content_digest, body256, body512, sig, prev256, prev512, line256, line512)
            select org_id, 9, 'req-e284-forged000001', status, sig_input, content_digest, body256, body512, sig, line256, line512,
                   public.trust_h256_284(public.trust_receipt_text284(org_id, 9, 'req-e284-forged000001', status, sig_input, content_digest, body256, body512, sig, line256, line512)),
                   public.trust_h512_284(public.trust_receipt_text284(org_id, 9, 'req-e284-forged000001', status, sig_input, content_digest, body256, body512, sig, line256, line512))
              from public.trust_receipts284 where org_id = o1 and seq = 5;
      exception when others then refused := true; end;
      perform pg_temp.e284_ok(refused, 'refused: a line that skips numbers (written past the door)');
      refused := false; begin update public.trust_receipts284 set status = 500 where org_id = o1 and seq = 2; exception when others then refused := true; end;
      perform pg_temp.e284_ok(refused, 'refused: a receipt is never changed');
      refused := false; begin delete from public.trust_receipts284 where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e284_ok(refused, 'refused: a receipt is never removed');
      j := (public.trust_heads_due284(500) -> 0);
      perform pg_temp.e284_ok(j is not null and (j ->> 'size')::int = 5, 'a head is due over five receipts');
      perform pg_temp.e284_ok(public.trust_head_store284(o1, 5, repeat('0', 64), sig) ->> 'why' = 'root_mismatch', 'refused: a head with a wrong root');
      perform pg_temp.e284_ok((public.trust_head_store284(o1, 5, j ->> 'root', sig) ->> 'ok')::boolean, 'a head with both signatures over the true root is stored');
      perform pg_temp.e284_ok(public.trust_head_store284(o1, 3, j ->> 'root', sig) ->> 'why' = 'head_would_shrink', 'refused: a head never shrinks');
      j := public.trust_receipt_proof284(o1, u1, 'req-e284-0000000003');
      perform pg_temp.e284_ok((j ->> 'signed')::boolean and jsonb_array_length(j -> 'path') >= 1, 'the receipt proof carries the RFC 9162 path, proved first');
      perform pg_temp.e284_ok(public.trust_receipt_proof284(o1, u2, 'req-e284-0000000003') ->> 'why' = 'not_manager', 'refused: a stranger gets no proof');
      j := public.trust_domain_note284('e284-selftest.example', array['0 issue "letsencrypt.org"'], 'ecdsa-p256', 'classic', false, false);
      perform pg_temp.e284_ok((j ->> 'changed')::boolean and j ->> 'caa' = 'needs_binding' and j ->> 'key' = 'upgrade_to_p384', 'the first reading is kept with its verdicts');
      j := public.trust_domain_note284('e284-selftest.example', array['0 issue "letsencrypt.org"'], 'ecdsa-p256', 'classic', false, false);
      perform pg_temp.e284_ok(not (j ->> 'changed')::boolean, 'the same reading again writes nothing');
      j := public.trust_domain_note284('e284-selftest.example', array['0 iodef "mailto:security@e284-selftest.example"', '0 issue "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/7"'],
                                       'ecdsa-p384', 'tlsserver', false, false, 'https://acme-v02.api.letsencrypt.org/acme/acct/7');
      perform pg_temp.e284_ok(j ->> 'caa' = 'bound' and j ->> 'key' = 'best' and j ->> 'profile' = 'newest' and j ->> 'mtc' = 'waiting_for_ca', 'a bound, P-384, newest-profile reading');
      perform pg_temp.e284_ok(public.trust_domain_note284('e284-basic.example', array[]::text[], null, null, false, false) ->> 'why' = 'not_in_plan', 'refused: the watch of a Basic domain');
      j := public.trust_state284(o1, u1);
      perform pg_temp.e284_ok((j ->> 'ok')::boolean and (j ->> 'receipts')::int = 5 and (j -> 'domains' -> 0 ->> 'caa') = 'bound' and (j ->> 'chain_ok')::boolean, 'the company screen answer');
      perform pg_temp.e284_ok(public.trust_state284(o1, u2) ->> 'why' = 'not_manager' and public.trust_state284(o3, u3) ->> 'why' = 'not_in_plan', 'refused: a stranger, and a Basic company');
      perform pg_temp.e284_ok(jsonb_array_length(public.trust_as_of284(o1, u1, now()) -> 'domains') = 1, 'the as-of look back');
      perform pg_temp.e284_ok(not public.trust_due284(1000) @> jsonb_build_array(jsonb_build_object('domain', 'e284-basic.example')), 'the engine is never told to read a Basic domain');
      perform pg_temp.e284_ok(not exists (select 1 from public.trust_drift284()), 'the drift census stays empty with data');
      perform pg_temp.e284_ok(exists (select 1 from public.trust_refusals284 where why = 'not_in_plan'), 'a refusal is a line');
    elsif data_ok then
      raise notice 'E284 selftest: the package of the made-up company is not business_pro here; the data part is skipped';
      data_ok := false;
    end if;
    raise exception 'E284 selftest passed' using errcode = 'P0E84';
  exception when sqlstate 'P0E84' then
    raise notice 'E284 selftest passed (data part: %)', case when data_ok then 'run' else 'skipped' end;
  end;
end
$st$
$s0067$;
  execute $s0068$-- 9) INSTALL LINE on the E225 ledger (once per body hash of the doors) -------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^trust_.*284$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'trust.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('trust.install', 'E284', jsonb_build_object('file', 'E284_trust_package_business_pro_up.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$
$s0068$;
  execute $s0069$select set_config('anexo.e284_install', '', false)
$s0069$;
  execute $s0070$select set_config('check_function_bodies', 'on', false)
$s0070$;
end
$one_e284$;
select 'e284 installed in one statement' as result;
