# AW-PASSKEY-FIRST, SANDBOX ONLY: a customer, a thief, a person who changes his mind and a mail scanner, against the real engine and the real SQL E298.
# The device is played by a small authenticator written here: a real P-256 key, a real attestation object, real signatures.
import base64, hashlib, json, os, re, secrets, struct, subprocess, sys, threading, time, urllib.request, urllib.error, uuid
from concurrent.futures import ThreadPoolExecutor
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
BASE, DB, D = "http://127.0.0.1:3200", sys.argv[1], sys.argv[2]; bad = n = ip = 0; SITE = "https://anexomail.com"
class Pay(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); i = str(b.get("intent_id", "")); Pay.last = i or Pay.last
        d = json.dumps({"probe": True, "way": "mesh"} if b.get("wimse_probe") else {"url": "https://polar.sh/checkout/polar_c_" + i.replace("-", ""), "checkout_id": "co_" + i.replace("-", "")}).encode()
        self.send_response(200); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d)
Pay.last = None; threading.Thread(target=ThreadingHTTPServer(("127.0.0.1", 54340), Pay).serve_forever, daemon=True).start()
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def rpc(p, inp, tok=None, net=None, origin=SITE):
    global ip; ip += 1
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16), "origin": origin, "x-forwarded-for": net or f"10.{ip // 60000}.{ip // 250 % 250}.{ip % 250}", "user-agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/143.0 Safari/537.36"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + "/rpc/" + p, method="POST", headers=h, data=json.dumps({"input": inp}).encode())
    try: x = urllib.request.urlopen(r, timeout=40); s, t, hd = x.status, x.read().decode(), x.headers
    except urllib.error.HTTPError as e: s, t, hd = e.code, e.read().decode(errors="replace"), e.headers
    try: j = json.loads(t)
    except Exception: j = {}
    rpc.sig = hd.get("x-ax-sig"); return s, (j.get("result") or {}).get("data", j) if "result" in j else j.get("data", j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:500]), flush=True)
err = lambda r: (json.loads(r).get("error") or {}).get("code", "") if r.startswith("{") and isinstance(json.loads(r).get("error"), dict) else ""
b64 = lambda b: base64.urlsafe_b64encode(b).rstrip(b"=").decode(); un = lambda s: base64.urlsafe_b64decode(s + "=" * (-len(s) % 4)); sha = lambda s: hashlib.sha256(s.encode()).hexdigest()
def cbor(v):
    def head(m, k): return bytes([m << 5 | k]) if k < 24 else bytes([m << 5 | 24, k]) if k < 256 else bytes([m << 5 | 25]) + struct.pack(">H", k)
    if isinstance(v, int): return head(0, v) if v >= 0 else head(1, -1 - v)
    if isinstance(v, bytes): return head(2, len(v)) + v
    if isinstance(v, str): return head(3, len(v)) + v.encode()
    return head(5, len(v)) + b"".join(cbor(k) + cbor(x) for k, x in v.items())
class Key:
    """One passkey on one device."""
    def __init__(s): s.k = ec.generate_private_key(ec.SECP256R1()); s.id = secrets.token_bytes(32); s.n = 0
    def make(s, q, flags=0x45, origin=SITE, rp="anexomail.com", typ="webauthn.create", challenge=None, **x):
        p = s.k.public_key().public_numbers(); cose = cbor({1: 2, 3: -7, -1: 1, -2: p.x.to_bytes(32, "big"), -3: p.y.to_bytes(32, "big")})
        auth = hashlib.sha256(rp.encode()).digest() + bytes([flags]) + struct.pack(">I", 0) + bytes(16) + struct.pack(">H", len(s.id)) + s.id + cose
        cd = json.dumps({"type": typ, "challenge": challenge or q["publicKey"]["challenge"], "origin": origin}).encode()
        return {"id": b64(s.id), "rawId": b64(s.id), "type": "public-key", "authenticatorAttachment": x.get("at", "platform"), "response": {"clientDataJSON": b64(cd), "attestationObject": b64(cbor({"fmt": "none", "attStmt": {}, "authData": auth})), "transports": x.get("tr", ["internal"])}}
    def sign(s, q, flags=0x05, origin=SITE):
        s.n += 1; auth = hashlib.sha256(b"anexomail.com").digest() + bytes([flags]) + struct.pack(">I", s.n); cd = json.dumps({"type": "webauthn.get", "challenge": q["publicKey"]["challenge"], "origin": origin}).encode()
        return {"id": b64(s.id), "rawId": b64(s.id), "type": "public-key", "response": {"clientDataJSON": b64(cd), "authenticatorData": b64(auth), "signature": b64(s.k.sign(auth + hashlib.sha256(cd).digest(), ec.ECDSA(hashes.SHA256())))}}
class Dev:
    def __init__(s): s.k = ec.generate_private_key(ec.SECP256R1()); s.fp = {g: secrets.token_hex(32) for g in ("hw", "gpu", "font", "gfx", "env")}
    def proof(s, mail):
        p = s.k.public_key().public_numbers(); ts = int(time.time()); r, q = decode_dss_signature(s.k.sign(f"anexomail/device-key/v1|{mail}|{ts}".encode(), ec.ECDSA(hashes.SHA256())))
        return {"jwk": {"kty": "EC", "crv": "P-256", "x": b64(p.x.to_bytes(32, "big")), "y": b64(p.y.to_bytes(32, "big"))}, "ts": ts, "sig": b64(r.to_bytes(32, "big") + q.to_bytes(32, "big"))}
DOCS = {k: {"version": v["version"], "sha256": v["sha256"]} for k, v in json.loads(sql("select public.agree_now297()")).items()}
def mails(to): return [m for m in (json.loads(l) for l in open(D + "/box.jsonl")) if any(to.lower() in e.lower() for e in m["env"] if e.upper().startswith("RCPT"))] if os.path.exists(D + "/box.jsonl") else []
def body(m):
    d = m["data"]; h, _, b = d.partition("\r\n\r\n") if "\r\n\r\n" in d else d.partition("\n\n")
    return h + "\n\n" + (base64.b64decode(b).decode(errors="replace") if "base64" in h.lower() else re.sub(r"=\r?\n", "", b).replace("=3D", "="))
def wait(f, s=6.0):
    a = time.time()
    while time.time() - a < s:
        if f(): return round(time.time() - a, 2)
        time.sleep(0.1)
    return None
PW = "Horse-9-Batt"; secret = lambda: secrets.token_hex(32)
def visit(who, dev=None, **x):
    k = secret(); m = f"{who}@roof.test.example"
    s, d, r = rpc("signup.open", {"key": k, "plan": "basic", "cycle": "monthly", "person": "Sara Khan", "company": "Roof Ltd", "email": m, "country": "PK", "zone": "Asia/Karachi", "agree": DOCS, **({"device_proof": dev.proof(m)} if dev else {}), **x}); return k, s, r
def keep(k, key, **x):
    s, q, r = rpc("signup.passkey.options", {"key": k})
    if s != 200: return s, q, r
    return rpc("signup.passkey.verify", {**key.make(q, **x), "key": k, "label": "Chrome on Windows"})
def pay(k):
    s, c, r = rpc("signup.checkout", {"key": k}); i = Pay.last
    return sql(f"select public.billing_paid_confirm250('evt_{secrets.token_hex(6)}', i.id, null, 'ord_{secrets.token_hex(6)}', null, i.product_id, null, (i.amount_expected * 100)::bigint, 'GBP', now(), 'paid', 'live', 'arrived_via_event', 'attack') from public.billing_intents i where i.id = '{i}'") if s == 200 else r
def join(mail, rec, k=None, dev=None, **x):
    f = {"email": mail + "@anexomail.com", "password": PW, "legal_name": "Sara Khan", "display_name": "Khan", "recovery_kind": "other_email", "recovery_email": rec, "preferences": {}, "signals": {"ua": secrets.token_hex(8)}, "country_iso2": "PK", "zone": "Asia/Karachi", "agree": DOCS, "fingerprint": dev.fp if dev else {}, **({"device_proof": dev.proof(mail + "@anexomail.com")} if dev else {}), **({"start_key": k} if k else {}), **x}
    s, d, r = rpc("auth.signup", f)
    if err(r) != "code_needed": return s, d, r
    return rpc("auth.signup", {**f, "recovery_code": re.findall(r"code is (\d{6})", mails(rec)[-1]["data"])[-1]})
def enter(name, key, **x):
    s, q, r = rpc("auth.passkey.options", {"email": name + "@anexomail.com"})
    return rpc("auth.passkey.verify", key.sign(q, **x)) if s == 200 else (s, q, r)
uid = lambda m: sql(f"select id from auth.users where email = '{m}@anexomail.com'"); users = lambda: int(sql("select count(*) from auth.users")); held = lambda st: int(sql(f"select count(*) from public.first_keys298 where state = '{st}'")); tries = lambda: open(D + "/auth.log").read().count("logout")

# 1. the way of a customer
A, KA = Dev(), Key(); k, s, r = visit("sara", A); t(s == 200, "Create your workspace is kept", r)
s, q, r = rpc("signup.passkey.options", {"key": k}); u = un(q["publicKey"]["user"]["id"]).decode() if s == 200 else ""; t(s == 200 and bool(rpc.sig) and q["publicKey"]["authenticatorSelection"]["userVerification"] == "required" and re.fullmatch(r"[0-9a-f-]{36}", u), "the question for his device is signed, asks for the finger, and carries only the number of his visit", r)
t([p["alg"] for p in q["publicKey"]["pubKeyCredParams"]][0] == -49, "a device that can make an ML-DSA-65 key is asked for it first")
ans = {**KA.make(q), "key": k, "label": "Chrome on Windows"}; s, d, r = rpc("signup.passkey.verify", ans); t(s == 200 and d["reader"] == "this_device" and held("held") == 1, "his finger on his laptop: the key waits in the vault", r); t(bool(rpc.sig), "that answer is signed")
s, d, r = rpc("signup.passkey.verify", ans); t(s >= 400 and held("held") == 1, "the same answer a second time is nothing", r)
s, d, r = rpc("signup.state", {"key": k}); t(d["passkey"] == {"ready": True, "reader": "this_device"} and d["activated"] is False, "the page knows the key is ready and nothing is paid", r)
t(not mails("sara@roof"), "no mail before the payment")
t0 = time.time(); x = pay(k); w = wait(lambda: mails("sara@roof")); m = body(mails("sara@roof")[-1]) if w is not None else ""; t(w is not None and w <= 2.5, f"the payment arrives: the mail of billing@ is there after {w} seconds", (x[:200], w)); t("billing@anexomail.com" in m and "Basic is activated" in m, "it comes from billing@anexomail.com and names his package", m[:600])
s, d, r = rpc("signup.state", {"key": k}); t(d.get("activated") is True and d.get("label") == "Basic", "the page after the payment: Basic is activated", r)
s, d, r = join("sara", "sara.home@inbox.test.example", k, A); t(s == 200, "he chooses his address", r); TOK = d.get("token")
s, d, r = rpc("signup.join", {"key": k}, TOK); t(s == 200 and d.get("passkey_ready") is True and held("moved") == 1 and held("held") == 0, "the key he made before is the key of his account", r)
t(sql(f"select credential_id from public.webauthn_credentials where user_id = '{uid('sara')}'") == b64(KA.id) and sql("select count(*) from public.first_keys298 where state = 'moved' and credential_id is not null") == "0", "the vault of the visit keeps no key after it moved")
s, d, r = rpc("auth.recovery.generate", {}, TOK); t(s == 200 and len(d["codes"]) >= 8, "his recovery codes", r)
w = wait(lambda: mails("sara.home@") and any("is active" in body(x) for x in mails("sara.home@")) and mails("<sara@anexomail.com")); t(w is not None, "your account is active: one mail to the recovery inbox and one to the new address", (len(mails("sara.home@")), len(mails("<sara@anexomail.com"))))
s, d, r = enter("sara", KA); t(s == 200 and d.get("token"), "please sign in with your passkey: it opens", r)
time.sleep(4); c = sum("billing@" in " ".join(x["env"]) for x in map(json.loads, open(D + "/box.jsonl"))); t(c == 3, "three mails of billing@ in all and never one more", c)

# 2. the sign-in
b = tries(); s, d, r = rpc("auth.login", {"email": "sara@anexomail.com", "password": PW}); t(err(r) == "passkey_only" and "token" not in r and tries() > b, "the right password opens nothing on the sign-in page, and its session is ended", r)
s, d, r = enter("sara", Key()); t(s >= 400, "another key", r); E = Key(); E.id = KA.id; s, d, r = enter("sara", E); t(s >= 400, "the number of his key with another private half", r)
for w, x in (("no finger checked", {"flags": 0x01}), ("nobody at the device", {"flags": 0x04}), ("another website", {"origin": "https://anexomail.co"})): s, d, r = enter("sara", KA, **x); t(s >= 400 and "token" not in r, "sign-in with " + w, r)
s, q, r = rpc("auth.passkey.options", {"email": "sara@anexomail.com"}); z = KA.sign(q); a1 = rpc("auth.passkey.verify", z)[0]; a2 = rpc("auth.passkey.verify", z); t(a1 == 200 and a2[0] >= 400, "a sign-in heard on the way and played again", a2)

# 3. the recovery: the password and the link together
ask = secret(); box = lambda: mails("sara.home@"); before = len(box()); s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW, "asker": ask})
t(s == 200 and d.get("link_sent") is True and "token" not in r and len(box()) == before + 1, "the right password gives a link to the recovery inbox and no way in", r); L = re.findall(r"#link=([0-9a-f]{64})", body(box()[-1])); t(len(L) == 1 and "https://anexomail.com/auth?mode=recover#link=" in body(box()[-1]), "the link leads to our own address and its secret stands behind #", body(box()[-1])[:700]); L = L[0]
t(L not in r and ask not in r and L not in open(D + "/standin.log").read() + open(D + "/engine.log").read() and ask not in open(D + "/standin.log").read(), "the link stands in the mail only: not in the answer, the log or the database"); t("sara.home@inbox" not in r, "the answer shows only a hint of the inbox", r)
s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": "Wrong-1-pass", "asker": ask}); t(s == 401 and len(box()) == before + 1, "a wrong password sends nothing", r)
s, d, r = rpc("auth.recovery.password", {"email": "nobody.here@anexomail.com", "password": "Wrong-1-pass", "asker": ask}); t(s == 401 and r.replace("nobody.here", "") == r, "an unknown name answers as a wrong password does", r)
for a in (urllib.request.Request(BASE + "/rpc/auth.recovery.link?token=" + L), urllib.request.Request(BASE + "/rpc/auth.recovery.link", method="HEAD")):
    try: urllib.request.urlopen(a, timeout=10)
    except urllib.error.HTTPError: pass
t(sql("select count(*) from public.first_links298 where used_at is not null") == "0", "a mail scanner that opens addresses uses nothing up")
s, d, r = rpc("auth.recovery.link", {"token": L, "asker": secret()}); t(err(r) == "other_browser" and "token" not in d, "a thief with the link alone", r); s, d, r = rpc("auth.recovery.link", {"token": L}); t(err(r) == "other_browser", "the link with no secret", r)
s, d, r = rpc("auth.recovery.link", {"token": L, "asker": secret(), "email": "old@anexomail.com", "password": PW}); t(err(r) == "link_is_over" and "token" not in d, "the link of Sara with the password of another account", r)
for x in ("", "x", L.upper(), L + "0", "' or 1=1 --", None, 5, ["a"], secret()): s, d, r = rpc("auth.recovery.link", {"token": x, "asker": ask}); t(s in (410, 400), f"a link that is no link: {str(x)[:14]!r}", r)
with ThreadPoolExecutor(8) as ex: rs = list(ex.map(lambda _: rpc("auth.recovery.link", {"token": L, "asker": ask}), range(8)))
win = [x for x in rs if x[0] == 200]; t(len(win) == 1, "eight presses in one moment: the account opens once", [x[0] for x in rs]); R = win[0][1] if win else {}; t((R.get("recovery") or {}).get("pending") is True, "it is a recovery: a new passkey is asked at once", str(R)[:300])
t(sql(f"select count(*) from public.webauthn_credentials where user_id = '{uid('sara')}'") == "0", "the old passkeys are gone"); s, d, r = enter("sara", KA); t(s >= 400, "the lost device opens nothing any more", r)
t(wait(lambda: any("was recovered" in x["data"] for x in box())) is not None, "he is told by mail that his account was recovered"); NK = Key(); s, q, r = rpc("auth.passkey.register.options", {}, R.get("token")); s, d, r = rpc("auth.passkey.register.verify", NK.make(q), R.get("token")); t(s == 200, "he makes a new passkey", r); s, d, r = enter("sara", NK); t(s == 200, "and signs in with it", r)
s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW}); L1 = re.findall(r"#link=([0-9a-f]{64})", body(box()[-1]))[-1]; s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW, "asker": ask}); L2 = re.findall(r"#link=([0-9a-f]{64})", body(box()[-1]))[-1]
s, d, r = rpc("auth.recovery.link", {"token": L1, "asker": ask, "email": "sara@anexomail.com", "password": PW}); t(err(r) == "link_is_over", "only the newest link lives", r)
sql("select set_config('anexo.e298_door','on',false); update public.first_links298 set until = now() - interval '1 second' where used_at is null"); s, d, r = rpc("auth.recovery.link", {"token": L2, "asker": ask}); t(err(r) == "link_is_over", "a link of sixteen minutes ago", r)
s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW, "asker": ask}); L3 = re.findall(r"#link=([0-9a-f]{64})", body(box()[-1]))[-1]; s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW, "asker": ask}); t(err(r) == "too_many_links", "a fifth link in an hour", r)
s, d, r = rpc("auth.recovery.link", {"token": L3, "asker": secret(), "email": "sara@anexomail.com", "password": PW}); t(s == 200 and (d.get("recovery") or {}).get("pending") is True, "another browser with the password and the link together", r)
cs = [rpc("auth.recovery.link", {"token": secret(), "asker": ask}, net="203.0.113.77")[0] for _ in range(17)]; t(cs[-1] == 429, "guessing links from one network is slowed", cs)

# 4. no weaker way in
NK2 = Key(); s, q, r = rpc("auth.passkey.register.options", {}, d.get("token")); rpc("auth.passkey.register.verify", NK2.make(q), d.get("token")); g = open(D + "/auth.log").read().count("otp"); s, d, r = rpc("auth.link.send", {"email": "sara@anexomail.com"}); time.sleep(1.5); t(s == 200 and open(D + "/auth.log").read().count("otp") == g, "no sign-in link goes out for an account with a passkey, and the answer does not say so", r)
s, d, r = rpc("auth.link.verify", {"token": "sara@anexomail.com"}); t(err(r) in ("passkey_only", "verification_code_required") and "token" not in d, "an old sign-in link opens nothing alone", r)

# an account from before the rule, without a passkey: its password still opens it under Recover my account, and it is asked for a passkey inside
s, d, r = rpc("auth.recovery.password", {"email": "old@anexomail.com", "password": PW, "asker": ask}); t(s == 200 and (d.get("token") or d.get("link_sent") is True), "an older account without a passkey is not locked out", r)

# 5. who did not pay
u0 = users(); s, d, r = join("free", "free@inbox.test.example", None, Dev()); t(err(r) == "plan_first" and users() == u0 and not mails("free@inbox"), "no account, not even a trial one, without a plan", r)
k2, s, r = visit("mind"); M = Key(); keep(k2, M); s, d, r = join("mind", "mind@inbox.test.example", k2, Dev()); t(err(r) == "plan_first" and users() == u0, "a visit with a passkey and no payment makes no account", r)
s, d, r = rpc("signup.forget", {"key": k2}); t(s == 200 and d["keys"] == 1 and sql(f"select count(*) from public.first_keys298 where credential_id = '{b64(M.id)}'") == "0", "he changed his mind: the key is a dummy at once", r); s, d, r = rpc("signup.forget", {"key": secret()}); t(s >= 400, "a stranger forgets nothing for him", r)
k3, s, r = visit("late"); L4 = Key(); keep(k3, L4); sql("select set_config('anexo.e298_door','on',false); update public.first_keys298 set at = now() - interval '49 hours' where state = 'held'"); sql("select public.first_day298()"); t(sql(f"select count(*) from public.first_keys298 where credential_id = '{b64(L4.id)}'") == "0", "nobody paid for two days: a dummy")
k4, s, r = visit("paidmind"); P = Key(); keep(k4, P); pay(k4); s, d, r = rpc("signup.forget", {"key": k4}); t(err(r) == "a_payment_stands_here" and held("held") >= 1, "what is paid is never thrown away", r)
k5, s, r = visit("other", A); t(err(r) == "this_device_has_an_account", "a device that already has an account hears it before the payment", r); k5, s, r = visit("fresh", Dev()); t(s == 200, "a new device does not", r)
for w, a in (("a made-up invitation", str(uuid.uuid4())), ("a wrong form", "' or 1=1 --")): s, d, r = join("inv", "inv@inbox.test.example", None, Dev(), invite=a); t(err(r) == "plan_first" and users() == u0, "without a plan and with " + w, r)
boss = "5e000000-0000-4000-8000-000000000002"; o, tk = str(uuid.uuid4()), str(uuid.uuid4()); sql(f"insert into public.entitlement_state (user_id, plan) values ('{boss}', 'business') on conflict (user_id) do update set plan = 'business'")
x = sql(f"insert into public.organisations (id, name, slug, owner_id) values ('{o}', 'Team Ltd', 'team-{o[:8]}', '{boss}'); insert into public.org_members (org_id, user_id, role, email) values ('{o}', '{boss}', 'owner', 'boss@anexomail.com') on conflict do nothing; insert into public.org_invitations (org_id, email, role, token, status, invited_by, expires_at) values ('{o}', 'mate@team.test.example', 'member', '{tk}', 'pending', '{boss}', now() + interval '7 days')")
s, d, r = join("mate", "mate@inbox.test.example", None, Dev(), invite=tk); t(s == 200 and users() == u0 + 1, "a colleague with a real invitation needs no payment", (r, x)); MT = d.get("token"); s, q, r = rpc("auth.passkey.register.options", {}, MT); MK = Key(); s, d, r = rpc("auth.passkey.register.verify", MK.make(q), MT); t(s == 200, "and makes his passkey in his account", r)

# 6. a false key before the payment
k6, s, r = visit("false", Dev())
for w, x in (("no finger checked", {"flags": 0x41}), ("nobody at the device", {"flags": 0x44}), ("another website", {"origin": "https://anexomail.co"}), ("a page of plain http", {"origin": "http://anexomail.com"}), ("another site inside the key", {"rp": "evil.example"}), ("the answer of a sign-in", {"typ": "webauthn.get"}), ("a question we never asked", {"challenge": b64(secrets.token_bytes(32))}), ("no key inside", {"flags": 0x05})):
    h0 = held("held"); s, d, r = keep(k6, Key(), **x); t(400 <= s < 500 and held("held") == h0, "a key with " + w, r)
h0 = held("held"); s, q, r = rpc("signup.passkey.options", {"key": k6}); s, d, r = rpc("signup.passkey.verify", {**Key().make(q), "key": k4}); t(s >= 400 and held("held") == h0, "the question of one visit answered in another", r)
s, q, r = rpc("signup.passkey.options", {"key": k6}); sql("select set_config('anexo.e298_door','on',false); update public.first_asks298 set until = now() - interval '1 second'"); s, d, r = rpc("signup.passkey.verify", {**Key().make(q), "key": k6}); t(err(r) == "the_question_is_over", "a question of six minutes ago", r)
s, d, r = rpc("signup.passkey.options", {"key": k6}, origin="https://evil.example"); t(s >= 400, "the question asked from another website", r); s, d, r = keep(k6, NK2); t(err(r) == "this_key_is_known", "the key of another account", r)
for x in ({}, {"response": {}}, {"id": "x", "response": {"clientDataJSON": "!!", "attestationObject": "!!"}}, {"response": {"clientDataJSON": b64(b"[]"), "attestationObject": b64(b"\xa1" * 4000)}}, {"response": {"clientDataJSON": b64(b'{"challenge":"abcdefghijklmnop"}'), "attestationObject": b64(b"\x9f" * 50000)}}): s, d, r = rpc("signup.passkey.verify", {**x, "key": k6}); t(400 <= s < 500, "an answer that is none: " + str(x)[:40], (s, r))
ph = Key(); s, d, r = keep(k6, ph, at="cross-platform", tr=["hybrid", "internal"]); t(s == 200 and d["reader"] == "phone", "his phone is known as a phone", r); mc = Key(); s, d, r = keep(k6, mc, at="cross-platform", tr=["usb"]); t(s == 200 and d["reader"] == "machine" and sql(f"select count(*) from public.first_keys298 where credential_id = '{b64(ph.id)}'") == "0", "a fingerprint machine on a cable is known too, and takes the place of the first key", r)
cs = [rpc("signup.passkey.options", {"key": k6}, net="203.0.113.78")[0] for _ in range(27)]; t(cs[-1] == 429, "a flood of questions is slowed", cs[-3:])

# 6b. a test account lives by the rule of every customer (his 1 Jan 2027 11:02 word, SQL E301)
sql("insert into public.test_accounts (email) values ('sara@anexomail.com') on conflict do nothing")
s, d, r = rpc("auth.login", {"email": "sara@anexomail.com", "password": PW}); t(err(r) == "passkey_only" and "token" not in r, "a test account with a passkey: the password alone opens nothing", r)
t(sql("select public.account_class('sara@anexomail.com')") == "test", "the register still keeps the test account apart")
before = len(box()); s, d, r = rpc("auth.recovery.password", {"email": "sara@anexomail.com", "password": PW, "asker": ask}); t("token" not in d and (d.get("link_sent") is True or err(r) == "too_many_links"), "a test account with a recovery inbox needs the link as well", r)
t(sql("select count(*) from public.test_way_drift301()") == "0", "the rule of E301 stands")
sql("delete from public.test_accounts where email = 'sara@anexomail.com'")

# 7. the password rule
for x in ("123456", "abcdef", "abc123", "abc!!!", "123!!!", "a1!", "abcdefghij12345!", "abc 123"): s, d, r = join("weak", "weak@inbox.test.example", k4, Dev(), password=x); t(s == 400 and uid("weak") == "", f"a password without all three: {x!r}", r)

# 8. one plan, one account
s, d, r = join("sara9", "nine@inbox.test.example", k, Dev()); t(err(r) == "plan_has_an_account", "the plan of Sara makes no second account", r); s, d, r = rpc("signup.join", {"key": k}, MT); t(s >= 400, "nor does a colleague take her visit", r)
t(sql("select count(*) from public.first_drift298()") == "0" and json.loads(sql("select public.first_verify298()"))["ok"] is True, "every wall stands and the record verifies", sql("select * from public.first_drift298()"))
lg = open(D + "/engine.log").read(); t("inbox.test" not in lg and "Horse-9" not in lg and "roof.test" not in lg, "the engine's own log names nobody"); x = sql("select coalesce(jsonb_agg(to_jsonb(e))::text, '') from public.first_events298 e"); t("@" not in x and "Sara" not in x, "the record holds no name and no address")
# 9. the first company: one press, ten presses at once, a lost answer, a taken domain, a sleeping database (1 Jan 2027, his 14:39 word: every road a customer can take)
def person(m, country="PK"):
    i, sid = str(uuid.uuid4()), str(uuid.uuid4()); x = sql(f"insert into auth.users (id, email, created_at, last_sign_in_at) values ('{i}', '{m}@anexomail.com', now(), now()); insert into auth.sessions (id, user_id, created_at, updated_at) values ('{sid}', '{i}', now(), now()); insert into public.account_profiles (user_id, email, legal_name, display_name, country_iso2) values ('{i}', '{m}@anexomail.com', '{m}', '{m}', {repr(country) if country else 'null'}) on conflict (user_id) do nothing; insert into public.entitlement_state (user_id, plan) values ('{i}', 'basic') on conflict (user_id) do nothing")
    return i, "h." + b64(json.dumps({"sub": i, "email": m + "@anexomail.com", "session_id": sid}).encode()) + ".s", x
own = lambda i: sql(f"select count(*) from public.organisations where owner_id = '{i}'"); mem = lambda i: sql(f"select count(*) from public.org_members where user_id = '{i}' and role = 'owner'"); OG = "workspace.organisations"
say = lambda r: (json.loads(r).get("error") or {}).get("message", "") if r.startswith("{") else ""
A, TA, x = person("asma"); f = {"name": "Asma Steel", "domain": "asma-steel.com", "first": True}
s, d, r = rpc(OG, f, TA); t(s == 200 and own(A) == "1" and mem(A) == "1", "one press of Continue makes his company and seats its owner", (s, r, x)); idA = d.get("id")
s, d, r = rpc(OG, f, TA); t(s == 200 and d.get("id") == idA and own(A) == "1", "a second press gets the same company, his own domain is not called taken", r)
s, d, r = rpc(OG, {**f, "name": "Another Name", "domain": ""}, TA); t(s == 200 and d.get("id") == idA and own(A) == "1", "another name in a second window makes no second company", r)
sql(f"alter table public.org_members disable trigger user; delete from public.org_members where user_id = '{A}'; alter table public.org_members enable always trigger org_members_last_owner"); s, d, r = rpc(OG, f, TA); t(s == 200 and mem(A) == "1", "a company that was cut off half way is finished by the next press", (r, mem(A)))
sql("alter table public.org_members enable trigger user")
C, TC, x = person("bilal"); g = {"name": "Bilal Cotton", "domain": "", "first": True}
with ThreadPoolExecutor(10) as ex: z = list(ex.map(lambda _: rpc(OG, g, TC), range(10)))
t(own(C) == "1" and len({a[1].get("id") for a in z if a[0] == 200}) == 1, "ten presses in the same moment make one company", ([(a[0], a[2][:90]) for a in z], own(C)))
E1, TE, x = person("carla"); s, d, r = rpc(OG, {"name": "Carla Ltd", "domain": "ASMA-steel.com", "first": True}, TE); t(s == 409 and "already connected" in say(r) and "empty" in say(r) and own(E1) == "0", "the domain of another company: the true reason and what to do", (s, r))
t("Asma" not in r and idA not in r, "and nothing about whose it is"); s, d, r = rpc(OG, {"name": "Carla Ltd", "domain": "", "first": True}, TE); t(s == 200 and own(E1) == "1", "without the domain he goes on at once", r)
G1, TG, x = person("dawud", None); s, d, r = rpc(OG, {"name": "Dawud", "domain": "", "first": True}, TG); t(err(r) == "country_required" and own(G1) == "0", "without a country no company", r)
H1, TH, x = person("elena"); open(D + "/asleep", "w").write("1"); s, d, r = rpc(OG, {"name": "Elena", "domain": "", "first": True}, TH); os.remove(D + "/asleep"); t(s == 503 and "press Continue again" in say(r) and own(H1) == "0", "a sleeping database: plain words, nothing half made", (s, r))
s, d, r = rpc(OG, {"name": "Elena", "domain": "", "first": True, "owner_id": A, "id": idA}, TH); t(s == 200 and d.get("id") != idA and own(H1) == "1" and own(A) == "1", "he can not name another owner or another company", r)
for bad_d in ("gmail.com", "anexomail.com", "x'; drop table organisations; --", "<script>.com", "a" * 300 + ".com"): I1, TI, x = person("f" + secrets.token_hex(4)); s, d, r = rpc(OG, {"name": "F", "domain": bad_d, "first": True}, TI); t(s == 400 and own(I1) == "0" and "operational" not in say(r), f"a domain that is none: {bad_d[:24]!r}", (s, r[:200]))
s, d, r = rpc(OG, {"name": "x", "first": True}); t(s == 401, "a stranger makes no company", r); t("operational_" not in " ".join(say(a[2]) for a in z), "no code word reaches the person")
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
