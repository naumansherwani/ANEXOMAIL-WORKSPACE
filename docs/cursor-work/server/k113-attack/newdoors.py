# K11.3.D hacker run (his 28 Dec 2026 11:13 "BALAY HUMLA BHI KERO JAISE DUNIYA KE SAB SE DANGEROUS HACKERS HUMLA KERTE HAIN" and 11:35 "HACKER KI TARAH KERO").
# The REAL engine program is attacked over its own HTTP door. PASS = the attack was refused. Usage: newdoors.py <standin log> <scratch db>
import json, subprocess, sys, http.client, secrets
from concurrent.futures import ThreadPoolExecutor
LOG, DB = sys.argv[1], sys.argv[2]
out = []
def say(ok, name, seen): out.append(ok); print(("PASS" if ok else "FAIL"), "|", name, "|", str(seen)[:200], flush=True)
def ask(proc, body=None, tok=None, ip="198.51.100.1", raw=None, method="POST", path=None, extra=None, t=40):
    c = http.client.HTTPConnection("127.0.0.1", 3200, timeout=t)
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16)}
    if ip: h["x-forwarded-for"] = ip
    if tok: h["authorization"] = "Bearer " + tok
    h.update(extra or {})
    c.request(method, path or "/rpc/" + proc, raw if raw is not None else json.dumps({"input": body}), h)
    r = c.getresponse(); d = r.read().decode(errors="replace"); return r.status, d, {k.lower(): v for k, v in r.getheaders()}
def q(sql): return subprocess.run(["su", "postgres", "-c", f"psql -X -At -d {DB}"], input=sql, capture_output=True, text=True).stdout.strip()
def log(): return open(LOG).read()

F = ["admin.health", "admin.heal", "admin.storage", "admin.incidents", "admin.monitoring", "admin.logs", "admin.reports", "admin.generateReport", "admin.diagnostics", "admin.runDiagnostics",
     "perf.dashboard", "perf.budgets", "perf.prefetch", "perf.search", "perf.devices", "perf.regressions"]
I = ["account.integrity.identity." + x for x in ("hold", "gate", "evasion", "domain")]
r = {p: ask(p, {})[0] for p in F + I}; say(set(r.values()) == {401}, "A1 every private door without a sign-in", r)
r = {p: ask(p, {}, tok="garbage")[0] for p in F + I}; say(set(r.values()) == {401}, "A2 every private door with a made-up token", set(r.values()))
b4 = log(); r = {p: ask(p, {"_user": "11111111-1111-4111-8111-111111111111", "user_id": "11111111-1111-4111-8111-111111111111"}, tok="cust") for p in F}
new = log()[len(b4):]
say({v[0] for v in r.values()} == {403}, "A3 a customer asks the founder-only doors and names the founder's id", {v[0] for v in r.values()})
say("289" not in new and "admin_" not in new, "A4 for that customer nothing of the admin tables was even read", "no admin read")
r = [ask("x", {}, tok="cust", path=p)[0] for p in ("/rpc/ADMIN.health", "/rpc/admin.health%00", "/rpc/admin.health%2f", "/rpc/admin..health", "/rpc/%61dmin.health", "/rpc/admin.health?x=/perf.dashboard")]
say(all(s in (400, 403, 404) for s in r), "A5 look-alike names of a door", r)
b4 = log(); me, other = "22222222-2222-4222-8222-222222222222", "11111111-1111-4111-8111-111111111111"
for p, i in ((I[0], {"decision": "approve", "account_id": me}), (I[1], {"mode": "open"}), (I[2], {"mode": "allow"}), (I[3], {"domain": "x.com"})): ask(p, {**i, "p_actor": other, "_user": other, "actor": other}, tok="cust")
sent = [json.loads(l.split(" ", 2)[2]) for l in log()[len(b4):].splitlines() if l.startswith("RPC identity_")]
say(len(sent) == 4 and all(x["p_actor"] == me for x in sent), "A6 a customer names the founder as the one who decides: the database is told his OWN id (SQL E70 then refuses him)", [x["p_actor"][:8] for x in sent])

s, d, h = ask("admin.health", {}, tok="foun"); say(s == 200 and "x-ax-sig" in h, "B1 the founder's own check works and is signed", (s, h.get("x-ax-sig", "")[:24]))
with ThreadPoolExecutor(20) as ex: rs = [x[0] for x in ex.map(lambda _: ask("admin.runDiagnostics", {}, tok="foun"), range(20))]
n = q("select count(*) from admin_diagnostic_runs"); c = q("select count(*) from admin_proof_chain289")
say(rs.count(200) == 1 and rs.count(429) == 19 and n == "1" and c == "1", "B2 twenty proof packs at the same moment: one is kept, nothing half-written", (rs.count(200), rs.count(429), n, c))
say("true" in q("select public.admin_proof_verify289('11111111-1111-4111-8111-111111111111'::uuid)::text").lower(), "B3 the kept pack verifies (SHA-256 AND SHA-512)", "chain ok")
for name, w in (("B4 SQL text in the log search", "' or 1=1; drop table admin_logs;--"), ("B5 API text in the log search", "x),user_id.neq.1&select=*"), ("B6 every letter pattern", "%_%\\")):
    s, d, _ = ask("admin.logs", {"level": "", "q": w}, tok="foun"); say(s in (200, 400) and "error:" not in d.lower() and "syntax" not in d.lower(), name, (s, d[:80]))
say(q("select to_regclass('public.admin_logs') is not null") == "t", "B7 the log table still stands", "there")
r = [ask("admin.monitoring", {"hours": x}, tok="foun")[0] for x in (-5, 10**18, "1&x=1", [], {"a": 1})]; say(set(r) == {200}, "B8 odd hours are cut to the allowed range", r)
r = [ask("admin.heal", {"key": k}, tok="foun")[0] for k in ("../../etc/passwd", "http://169.254.169.254/", "database;ls", "", None, ["mx"])]; say(set(r) == {404}, "B9 a check name can not name a host, a file or a command", r)

def rep(m="x failed", ip="203.0.113.5", **k): return ask("fault.report", {"kind": "js_error", "message": m, **k}, ip=ip)
s, d, h = rep("fail for ali@acme.com token eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N", route="/join?token=SECRET99", severity="critical", user_id="u1", recording_url="https://r/1")
say(s == 200 and json.loads(d)["result"]["data"] == {"kept": True} and "x-ax-sig" in h, "C1 a page fault is kept; the stranger learns only that", (s, d[:80]))
kept = q("select to_jsonb(g)::text from glitch_events g order by 1 desc limit 5") or q("select to_jsonb(g)::text from glitch_log g limit 5")
last = log().splitlines()[-1]
say(all(x not in last + kept for x in ("SECRET99", "ali@acme", "eyJhb", "u1\"", "https://r/1")) and "critical" not in last, "C2 no address, token, person or critical alarm got through", last[:150])
r = [rep(ip="203.0.113.6")[0] for _ in range(40)]; say(r.count(200) <= 20 and r[-1] == 429, "C3 one address floods", (r.count(200), r.count(429)))
r = [rep(ip=f"9.9.{i}.1, 203.0.113.7")[0] for i in range(40)]; say(r.count(200) <= 20 and r[-1] == 429, "C4 a typed-in false address in front does not help", (r.count(200), r.count(429)))
r = [rep(ip=f"2001:db8:5:6::{i:x}")[0] for i in range(1, 41)]; say(r.count(200) <= 20 and r[-1] == 429, "C5 one IPv6 home with a new address each time", (r.count(200), r.count(429)))
bad = [b'{"input":', b"[]", b'{"input":[1,2]}', b'{"input":{"kind":{"a":1},"message":["x"]}}', b'{"input":{"kind":"js_error","message":"\\u0000"}}', b"\xff\xfe", b'{"input":' + b"[" * 5000 + b"]" * 5000 + b"}"]
r = [ask("fault.report", raw=x, ip=f"198.51.100.{20+i}")[0] for i, x in enumerate(bad)]; say(all(400 <= s < 500 for s in r), "C6 broken, empty and 5,000-deep bodies", r)
try: s = ask("fault.report", raw=b'{"input":{"kind":"js_error","message":"' + b"A" * 8_000_000 + b'"}}', ip="198.51.100.40")[0]
except Exception as e: s = type(e).__name__
say(s != 200, "C7 an 8 MB report", s)

r = [ask("billing.checkoutStatus", {"checkout_id": x}, ip="198.51.100.50") for x in ("../../users", "a/../../orders", "a%2f..%2forders", "a?x=1", "a\r\nX-A: 1", "", None, {"a": 1}, "a" * 5000)]
say({x[0] for x in r} == {400}, "D1 the checkout number can not steer the payment company's address", {x[0] for x in r})
r = [ask("billing.checkoutStatus", {"checkout_id": "abc"}, ip=f"2001:db8:7:8::{i:x}")[0] for i in range(1, 140)]; say(429 in r and r[-1] == 429, "D2 status asked without end from one IPv6 home", {x: r.count(x) for x in set(r)})
g = [ask("billing.guestIntent", {"product_key": "POLAR_PRODUCT_PLAN_BASIC_MONTHLY"}, ip=f"2001:db8:9:9::{i:x}")[0] for i in range(1, 12)]; say(g[-1] == 429, "D3 checkouts opened without end from one IPv6 home", g)
s, d, h = ask("billing.checkoutStatus", {"checkout_id": "../x"}, ip="198.51.100.61"); say("x-ax-sig" in h, "D4 a refusal is signed too", h.get("x-ax-sig", "none")[:24])
say(ask("admin.health", {}, method="GET", path="/rpc/admin.health")[0] == 401, "D5 the same door by GET without a sign-in", "401")
say(json.loads(ask("x", path="/rpc/health")[1]) is not None, "E1 the engine is alive after every attack", "alive")
print("FAILS:", out.count(False), "of", len(out))
sys.exit(1 if False in out else 0)
