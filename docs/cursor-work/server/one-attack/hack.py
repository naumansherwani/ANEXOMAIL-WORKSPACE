# AW-ONE-ACCOUNT, SANDBOX ONLY: somebody who wants a second account, a stranger's address, or an account without his "I agree", against the real engine and the real SQL E297.
import base64, hashlib, json, os, re, secrets, subprocess, sys, time, uuid, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from cryptography.hazmat.primitives import hashes
BASE, DB, D = "http://127.0.0.1:3200", sys.argv[1], sys.argv[2]; bad = n = ip = 0
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def rpc(p, inp, tok=None, net=None):
    global ip; ip += 1
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16), "x-forwarded-for": net or f"10.{ip // 60000}.{ip // 250 % 250}.{ip % 250}", "user-agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/143.0 Safari/537.36"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + "/rpc/" + p, method="POST", headers=h, data=json.dumps({"input": inp}).encode())
    try: x = urllib.request.urlopen(r, timeout=40); s, t = x.status, x.read().decode()
    except urllib.error.HTTPError as e: s, t = e.code, e.read().decode(errors="replace")
    try: j = json.loads(t)
    except Exception: j = {}
    return s, (j.get("result") or {}).get("data", j) if "result" in j else j.get("data", j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:500]))
b64 = lambda b: base64.urlsafe_b64encode(b).rstrip(b"=").decode()
class Dev:
    def __init__(s): s.k = ec.generate_private_key(ec.SECP256R1()); s.fp = {g: secrets.token_hex(32) for g in ("hw", "gpu", "font", "gfx", "env")}
    def proof(s, mail, ts=None):
        p = s.k.public_key().public_numbers(); ts = ts or int(time.time()); r, q = decode_dss_signature(s.k.sign(f"anexomail/device-key/v1|{mail}|{ts}".encode(), ec.ECDSA(hashes.SHA256())))
        return {"jwk": {"kty": "EC", "crv": "P-256", "x": b64(p.x.to_bytes(32, "big")), "y": b64(p.y.to_bytes(32, "big"))}, "ts": ts, "sig": b64(r.to_bytes(32, "big") + q.to_bytes(32, "big"))}
DOCS = json.loads(sql("select public.agree_now297()")); DOCS = {k: {"version": v["version"], "sha256": v["sha256"]} for k, v in DOCS.items()}
def form(mail, rec, dev=None, **x): return {"email": mail + "@anexomail.com", "password": "Horse-9-Batt", "legal_name": "Sara Khan", "display_name": "Khan", "recovery_kind": "other_email", "recovery_email": rec, "preferences": {}, "signals": {"ua": secrets.token_hex(4), "tz_offset_minutes": -300, "screen_bucket": "1920x1080", "language": "en"},
    "country_iso2": "PK", "zone": "Asia/Karachi", "agree": DOCS, "fingerprint": dev.fp if dev else {}, **({"device_proof": dev.proof(mail + "@anexomail.com")} if dev else {}), **x}
def mails(to): return [m for m in (json.loads(l) for l in open(D + "/box.jsonl")) if any(to.lower() in e.lower() for e in m["env"] if e.upper().startswith("RCPT"))] if os.path.exists(D + "/box.jsonl") else []
def code(to): return re.findall(r"code is (\d{6})", mails(to)[-1]["data"])[-1]
err = lambda r: (json.loads(r).get("error") or {}).get("code", "") if r.startswith("{") and isinstance(json.loads(r).get("error"), dict) else ""
users = lambda: int(sql("select count(*) from auth.users")); uid = lambda m: sql(f"select id from auth.users where email = '{m}@anexomail.com'")
def join(mail, rec, dev=None, net=None, **x):
    s, d, r = rpc("auth.signup", form(mail, rec, dev, **x), net=net)
    return rpc("auth.signup", form(mail, rec, dev, recovery_code=code(rec), **x), net=net) if err(r) == "code_needed" else (s, d, r)

# 1. the honest way
A = Dev(); u0 = users(); s, d, r = rpc("auth.signup", form("sara", "sara.k@inbox.test.example", A)); t(err(r) == "code_needed" and users() == u0, "the first press makes no account: a code goes to the recovery inbox", (s, r))
c = code("sara.k@inbox.test.example"); t(len(mails("sara.k@")) == 1 and c not in r and c not in open(D + "/engine.log").read() + open(D + "/standin.log").read(), "the code stands only in the mail, not in the answer, the log or the database call")
s, d, r = rpc("auth.signup", form("sara", "sara.k@inbox.test.example", A, recovery_code=c)); t(s == 200 and users() == u0 + 1, "with the code the account opens", (s, r)); SARA = d.get("token")
st = json.loads(sql(f"select to_jsonb(s) from public.agree_stamps297 s where place = 'signup' and subject = '{uid('sara')}'") or "{}"); t(all(v["sha256"] in json.dumps(st) for v in DOCS.values()) and len(st.get("h256", "")) == 64 and len(st.get("h512", "")) == 128, "his yes is stamped: the two texts, their hashes, the moment, SHA-256 and SHA-512", st)
t("sara" not in json.dumps(st), "the stamp holds no name and no address")
s, d, r = rpc("auth.login", {"email": "sara@anexomail.com", "password": "Horse-9-Batt"}); t(s == 200, "and he signs in", (s, r))

# 2. the second account of the same person
u0 = users()
s, d, r = rpc("auth.signup", form("sara2", "other.box@inbox.test.example", A)); t(err(r) == "device_in_use" and users() == u0 and not mails("other.box@"), "same device, new name, new inbox: refused before any mail", (s, r)); t("resolved@anexomail.com" in r, "and told where a second person on that device is helped", r)
B = Dev()
for w, x in (("the same inbox", "sara.k@inbox.test.example"), ("in capitals with a tag", "Sara.K+two@Inbox.Test.Example")):
    s, d, r = join("sara3", x, Dev()); t(err(r) == "recovery_in_use" and users() == u0, "another computer, " + w, (s, r))
s, d, r = join("dot1", "dot.ted@gmail.com", Dev()); t(s == 200, "an account with a Gmail inbox", (s, r)); u0 = users()
s, d, r = join("dot2", "d.o.t.t.e.d+x@googlemail.com", Dev()); t(err(r) == "recovery_in_use" and users() == u0, "Gmail with other dots, a tag and the other name of Gmail is the same inbox", (s, r))
s, d, r = join("old2", "OLD.home+b@inbox.test.example", Dev()); t(err(r) == "recovery_in_use" and users() == u0, "the inbox of an account from before this rule", (s, r))
p = A.proof("sara4@anexomail.com"); p["sig"] = b64(secrets.token_bytes(64)); s, d, r = join("sara4", "four@inbox.test.example", None, device_proof=p, fingerprint=A.fp); t(s == 200, "a broken device proof gives no pass by itself: the code was still needed", (s, r))
s, d, r = rpc("auth.signup", form("sara5", "five@inbox.test.example", None, fingerprint=A.fp, device_proof=A.proof("sara5@anexomail.com", int(time.time()) - 4000))); t(err(r) in ("code_needed", "device_in_use"), "an old proof played again is no proof", (s, r))

H = Dev(); net = "198.51.100.20"; s, d, r = join("home1", "home1@inbox.test.example", H, net=net); H2 = Dev(); H2.fp = H.fp; s, d, r = join("home2", "home2@inbox.test.example", H2, net=net)
t(s == 200 and sql(f"select state from public.account_integrity where user_id = '{uid('home2')}'") not in ("", "clean"), "the same computer at home with its browser emptied and another inbox: it opens, and a person is told", (s, r[:200], sql(f"select to_jsonb(i) from public.account_integrity i where user_id = '{uid('home2')}'")))

# 3. the yes
u0 = users(); docs = lambda **k: {**DOCS, **k}
for w, a in (("no yes at all", None), ("a yes that is only true", True), ("one text of the two", {"terms": DOCS["terms"]}), ("a made-up hash", docs(terms={"version": DOCS["terms"]["version"], "sha256": "0" * 64})), ("an old version", docs(privacy={"version": "2020-01-01", "sha256": DOCS["privacy"]["sha256"]})), ("a list in the place of a yes", [DOCS]), ("a yes as long as a book", docs(x="a" * 5000))):
    s, d, r = rpc("auth.signup", form("agree", "agree@inbox.test.example", Dev(), agree=a)); t(err(r) in ("please_agree", "policy_changed") and users() == u0 and not mails("agree@inbox"), "sign-up with " + w, (s, r))
key = lambda: secrets.token_hex(32); ME = {"plan": "business", "cycle": "monthly", "person": "Sara Khan", "company": "Test Roofing Ltd", "email": "a@roof.test.example", "country": "PK", "zone": "Asia/Karachi"}
s, d, r = rpc("signup.open", {"key": key(), **ME}); t(s >= 400 and err(r) in ("please_agree", "policy_changed"), "Create your workspace without the yes", (s, r))
K = key(); s, d, r = rpc("signup.open", {"key": K, **ME, "agree": DOCS}); t(s == 200 and sql("select count(*) from public.agree_stamps297 where place <> 'signup'") == "1", "with the yes it opens and the yes is stamped", (s, r))
K2 = key(); x = sql("select public.signup_open295('%s', '%s', '%s')" % (hashlib.sha256(K2.encode()).hexdigest(), hashlib.sha512(K2.encode()).hexdigest(), json.dumps({**ME, "email": "p@past.test.example"}))); t('"ok": true' in x, "a visit written before this rule stands there", x)
s, d, r = rpc("signup.checkout", {"key": K2}); t(err(r) == "please_agree" and "polar.sh" not in r, "no payment page for a visit without a yes", (s, r))

# 4. the code
Z = Dev(); rec = "guess@inbox.test.example"; rpc("auth.signup", form("guess", rec, Z)); right = code(rec); wrong = [f"{(int(right) + i) % 1000000:06}" for i in range(1, 41)]; u0 = users()
with ThreadPoolExecutor(20) as ex: rs = list(ex.map(lambda c: err(rpc("auth.signup", form("guess", rec, Z, recovery_code=c))[2]), wrong))
t(users() == u0 and rs.count("wrong_code") == 5 and set(rs) <= {"wrong_code", "code_is_over"}, "forty guesses at the same moment: five are looked at, then the code is dead", (rs.count("wrong_code"), set(rs)))
s, d, r = rpc("auth.signup", form("guess", rec, Z, recovery_code=right)); t(err(r) == "code_is_over", "the right number comes too late after five wrong ones", (s, r))
s, d, r = rpc("auth.signup", form("guess", rec, Z, new_code=True)); right2 = code(rec); t(err(r) == "code_needed" and len(mails(rec)) == 2, "he asks for a new one", (s, r))
s, d, r = rpc("auth.signup", form("guessb", "else@inbox.test.example", Dev(), recovery_code=right2)); t(err(r) in ("code_is_over", "wrong_code") and users() == u0, "a code of one inbox is no code of another", (s, r))
for i in range(6): s, d, r = rpc("auth.signup", form("guess", rec, Z, new_code=True))
t(err(r) == "too_many_codes" and len(mails(rec)) == 4, "nobody's inbox gets more than four codes in an hour", (len(mails(rec)), r))
s, d, r = rpc("auth.signup", form("guess", rec, Z, recovery_code=code(rec))); t(s == 200, "the newest code still opens the account", (s, r)); s, d, r = rpc("auth.signup", form("guessc", rec, Dev(), recovery_code=right2)); t(err(r) == "code_is_over", "a used code is dead", (s, r))
sql("select set_config('anexo.e297_door','on',false); update public.one_codes297 set until = now() - interval '1 second'"); rpc("auth.signup", form("late", "late@inbox.test.example", B)); lc = code("late@inbox.test.example"); sql("select set_config('anexo.e297_door','on',false); update public.one_codes297 set until = now() - interval '1 second'")
s, d, r = rpc("auth.signup", form("late", "late@inbox.test.example", B, recovery_code=lc)); t(err(r) == "code_is_over", "a code of 16 minutes ago", (s, r))
for x in ("", "12345", "1234567", "abcdef", "' or 1=1 --", None, 123456, ["1"], "१२३४५६"):
    s, d, r = rpc("auth.signup", form("late", "late@inbox.test.example", B, recovery_code=x)); t(400 <= s < 500 and uid("late") == "", f"a code that is no code: {x!r}", (s, r))
s, d, r = rpc("auth.signup", form("bcc", "a@b.example\r\nBcc: x@y.example", Dev())); t(s == 400 and not mails("x@y.example"), "a second address hidden in the inbox line", (s, r))

# 5. who is a customer? nobody finds out
a = rpc("auth.signup", form("spy1", "old.home@inbox.test.example", Dev())); b = rpc("auth.signup", form("spy2", "nobody.at.all@inbox.test.example", Dev())); t((a[0], a[2]) == (b[0], b[2]) and err(a[2]) == "code_needed", "a stranger who writes the inbox of a customer and one of nobody gets the same answer, letter for letter", (a, b))

# 6. the same moment
W = Dev(); u0 = users()
for i in range(6): rpc("auth.signup", form(f"race{i}", f"race{i}@inbox.test.example", W))
with ThreadPoolExecutor(6) as ex: rs = list(ex.map(lambda i: rpc("auth.signup", form(f"race{i}", f"race{i}@inbox.test.example", W, recovery_code=code(f"race{i}@inbox.test.example")))[2][:90], range(6)))
t(users() == u0 + 1, "six sign-ups of one device in one moment, each with its own true code: one account", (users() - u0, rs))
u0 = users(); rec = "twins@inbox.test.example"; rpc("auth.signup", form("twin0", rec, Dev())); c = code(rec)
with ThreadPoolExecutor(6) as ex: rs = list(ex.map(lambda i: rpc("auth.signup", form(f"twin{i}", rec, Dev(), recovery_code=c))[2][:90], range(6)))
t(users() == u0 + 1, "six computers, one inbox, one code, one moment: one account", (users() - u0, rs))

# 7. the invitation of a company
boss = "5e000000-0000-4000-8000-000000000002"
sql(f"insert into public.entitlement_state (user_id, plan) values ('{boss}', 'business') on conflict (user_id) do update set plan = 'business'")
def invite(verified, exp="7 days"):
    o, tk = str(uuid.uuid4()), str(uuid.uuid4()); x = sql(f"insert into public.organisations (id, name, slug, owner_id) values ('{o}', 'Team Ltd', 'team-{o[:8]}', '{boss}'); insert into public.org_members (org_id, user_id, role, email) values ('{o}', '{boss}', 'owner', 'boss@anexomail.com') on conflict do nothing; "
        f"insert into public.org_invitations (org_id, email, role, token, status, invited_by, expires_at) values ('{o}', 'x{o[:6]}@team.test.example', 'member', '{tk}', 'pending', '{boss}', now() + interval '{exp}'); " + (f"insert into public.org_domains (org_id, domain, status, verify_token) values ('{o}', 'team-{o[:8]}.example', 'verified', 'x')" if verified else ""))
    return tk, x
tk, x = invite(True); s, d, r = join("mate1", "mate1@inbox.test.example", A, invite=tk); t(s == 200, "a colleague invited by a verified company signs up on a shared computer", (s, r, x))
t(sql(f"select count(*) from public.account_integrity where user_id = '{uid('mate1')}' and state <> 'clean'") == "0", "and is not marked", "")
s, d, r = join("mate2", "mate2@inbox.test.example", A, invite=tk); t(err(r) == "device_in_use", "the same invitation a second time lifts nothing", (s, r))
for w, a in (("a company nobody has checked", invite(False)[0]), ("an invitation that is over", invite(True, exp="-1 hour")[0]), ("a made-up invitation", str(uuid.uuid4())), ("a wrong form", "' or 1=1 --")):
    s, d, r = join("mate3", "mate3@inbox.test.example", A, invite=a); t(err(r) == "device_in_use", "the device rule stands with " + w, (s, r))
sql("update public.organisations set created_at = now() - interval '3 days' where owner_id = '%s'" % boss); tk, x = invite(True); s, d, r = join("mate4", "sara.k@inbox.test.example", A, invite=tk); t(err(r) == "recovery_in_use", "an invitation never lends out somebody's inbox", (s, r, x))

# 8. past our door, and a change of the inbox
sql("insert into auth.users (id, email, created_at) values ('5e000000-0000-4000-8000-000000000009', 'past@anexomail.com', now())"); g = "h." + b64(json.dumps({"sub": "5e000000-0000-4000-8000-000000000009", "email": "past@anexomail.com"}).encode()) + ".s"
t("other_road" in sql("select public.one_known297('5e000000-0000-4000-8000-000000000009')"), "an account made past the sign-up is not known, so the sign-in does not open it")
s, d, r = rpc("auth.login", {"email": "old@anexomail.com", "password": "Horse-9-Batt"}); t(s == 200, "an account from before the rule signs in as ever", (s, r)); OLD = d.get("token")
s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "stranger@inbox.test.example"}, OLD); t(err(r) == "code_needed" and sql("select email from public.account_recovery where user_id = '5e000000-0000-4000-8000-000000000001'") == "old.home@inbox.test.example", "a stranger's inbox is not written down without its code", (s, r))
s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "stranger@inbox.test.example", "recovery_code": "000000"}, OLD); t(err(r) in ("wrong_code",), "nor with a guessed one", (s, r)); s, d, r = join("stranger", "stranger@inbox.test.example", Dev()); t(s == 200, "and the stranger can still open his own account", (s, r))
s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "sara.k@inbox.test.example"}, OLD); s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "sara.k@inbox.test.example", "recovery_code": code("sara.k@")}, OLD); t(err(r) == "recovery_in_use", "the inbox of another customer, even with its code", (s, r))
rpc("me.recovery.set", {"kind": "other_email", "email": "old.new@inbox.test.example"}, OLD); s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "old.new@inbox.test.example", "recovery_code": code("old.new@")}, OLD); t(s == 200 and sql("select email from public.account_recovery where user_id = '5e000000-0000-4000-8000-000000000001'") == "old.new@inbox.test.example", "his own new inbox is taken with its code", (s, r))
t("recovery_in_use" in sql("set role service_role; update public.account_recovery set email = 'sara.k+z@inbox.test.example' where user_id = '5e000000-0000-4000-8000-000000000001'"), "the engine's own database key writes past the door")
s, d, r = rpc("me.recovery.set", {"kind": "other_email", "email": "x@inbox.test.example"}); t(s == 401, "nobody without a sign-in", (s, r))

# 9. a fault in the middle
open(D + "/authdown", "w").close(); V = Dev(); s, d, r = join("fault", "fault@inbox.test.example", V); t(s >= 400 and uid("fault") == "", "the sign-in service is away: no account", (s, r)); os.remove(D + "/authdown")
s, d, r = rpc("auth.signup", form("fault", "fault@inbox.test.example", V, recovery_code=code("fault@"))); t(s == 200, "and he goes on with the same code when it is back", (s, r))
open(D + "/lost", "w").close(); s, d, r = join("lost", "lost@inbox.test.example", Dev()); t(uid("lost") != "" and sql(f"select count(*) from public.agree_stamps297 where subject = '{uid('lost')}'") == "0", "the last answer of the database is lost", (s, r)); os.remove(D + "/lost")
s, d, r = rpc("auth.login", {"email": "lost@anexomail.com", "password": "Horse-9-Batt"}); t(s == 200 and sql(f"select count(*) from public.agree_stamps297 where subject = '{uid('lost')}'") == "1", "his next sign-in finishes it: the stamp stands", (s, r))

# 10. the record
for w, q in (("change a stamp", "update public.agree_stamps297 set at = now() - interval '1 year'"), ("take a stamp away", "delete from public.agree_stamps297"), ("write another text under the same version", "update public.agree_docs297 set body = 'x'"), ("empty the stamps", "truncate public.agree_stamps297"), ("switch the rule off", "select public.one_set297(false, false, false)"), ("read the codes", "select * from public.one_codes297")):
    x = sql("set role service_role; " + q); t("denied" in x or "E297" in x, "the engine's key can not " + w, x)
x = sql("update public.agree_stamps297 set at = now() - interval '1 year'"); t("E297" in x, "not even the owner of the database changes a stamp in passing", x)
v = json.loads(sql("select public.agree_verify297()")); t(v["ok"] is True, "both chains verify", v); t(sql("select count(*) from public.one_drift297()") == "0", "every wall stands")
al = sql("select coalesce(jsonb_agg(to_jsonb(r))::text, '') || (select coalesce(jsonb_agg(to_jsonb(c))::text, '') from public.one_claims297 c) || (select coalesce(jsonb_agg(to_jsonb(c))::text, '') from public.one_codes297 c) from public.one_refusals297 r"); t(not re.search(r"(sara|inbox\.test|@|10\.0)", al), "the counts, claims and codes name nobody")
cs = [rpc("auth.signup", form(f"fl{i}", f"fl{i}@inbox.test.example", Dev()), net="203.0.113.9") for i in range(14)]; t(cs[-1][0] == 429, "a flood from one network is slowed", cs[-1])
lg = open(D + "/engine.log").read(); t("inbox.test" not in lg and "Horse-9" not in lg, "the engine's own log names nobody")
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
