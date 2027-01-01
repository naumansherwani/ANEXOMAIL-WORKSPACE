# SANDBOX ONLY. The attacker is a real signed-in person: the role "authenticated" with his own session claims, the way the web address of the database sees him.
import glob, json, re, subprocess, sys
DB = sys.argv[1]; n = bad = 0; ME, YOU = "a1000000-0000-4000-8000-000000000001", "a1000000-0000-4000-8000-000000000002"
def sql(q, f=None):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-XAtq", "-d", DB] + (["-v", "ON_ERROR_STOP=1", "-f", f] if f else ["-c", q]), capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def t(ok, what, got=""):
    global n, bad; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:400]), flush=True)
who = lambda role: f"set role {role}; select set_config('request.jwt.claims', '{json.dumps({'sub': ME, 'role': role})}', false); "
sql(f"insert into auth.users (id, email) values ('{ME}', 'me@anexomail.com'), ('{YOU}', 'you@anexomail.com') on conflict do nothing")
HEAVY = {"close somebody else's account": f"select public.account_deletion_request('{YOU}', 'x')", "a paid plan for nothing": f"select public.activate_paid_account('{ME}', 'business_max', 'x')", "lift my own block": f"select public.account_integrity_release('{ME}', '{ME}', 'x')",
  "use a reset token": "select public.consume_password_reset_token('x')", "write a line into the record of a company": f"select public.org_ledger_append('{YOU}', 'x', 'x', 'x', 'x', '{{}}')", "take a domain": f"select public.org_domain_add('{YOU}', 'x.example')"}
before = sum("permission denied" not in sql("begin; " + who("authenticated") + q + "; rollback") for q in HEAVY.values()); print(f"info | before E300 a signed-in browser reached {before} of {len(HEAVY)} heavy doors")
e = open("docs/cursor-work/sql/E300_browser_wall.sql").read(); open("/var/tmp/browseratk.sql", "w").write(e); subprocess.run(["chmod", "644", "/var/tmp/browseratk.sql"])
x = sql("", "/var/tmp/browseratk.sql"); t("E300 installed" in x and "ERROR" not in x, "the wall goes up", x)
for w, q in HEAVY.items():
    for role in ("authenticated", "anon"): x = sql("begin; " + who(role) + q + "; rollback"); t("permission denied" in x, f"refused for {role}: {w}", x)
N = lambda q: int(sql(q).splitlines()[-1]); D = "select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and "
t(N(D + "(has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE'))") == 0, "every function with the rights of the owner was tried: none opens")
C = "select count(*) from pg_class c, unnest(array['anon','authenticated']) r where c.relnamespace = 'public'::regnamespace and "
t(N(C + "c.relkind in ('r','p','v','m') and has_table_privilege(r, c.oid, 'SELECT,INSERT,UPDATE,DELETE,TRUNCATE')") == 0, "every table and view was tried: none opens"); t(N(C + "c.relkind = 'S' and has_sequence_privilege(r, c.oid, 'USAGE,SELECT,UPDATE')") == 0, "every number was tried: none opens")
# nothing of ours breaks: every door our code calls is still open to the key of the server
calls = set()
for f in glob.glob("server/rust/*.rs") + glob.glob("server/founder/src/*.rs") + glob.glob("server/routes/*.ts") + glob.glob("server/lib/*.ts") + glob.glob("server/org-witness/src/*.rs"):
    calls |= set(re.findall(r'(?:sb_rpc|\brpc|ask|call)(?:::<[^>]*>)?\(\s*"([a-z_0-9]{4,})"', open(f, errors="replace").read()))
have = set(sql("select distinct proname from pg_proc where pronamespace = 'public'::regnamespace").split()); ours = sorted(calls & have)
shut = [f for f in ours if N(f"select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = '{f}' and has_function_privilege('service_role', p.oid, 'EXECUTE')") == 0]
was = [f for f in shut if subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-XAtq", "-d", sys.argv[2] if len(sys.argv) > 2 else DB, "-c", f"select count(*) from pg_proc p where p.proname = '{f}' and has_function_privilege('service_role', p.oid, 'EXECUTE')"], capture_output=True, text=True, cwd="/").stdout.strip() != "0"]
print(f"info | doors our code calls and this database has: {len(ours)}; not open to the engine key before and after: {[f for f in shut if f not in was]}"); t(len(ours) > 300 and not was, "the engine keeps every door it had", was)
# later mistakes
for w, q, ask in (("a right given by hand", "grant execute on all functions in schema public to authenticated", D + "has_function_privilege('authenticated', p.oid, 'EXECUTE')"), ("tables given by hand", "grant select on all tables in schema public to anon", C + "c.relkind in ('r','v') and has_table_privilege(r, c.oid, 'SELECT')"),
    ("a right for everybody", "grant execute on function public.account_purge(uuid, boolean, boolean, boolean) to public", D + "has_function_privilege('anon', p.oid, 'EXECUTE')"), ("a new function by somebody who forgot", "create function public.zz_forgot() returns int language sql security definer as 'select 1'", D + "has_function_privilege('anon', p.oid, 'EXECUTE')")):
    x = sql(q); t("ERROR" in x or N(ask) == 0, "closed again in the same moment: " + w, x)
for w, q in (("the guard is dropped", "drop function public.browser_guard300() cascade"), ("the record is changed", "update public.browser_events300 set n = 0"), ("the engine reads the record", "set role service_role; select * from public.browser_events300"), ("the engine takes the wall down", "set role service_role; select public.browser_close300(null, false)")):
    x = sql(q); t("ERROR" in x, "refused: " + w, x)
x = sql("alter event trigger zz_browser_ddl300 disable; select string_agg(what, ';') from public.browser_drift300()"); t("sleeps" in x, "a guard put to sleep is named", x); x = sql("", "/var/tmp/browseratk.sql"); t("ERROR" not in x and sql("select count(*) from public.browser_drift300()") == "0", "a second run wakes it", x)
print(f"ATTACKS run={n} fail={bad}"); sys.exit(1 if bad else 0)
