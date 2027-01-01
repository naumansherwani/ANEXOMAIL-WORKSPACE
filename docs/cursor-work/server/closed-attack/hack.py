# AW-CLOSED-COUNTRIES, SANDBOX ONLY: somebody from a closed country tries every door of the real engine with the real SQL E296 behind it.
import json, os, re, sys, subprocess, threading, time, secrets, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
BASE, DB, D = "http://127.0.0.1:3200", sys.argv[1], sys.argv[2]; T0 = time.time(); bad = n = ip = 0; asked = []
class Pay(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); asked.append(b) if "intent_id" in b else 0
        d = json.dumps({"probe": True, "way": "mesh"} if b.get("wimse_probe") else {"url": "https://polar.sh/checkout/polar_c_" + b.get("intent_id", "").replace("-", ""), "checkout_id": "co_" + b.get("intent_id", "").replace("-", "")}).encode()
        self.send_response(200); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d)
threading.Thread(target=ThreadingHTTPServer(("127.0.0.1", 54340), Pay).serve_forever, daemon=True).start()
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def rpc(p, inp, tok=None, net=None):
    global ip; ip += 1
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16), "x-forwarded-for": net or f"10.{ip // 60000}.{ip // 250 % 250}.{ip % 250}", "user-agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/143.0 Safari/537.36"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + "/rpc/" + p, method="POST", headers=h, data=json.dumps({"input": inp}).encode())
    try: x = urllib.request.urlopen(r, timeout=30); s, t = x.status, x.read().decode(); rpc.sig = x.headers.get("x-ax-sig")
    except urllib.error.HTTPError as e: s, t = e.code, e.read().decode(errors="replace"); rpc.sig = e.headers.get("x-ax-sig")
    try: j = json.loads(t)
    except Exception: j = {}
    return s, (j.get("result") or {}).get("data", j) if "result" in j else j.get("data", j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:400]))
SAY = "not available"; key = lambda: secrets.token_hex(32); auth = lambda w: sum(l.startswith(w + " ") for l in open(D + "/auth.log")) if os.path.exists(D + "/auth.log") else 0
flows = lambda: int(sql("select count(*) from public.signup_flows295")); intents = lambda: int(sql("select count(*) from public.billing_intents"))
DOCS = {k: {"version": v["version"], "sha256": v["sha256"]} for k, v in json.loads(sql("select public.agree_now297()")).items()}
ME = {"agree": DOCS, "plan": "business", "cycle": "monthly", "person": "Sara Khan", "company": "Test Roofing Ltd", "email": "a@roof.test.example", "country": "PK", "zone": "Asia/Karachi"}

# the visitor before any account
f0 = flows()
for w, x in (("a closed country", {"country": "IL"}), ("a closed country in small letters", {"country": " sy "}), ("a closed clock behind an open country", {"country": "GB", "zone": "Asia/Kabul"}), ("the clock of Jerusalem behind an open country", {"country": "GB", "zone": "Asia/Jerusalem"}),
             ("the clock written in other letters", {"country": "GB", "zone": "ASIA/PYONGYANG"}), ("an address of a closed country", {"email": "a@firma.co.il"}), ("an address with a dot at its end", {"email": "a@firma.sy."})):
    s, d, r = rpc("signup.open", {"key": key(), **ME, **x}); t(s in (400, 403) and flows() == f0 and "P0E96" not in r, "Create your workspace: " + w, (s, r))
s, d, r = rpc("signup.open", {"key": key(), **ME, "country": "PS", "zone": "Asia/Jerusalem", "email": "a@firma.ps"}); t(s == 200 and flows() == f0 + 1, "a visitor of Palestine comes in, with the clock of Jerusalem too", (s, r))
s, d, r = rpc("signup.open", {"key": key(), **ME, "email": "b@roof.test.example"}); t(s == 200, "a visitor of Pakistan comes in", (s, r))
i0 = intents(); G = {"product_key": "POLAR_PRODUCT_PLAN_BUSINESS_MONTHLY", "return_to": "/auth"}
for w, x in (("a closed clock", {"zone": "Asia/Damascus"}), ("a closed address", {"email": "x@firma.af"}), ("a closed country", {"country": "KP"})):
    s, d, r = rpc("billing.guestIntent", {**G, **x}); t(s == 403 and SAY in r and intents() == i0 and not asked, "a payment without an account: " + w, (s, r))
s, d, r = rpc("billing.guestIntent", {**G, "zone": "Asia/Karachi"}); t(s == 200 and "polar.sh" in r, "an open visitor gets the payment page", (s, r)); t(bool(rpc.sig), "the answer that carries the payment address is signed"); rpc("billing.guestIntent", {**G, "zone": "Asia/Damascus"}); t(bool(rpc.sig), "the refusal is signed too"); asked.clear()

s, d, r = rpc("signup.plans", {}); w = json.loads(sql("select public.closed_state296()")); t(d.get("closed") == {"countries": ["AF", "IL", "KP", "SY"], "sha256": w["head256"], "sha512": w["head512"]} and len(w["head512"]) == 128, "the page gets the closed list and both its hashes inside the signed answer", (s, d.get("closed")))

# the sign-up
UP = {"password": "Horse-9-Batt", "legal_name": "Sara Khan", "display_name": "Khan", "recovery_kind": "other_email", "agree": DOCS, "recovery_email": "sara@home.test.example", "preferences": {}, "signals": {}, "country_iso2": "PK", "zone": "Asia/Karachi"}
a0 = auth("signup")
for w, x in (("a closed country", {"country_iso2": "SY"}), ("no country at all", {"country_iso2": ""}), ("a country that is no country", {"country_iso2": "Israel"}), ("a closed clock", {"zone": "Asia/Tel_Aviv"}), ("a second address of a closed country", {"recovery_email": "s@walla.co.il"})):
    s, d, r = rpc("auth.signup", {"email": "new1@anexomail.com", **UP, **x}); t(s in (400, 403) and auth("signup") == a0, "sign-up: " + w + ", and no account is made", (s, r))
b = {"email": "new1@anexomail.com", **UP}; b.pop("country_iso2"); s, d, r = rpc("auth.signup", b); t(s == 400 and auth("signup") == a0, "sign-up: a made-up browser that leaves the country out", (s, r))
P = {"email": "pal@anexomail.com", **UP, "country_iso2": "ps", "zone": "Asia/Jerusalem"}; rpc("auth.signup", P); c = re.findall(r"code is (\d{6})", open(D + "/box.jsonl").read())[-1] # the code of the recovery inbox (SQL E297)
s, d, r = rpc("auth.signup", {**P, "recovery_code": c}); t(s == 200 and sql("select country_iso2 from public.account_profiles where email = 'pal@anexomail.com'") == "PS", "an open account is made and carries its country from the first second", (s, r))
PAL = d.get("token")

# an account that already stood there
L = {"password": "Horse-9-Batt"}
s, d, r = rpc("auth.login", {"email": "sara@anexomail.com", **L}); t(s == 200 and d.get("token"), "an open account signs in", (s, r)); SARA = d.get("token"); rt = d.get("refresh_token")
s, d, r = rpc("auth.refresh", {"refresh_token": rt}); t(s == 200 and d.get("token"), "and stays signed in", (s, r))
s, d, r = rpc("auth.login", {"email": "none@anexomail.com", **L}); t(s == 200, "an account that never said its country is not locked out", (s, r)); NONE = d.get("token")
o0 = auth("logout"); s, d, r = rpc("auth.login", {"email": "shut@anexomail.com", **L}); t(s == 403 and "h." not in r and "rt_" not in r and auth("logout") == o0 + 1, "an account of a closed country signs in: no key leaves, its session is ended", (s, r))
t("Your data is kept" in r and "resolved@anexomail.com" in r and "Israel" not in r, "it is told in plain words where to write", r)
s, d, r = rpc("auth.recovery.password", {"email": "shut@anexomail.com", **L}); t(s == 403 and "h." not in r, "the lost device road", (s, r))
s, d, r = rpc("auth.recovery.redeem", {"email": "shut@anexomail.com", "code": "AAAA-BBBB"}); t(s == 403 and "h." not in r, "a recovery code, the same road a passkey takes", (s, r))
s, d, r = rpc("auth.recovery.redeem", {"email": "sara@anexomail.com", "code": "AAAA-BBBB"}); t(s == 200, "the same road for an open account", (s, r))
s, d, r = rpc("auth.refresh", {"refresh_token": "rt_shut_" + "a" * 32}); t(s == 401 and "h." not in r, "somebody who was still signed in is out at the next renewal", (s, r))
import base64; SHUT = "h." + base64.urlsafe_b64encode(json.dumps({"sub": "5c000000-0000-4000-8000-000000000002", "email": "shut@anexomail.com", "session_id": "5c000000-0000-4000-8000-0000000000aa"}).encode()).rstrip(b"=").decode() + ".s"
i0 = intents(); s, d, r = rpc("billing.intent", G, SHUT); t(s == 403 and SAY in r and intents() == i0 and not asked, "and pays nothing with the hour he still has", (s, r))

# an open account tries to become one of a closed country, or to bring one in
for w, p, x in (("its country", "signx.country.set", {"country_iso2": "KP"}), ("a closed number under an open country", "signx.phones.add", {"e164": "+972501234567", "country_iso2": "PS"}), ("a closed country beside an open number", "signx.phones.add", {"e164": "+923001234567", "country_iso2": "SY"}), ("the number with 00", "signx.phones.add", {"e164": "0093701234567", "country_iso2": "PK"})):
    s, d, r = rpc(p, x, NONE); t(s == 403 and SAY in r, "changed later: " + w, (s, r))
s, d, r = rpc("signx.phones.add", {"e164": "+970591234567", "country_iso2": "PS"}, PAL or NONE); t(s == 200, "a number of Palestine is taken", (s, r))
s, d, r = rpc("signx.country.set", {"country_iso2": "GB"}, NONE); t(s == 200 and sql("select country_iso2 from public.account_profiles where email = 'none@anexomail.com'") == "GB", "an open country is taken", (s, r))
t("not_available_in_this_country" in sql("set role service_role; update public.account_profiles set country_iso2 = 'IL' where email = 'sara@anexomail.com'"), "the engine's own database key writes past the door", sql("set role service_role; update public.account_profiles set country_iso2 = 'IL' where email = 'sara@anexomail.com'"))

# the numbers and the day
q = sql("select coalesce(sum(n), 0) from public.closed_refusals296"); t(int(q) >= 12, "the refusals are counted", q)
t(sql("select count(*) from public.closed_refusals296 r where to_jsonb(r)::text ~* '(roof|sara|shut|@|10\\.)'") == "0", "the counts name nobody")
codes = [rpc("signup.open", {"key": key(), **ME, "country": "IL"}, net="203.0.113.9")[0] for _ in range(60)]; t(429 in codes, "a flood from one network is slowed", codes[-3:])
open(D + "/no296", "w").close(); s, d, r = rpc("auth.login", {"email": "sara@anexomail.com", **L}); t(s == 200, "the engine installed before the SQL locks nobody out", (s, r)); s, d, r = rpc("signup.open", {"key": key(), **ME, "country": "IL"}); t(s == 403, "and its own rule already says no", (s, r)); os.remove(D + "/no296")
time.sleep(max(0, 75 - (time.time() - T0))); t(sql("select count(*) from public.org_system_ledger225 where kind = 'closedcountries.day'") == "1" and sql("select count(*) from public.closed_drift296()") == "0", "the engine wrote the line of the day, and no wall is open")
lg = open(D + "/engine.log").read(); t(L["password"] not in lg and "shut@" not in lg, "the engine's own log names nobody")
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
