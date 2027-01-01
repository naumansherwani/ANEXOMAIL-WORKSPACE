# AW-SIGNUP-FLOW, SANDBOX ONLY: a visitor goes from the price card to a working account through the real engine and the real SQL E295, and then the flow is attacked.
import json, os, sys, subprocess, threading, time, secrets, hashlib, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from concurrent.futures import ThreadPoolExecutor
BASE, DB, D = "http://127.0.0.1:3200", sys.argv[1], sys.argv[2]; bad = n = 0; ip = 0
SARA, THIEF, THIRD = ("5a000000-0000-4000-8000-00000000000%d" % i for i in (1, 2, 3))
asked, answer = [], {"url": None}
class Pay(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}")
        if b.get("wimse_probe"): o, st = {"probe": True, "way": "mesh"}, 200
        else:
            asked.append(b); st = 200; o = {"url": answer["url"] or "https://polar.sh/checkout/polar_c_" + b["intent_id"].replace("-", ""), "checkout_id": "co_" + b["intent_id"].replace("-", "")}
            if answer["url"] == "refuse": st, o = 409, {"error": "intent_not_open"}
        d = json.dumps(o).encode(); self.send_response(st); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d)
threading.Thread(target=ThreadingHTTPServer(("127.0.0.1", 54340), Pay).serve_forever, daemon=True).start()
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def rpc(p, inp, tok=None, net=None):
    global ip; ip += 1
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16), "x-forwarded-for": net or f"10.{ip // 60000}.{ip // 250 % 250}.{ip % 250}"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + "/rpc/" + p, method="POST", headers=h, data=json.dumps({"input": inp}).encode())
    try: x = urllib.request.urlopen(r, timeout=30); s, t, hd = x.status, x.read().decode(), x.headers
    except urllib.error.HTTPError as e: s, t, hd = e.code, e.read().decode(errors="replace"), e.headers
    try: j = json.loads(t)
    except Exception: j = {}
    rpc.sig = hd.get("x-ax-sig"); return s, (j.get("result") or {}).get("data", j) if "result" in j else j.get("data", j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:400]))
key = lambda: secrets.token_hex(32)
DOCS = {k: {"version": v["version"], "sha256": v["sha256"]} for k, v in json.loads(sql("select public.agree_now297()")).items()}
ME = {"agree": DOCS, "plan": "business", "cycle": "monthly", "person": "Sara Khan", "company": "Test Roofing Ltd", "email": "sara@roof.test.example", "country": "PK", "zone": "Asia/Karachi"}
def pay(intent, name, pence=None):
    x = sql(f"select public.billing_paid_confirm250('evt_{name}', i.id, null, 'ord_{name}', null, i.product_id, null, {pence if pence else '(i.amount_expected * 100)::bigint'}, 'GBP', now(), 'paid', 'live', 'arrived_via_event', 'attack') from public.billing_intents i where i.id = '{intent}'")
    try: return json.loads(x.splitlines()[-1])
    except Exception: print("PAY", x[:900]); raise
plan = lambda u: sql(f"select coalesce((select plan from public.entitlement_state where user_id = '{u}'), 'none')")

# the way of a customer
s, d, r = rpc("signup.plans", {}); t(s == 200 and len(d["plans"]) == 6 and all(c["pence"] > 0 for p in d["plans"] for c in p["cycles"]), "six plans with the prices of the price book", r); t(bool(rpc.sig), "the answer is signed", rpc.sig)
K = key(); s, d, r = rpc("signup.open", {"key": K, **ME}); t(s == 200 and d["step"] == "details", "Create your workspace is kept", r)
t(sql(f"select count(*) from public.signup_flows295 where key256 = '{hashlib.sha256(K.encode()).hexdigest()}'") == "1" and K not in open(D + "/standin.log").read(), "only hashes of his key reach the database")
s, c1, r = rpc("signup.checkout", {"key": K}); t(s == 200 and c1["url"].startswith("https://polar.sh/checkout/") and len(c1["token"]) >= 32, "the payment page opens", r)
I = asked[-1]["intent_id"]; t(asked[-1] == {"intent_id": I, "return_to": "/signup", "email": ME["email"]}, "the payment engine hears the order, the way back and his address, no price", asked[-1])
s, c2, r = rpc("signup.checkout", {"key": K}); t(s == 200 and c2["url"] == c1["url"] and asked[-1]["intent_id"] == I, "pressed twice: the same payment page, never two of them", r)
s, d, r = rpc("signup.join", {"key": K}, "sara"); t(s >= 400 and plan(SARA) == "none", "an account before the payment gets no plan", r)
o = pay(I, "low", 100); s, d, r = rpc("signup.state", {"key": K}); t(d.get("step") == "payment_being_checked", "a wrong amount is looked at, it never counts", (o, r))
s, d, r = rpc("signup.join", {"key": K}, "sara"); t(s >= 400 and plan(SARA) == "none", "and switches nothing on", r)
pay(I, "right"); s, d, r = rpc("signup.state", {"key": K}); t(s == 200 and d["step"] == "paid" and d["company"] == ME["company"] and "product_key" not in d, "the payment is here and waits for him", r)
s, d, r = rpc("signup.join", {"key": K}, "sara"); t(s == 200 and plan(SARA) == "business" and d["company"] == ME["company"], "he signs up and his plan is on", (r, plan(SARA))); t(bool(rpc.sig), "the answer of the joining is signed", rpc.sig)
s, d, r = rpc("signup.join", {"key": K}, "sara"); t(s == 200 and d.get("already") is True, "asked again: the same answer, nothing twice", r)
t(sql(f"select state || count(*) over () from public.signup_welcomes295 where user_id = '{SARA}'") == "queued1", "one welcome mail waits, it is not called sent")

# the two questions (SQL E303): easy for an honest person, useless for a dishonest one
s, d, r = rpc("signup.plans", {}); t([x["people"] for x in d["people"]] == sorted(x["people"] for x in d["people"]) and len(d["people"]) == 6 and d["people"][-1]["last"], "the steps of the people are the steps of the six packages", r)
DAN = "5a000000-0000-4000-8000-000000000004"; sql(f"insert into auth.users (id, email) values ('{DAN}','dan@anexomail.com') on conflict do nothing")
Q = key(); YOU = {**ME, "email": "dan@shop.test.example"}
s, d, r = rpc("signup.open", {"key": Q, **YOU, "onboard": {"way": "own", "domain": "https://www.Dan-Shop.com/about", "people": 20}}); t(s == 200 and d["onboard"]["domain"] == "dan-shop.com" and d["onboard"]["people"] == 20, "a domain written like an address of a page is understood", r)
s, d, r = rpc("signup.state", {"key": Q}); t(d["onboard"] == {"way": "own", "domain": "dan-shop.com", "people": 20}, "he comes back and his answers stand there", r)
for v, w in (("gmail.com", "public_mail"), ("mail.anexomail.com", "our_own"), ("nothing", "not_a_domain"), ("yourcompany.com", "example"), ("a b.com", "not_a_domain"), ("x.com\r\nBcc: q@y.zz", "not_a_domain"), ("' or 1=1 --", "not_a_domain"), ("1.2.3.4", "not_a_domain"), ("<script>.com", "not_a_domain"), ("a" * 5000, "not_a_domain")):
    s, d, r = rpc("signup.open", {"key": Q, **YOU, "onboard": {"way": "own", "domain": v}}); t(s == 200 and w in d["onboard"].get("problem", "") and "later" in d["onboard"]["words"] and not any(x in r for x in ("SQLSTATE", "relation", "P0")), f"a wrong domain gets one plain sentence and the visit stands: {v[:22]!r}", (s, r))
s, d, r = rpc("signup.state", {"key": Q}); t(d["onboard"].get("domain") == "dan-shop.com", "and the good answer is not lost by a bad one", r)
for o in ({"way": "trial"}, {"way": "own"}, "own", 5, [], None, {"way": "own", "domain": {"a": 1}}, {"way": "later", "people": 21}, {"way": "later", "people": -1}, {"way": "later", "people": 1e300}, {"way": "later", "people": "20; drop"}):
    s, d, r = rpc("signup.open", {"key": Q, **YOU, "onboard": o}); t(s == 200 and d["step"] in ("details", "checkout"), f"a made-up answer never stops the sign-up: {str(o)[:40]}", (s, r))
W = key(); rpc("signup.open", {"key": W, **YOU, "email": "wave@shop.test.example", "onboard": {"way": "own", "domain": "wave-0.com"}})
with ThreadPoolExecutor(12) as ex: w = list(ex.map(lambda i: rpc("signup.open", {"key": W, **YOU, "email": "wave@shop.test.example", "onboard": {"way": "own", "domain": f"wave-{i}.com"}}), range(1, 61)))
t(all(x[0] in (200, 429) for x in w) and int(sql(f"select count(*) from public.onboard_events303 e join public.signup_flows295 f on f.id = e.flow where f.key256 = '{hashlib.sha256(W.encode()).hexdigest()}'")) <= 25, "a program that changes its answer for ever from twelve sides fills nothing", [x[0] for x in w if x[0] not in (200, 429)][:3])
t(sql("select public.onboard_verify303()") == "ok", "and the chain is whole after twelve at once")
s, d, r = rpc("signup.open", {"key": Q, **YOU, "onboard": {"way": "own", "domain": "dan-shop.com", "people": 20}})
rpc("signup.checkout", {"key": Q}); pay(asked[-1]["intent_id"], "dan")
s, d, r = rpc("signup.first", {}, "thief"); t(s == 200 and "dan-shop" not in r, "a stranger does not see his answers", r)
s, d, r = rpc("signup.join", {"key": Q}, "dan"); t(s == 200 and d["onboard"]["domain"] == "dan-shop.com" and d["onboard"]["people"] == 20, "his answers go with him into the account", r)
s, d, r = rpc("signup.join", {"key": Q}, "thief"); t(s >= 400 and "dan-shop" not in r, "a thief with the key gets neither the plan nor the answers", r)
s, d, r = rpc("signup.first", {"p_user": DAN, "user_id": DAN}, "thief"); t("dan-shop" not in r, "a person written into the call is not believed", r)
s, d, r = rpc("signup.first", {"done": True, "p_user": DAN}, "thief"); s, d, r = rpc("signup.first", {}, "dan"); t(s == 200 and d["answers"].get("domain") == "dan-shop.com" and bool(rpc.sig), "a stranger can not use his answers up; the answer is signed", r)
t(rpc("signup.first", {})[0] == 401 and rpc("signup.first", {}, "forged")[0] == 401, "without a sign-in there is no first day")
t(d["steps"]["company"] is False and d["steps"]["domain"] == "none", "his open steps come out of his real account", r)
s, d, r = rpc("signup.first", {"done": True}, "dan"); t(d["answers"] == {} and sql(f"select count(*) from public.onboard_wishes303 where user_id = '{DAN}' and domain is null and used_at is not null") == "1", "once his company stands, the copy is emptied", r)
t(sql("select public.onboard_verify303()") == "ok" and sql("select count(*) from public.onboard_events303 where detail::text like '%dan-shop%'") == "0", "the chained record verifies and names no domain")

# the attacks
s, d, r = rpc("signup.join", {"key": K}, "thief"); t(s >= 400 and plan(THIEF) == "none", "a thief with the key gets no plan after the owner joined", r)
for w, tok in (("nobody", None), ("a forged sign-in", "forged")):
    s, d, r = rpc("signup.join", {"key": K}, tok); t(s == 401, f"{w} can not join", (s, r))
s, d, r = rpc("signup.join", {"key": K, "p_user": SARA, "user_id": SARA}, "thief"); t(s >= 400 and plan(THIEF) == "none", "a person written into the call is not believed", r)
for k in ("", "x", None, 5, "0" * 64, K.upper(), K[:-1], K + "0", "' or 1=1 --", {"a": 1}):
    s, d, r = rpc("signup.state", {"key": k}); t(400 <= s < 500 and "person" not in r and "company" not in r.replace("the company", ""), f"a key that is no key: {str(k)[:12]!r}", (s, r))
s, d, r = rpc("signup.state", {"key": key()}); t(s in (404, 410), "a key nobody has finds nobody", (s, r))
s, d, r = rpc("signup.open", {"key": K, **ME, "plan": "business_max"}); t(s >= 400 and plan(SARA) == "business", "a bigger plan after the payment is refused", r)
for f, v in (("country", "KP"), ("country", "sy"), ("country", ""), ("plan", "gold"), ("plan", "business' or 1=1 --"), ("cycle", "daily"), ("email", "nobody"), ("email", "a@b.example,c@d.example"), ("email", "a@b.example\r\nBcc: x@y.example"), ("email", "me@anexomail.com"), ("company", ""), ("company", "\u202e\u200b"), ("person", "x" * 400), ("country", "ZQ"), ("plan", None), ("company", ["a"])):
    s, d, r = rpc("signup.open", {"key": key(), **ME, "email": "form@roof.test.example", f: v}); t(400 <= s < 500 and not any(w in r for w in ("relation", "SQLSTATE", "P0", "function", "constraint")), f"refused in plain words: {f} = {str(v)[:26]!r}", (s, r))
s, d, r = rpc("signup.open", {"key": key(), **ME, "email": "cheap@roof.test.example", "amount": 1, "product_key": "POLAR_PRODUCT_PLAN_BASIC_MONTHLY", "price": 0}); t(s == 200 and d["plan"] == "business", "a price written into the call is not read", r)
K2 = key(); rpc("signup.open", {"key": K2, **ME, "email": "two@roof.test.example", "plan": "basic"}); s, a, r = rpc("signup.checkout", {"key": K2}); I2 = asked[-1]["intent_id"]
rpc("signup.open", {"key": K2, **ME, "email": "two@roof.test.example", "plan": "business_max"}); s, b, r = rpc("signup.checkout", {"key": K2}); I3 = asked[-1]["intent_id"]
t(I2 != I3 and sql(f"select product_key from public.billing_intents where id = '{I3}'") == "POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY", "another plan opens another payment page", (I2, I3, r))
pay(I2, "cheap"); s, d, r = rpc("signup.state", {"key": K2}); t(d["step"] != "paid", "the cheap page paid never counts as the big plan", r)
s, d, r = rpc("signup.join", {"key": K2}, "third"); t(s >= 400 and plan(THIRD) == "none", "and joins nothing big", r)
s, d, r = rpc("billing.claimGuest", {"guest_token": a["token"]}, "third"); t(plan(THIRD) == "basic", "but the plan he really paid is not lost: it reaches him by its own key", (s, r, plan(THIRD))); t(bool(rpc.sig), "the older claim door answers signed too", rpc.sig)
s, d, r = rpc("billing.claimGuest", {"guest_token": a["token"]}, "thief"); t(plan(THIEF) == "none", "and nobody else", r)
pay(I3, "big"); s, d, r = rpc("signup.join", {"key": K2}, "third"); t(s >= 400 and plan(THIRD) == "basic" and "plan" in r, "a second paid plan never writes over a running one in silence", (s, r))
answer["url"] = "https://polar.sh.evil.example/pay"; K4 = key(); rpc("signup.open", {"key": K4, **ME, "email": "four@roof.test.example"}); s, d, r = rpc("signup.checkout", {"key": K4}); t(s >= 400 and "evil" not in r, "a false payment page is not handed out", (s, r))
answer["url"] = "refuse"; s, d, r = rpc("signup.checkout", {"key": K4}); t(400 <= s <= 500 and s not in (404, 501, 502, 503), "a refusal of the payment engine is told, never sent on to an old road", (s, r))
answer["url"] = None; s, d, r = rpc("signup.checkout", {"key": K4}); t(s == 200, "and the next press works again", (s, r))
K5 = key(); rpc("signup.open", {"key": K5, **ME, "email": "five@roof.test.example"}); m = len(asked)
with ThreadPoolExecutor(12) as ex: rs = list(ex.map(lambda i: rpc("signup.checkout", {"key": K5}), range(12)))
own = {x["intent_id"] for x in asked[m:] if x["email"] == "five@roof.test.example"}
tied = sql(f"select intent_id from public.signup_flows295 where key256 = '{hashlib.sha256(K5.encode()).hexdigest()}'"); t(len(own) == 1 and own == {tied}, "twelve presses in one moment open one payment page", (len(own), tied))
K6 = key(); rpc("signup.open", {"key": K6, **ME, "email": "six@roof.test.example"}); rpc("signup.checkout", {"key": K6}); I6 = asked[-1]["intent_id"]; pay(I6, "six"); sql("delete from public.entitlement_state where user_id = '%s'" % THIEF)
with ThreadPoolExecutor(12) as ex: rs = list(ex.map(lambda i: rpc("signup.join", {"key": K6}, ("sara", "thief")[i % 2])[0], range(12)))
t(sql(f"select count(distinct user_id) from public.billing_intents where id = '{I6}' and state = 'entitled'") == "1" and plan(THIEF) == "business", "two accounts at the same moment: one gets it", (rs, plan(THIEF)))
codes = [rpc("signup.open", {"key": key(), **ME, "email": f"n{i}@flood.test.example"}, net="203.0.113.9")[0] for i in range(60)]; t(429 in codes, "a flood from one network is slowed", codes[-3:])
codes = [rpc("signup.state", {"key": key()}, net="203.0.113.77")[0] for i in range(400)]; t(429 in codes, "guessing keys from one network is slowed", codes[-3:])
s, d, r = rpc("signup.state", {"key": K}, net="198.51.100.4"); t(s == 200, "everybody else goes on", (s, r))
t(sql("select public.signup_events_verify295() ->> 'ok'") == "true" and sql("select count(*) from public.signup_events295 where detail::text ~* '(sara|roof)'") == "0", "the record is whole and names nobody")
lg = open(D + "/engine.log").read(); t(K not in lg and ME["email"] not in lg, "the engine's own log holds no key and no address")
t(not os.path.exists(D + "/box.jsonl") or "welcome" not in open(D + "/box.jsonl").read(), "no welcome leaves before hello@anexomail.com exists")
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
