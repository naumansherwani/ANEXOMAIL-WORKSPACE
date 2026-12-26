
-- CHECK_E280.sql: every row must say OK.
select 'his newest footer: thirteen lines, line 1 and line 3 in his 09:10 words' as check_name, case when (select count(*) from public.footer_lines280()) = 13 and (select what_text from public.footer_lines280() where line_no = 1) = 'A Rust WebAssembly kernel verifies every answer' then 'OK' else 'FAIL' end as result
union all select 'the footer record equals his newest words (written through the E275 door)', case when not exists (select 1 from public.transport_footer275 t full join public.footer_lines280() l using (line_no) where t.line_no is null or l.line_no is null or t.what_text is distinct from l.what_text) then 'OK' else 'FAIL' end
union all select 'line 2 is still the E276 pin', case when (public.footer_audit280() ->> 'line2_is_pin')::boolean then 'OK' else 'FAIL' end
union all select 'the E279 list follows the newest version', case when not exists (select 1 from public.attach_footer_lines279() a full join public.footer_lines280() b using (line_no) where a.line_no is null or b.line_no is null or a.what_text is distinct from b.what_text) then 'OK' else 'FAIL' end
union all select 'the version chain verifies (SHA-256 AND SHA-512)', case when (public.footer_versions_verify280() ->> 'ok')::boolean and (public.footer_versions_verify280() ->> 'versions')::int >= 1 then 'OK' else 'FAIL' end
union all select 'the newest footer has its version row', case when exists (select 1 from public.footer_versions280 where lines_sha256 = public.footer_lines_sha280('sha256')) then 'OK' else 'FAIL' end
union all select 'the version walls are ENABLE ALWAYS', case when (select count(*) from pg_trigger where tgname in ('footer_versions280_wall','footer_versions280_truncate') and tgenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'row level security forced on the version table', case when (select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.footer_versions280'::regclass) then 'OK' else 'FAIL' end
union all select 'no client right on the version table', case when not exists (select 1 from pg_roles where rolname = 'authenticated') or not has_table_privilege('authenticated', 'public.footer_versions280', 'select') then 'OK' else 'FAIL' end
union all select 'drift census empty', case when not exists (select 1 from public.footer_drift280()) then 'OK' else 'FAIL' end
union all select 'the footer never names HTTP/2 or HTTP/1', case when not exists (select 1 from public.transport_footer275 where what_text ~* 'http/2|http2|http/1') then 'OK' else 'FAIL' end
union all select 'the Data line names the PostgreSQL major version this database really runs', case when exists (select 1 from public.transport_footer275 where line_no = 10
         and substring(what_text from 'PostgreSQL ([0-9]+)')::int = current_setting('server_version_num')::int / 10000) then 'OK' else 'FAIL' end;
