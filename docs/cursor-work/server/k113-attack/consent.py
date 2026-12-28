# K11.3.E hacker run (his 29 Dec 2026 02:25 word: "REPO MAIN HUMLAY KERO HACKER KI TARAH HARD KERO AUR DEKHO KE SYSTEM SURVIVE KER SAKTA HAI KE NAHI").
# The REAL engine program is attacked on its four consent doors, with a hostile relay behind it. PASS = refused or cleaned. Usage: consent.py <relay log> <mode file>
import json, sys, http.client, secrets, base64, time, socket
LOG, MODE = sys.argv[1], sys.argv[2]
ID = "11111111-2222-4333-8444-555555555555"; out = []
def say(ok, name, seen): out.append(ok); print(("PASS" if ok else "FAIL"), "|", name, "|", str(seen)[:200], flush=True)
def mode(m): open(MODE, "w").write(m)
def got(): return [json.loads(l) for l in open(LOG).read().splitlines()]
def ask(proc, body=None, tok="cust-session-0123456789abcdef", path=None, raw=None, t=40):
    c = http.client.HTTPConnection("127.0.0.1", 3200, timeout=t)
    h = {"content-type": "application/json", "x-ax-nonce": secrets.token_hex(16), "x-forwarded-for": "6.6.6.6, 198.51.100.7"}
    if tok: h["authorization"] = "Bearer " + tok
    c.request("POST", path or "/rpc/" + proc, raw if raw is not None else json.dumps({"input": body}), h)
    r = c.getresponse(); d = r.read().decode(errors="replace"); return r.status, d, {k.lower(): v for k, v in r.getheaders()}
def cd(o, typ="webauthn.get", extra=None): return base64.urlsafe_b64encode(json.dumps({"type": typ, "origin": o, "challenge": "x", **(extra or {})}).encode()).decode().rstrip("=")
def asr(o="https://anexomail.com", **k): return {"id": "cred", "rawId": "cred", "type": "public-key", "response": {"clientDataJSON": cd(o, **k), "authenticatorData": "AA", "signature": "AA", "userHandle": None}}
mode("normal")
n0 = len(got())
r = [ask(p, {}, tok=None)[0] for p in ("consent.inbox", "consent.issue", "consent.decide", "consent.revoke")]; say(set(r) == {401}, "A1 every door without a sign-in", r)
r = [ask(p, {}, tok=t)[0] for p in ("consent.inbox", "consent.issue") for t in ("garbage-token-0123456789", "a b c d e f g h i j k l", "x" * 5000)]; say(set(r) == {401}, "A2 made-up, spaced and 5,000-letter tokens", set(r))
say(len(got()) == n0, "A3 the relay was never asked for a stranger", len(got()) - n0)
s, d, h = ask("consent.inbox", {"org": "other", "user_id": "x"}); rows = json.loads(d)["result"]["data"]["requests"] if s == 200 else []
say(s == 200 and "x-ax-sig" in h and len(rows) == 1, "A4 the person's own inbox works and is signed", (s, h.get("x-ax-sig", "")[:20], len(rows)))
say("SECRET" not in d and "staff" not in d and "\u202e" not in d and "\\u202e" not in d and rows and rows[0]["reason"] == "look evil", "A5 foreign fields, a direction mark and a broken row never reach the screen", d[:160])
g = got()[-1]; say(g["auth"] == "Bearer cust-session-0123456789abcdef" and g["body"] == "{}" and g["path"] == "/api/consent/inbox" and g["xff"] is None, "A6 the relay got only the person's own sign-in and an empty body (no visitor address passed on)", g)
s, d, _ = ask("consent.issue", {"consent": ID, "purpose": "approve", "nonce": "ab" * 16, "user_id": "11111111-1111-4111-8111-111111111111", "org_id": "x", "stepup": ID})
say(json.loads(got()[-1]["body"]) == {"consent": ID, "purpose": "approve", "nonce": "ab" * 16}, "A7 extra fields of an issue call are dropped", got()[-1]["body"])
say(s == 200 and "SECRET" not in d and json.loads(d)["result"]["data"]["challenge"] == "ab" * 32, "A8 the issue answer carries only the step-up fields", d[:140])
n1 = len(got())
bad = [{"consent": "aaaaaaaa-2222-4333-8444-55555555555b".upper(), "purpose": "approve", "nonce": "ab" * 16}, {"consent": ID, "purpose": "own", "nonce": "ab" * 16}, {"consent": ID, "purpose": "approve", "nonce": "ab"}, {"consent": [ID], "purpose": "approve", "nonce": "ab" * 16},
       {"consent": ID + "/../x", "purpose": "approve", "nonce": "ab" * 16}, {"consent": ID, "purpose": "approve", "nonce": "AB" * 16}, None, [], "x"]
r = [ask("consent.issue", b)[0] for b in bad]; say(set(r) == {400} and len(got()) == n1, "A9 nine broken issue shapes, the relay never asked", (set(r), len(got()) - n1))
r = [ask("consent.decide", {"stepup": ID, "decision": "approve", "assertion": asr(o)})[0] for o in ("https://evil.test", "http://anexomail.com", "https://anexomail.com.evil.test", "https://anexomail.com/", "null", "")]
say(set(r) == {400} and len(got()) == n1, "A10 a passkey answer made on another page", set(r))
r = [ask("consent.decide", {"stepup": ID, "decision": "approve", "assertion": asr(typ="webauthn.create")})[0], ask("consent.decide", {"stepup": ID, "decision": "approve", "assertion": asr(extra={"crossOrigin": True})})[0],
     ask("consent.decide", {"stepup": ID, "decision": "approve", "assertion": {"response": {"clientDataJSON": "A" * 20000}}})[0], ask("consent.decide", {"stepup": ID, "decision": "approve", "assertion": "string"})[0]]
say(set(r) == {400} and len(got()) == n1, "A11 a created key, a framed page, a 20 KB answer, a text in place of an answer", r)
r = [ask("consent.decide", {"stepup": ID, "decision": "revoke", "assertion": asr()})[0], ask("consent.revoke", {"stepup": ID, "decision": "approve", "assertion": asr()})[0]]
say(set(r) == {400} and len(got()) == n1, "A12 a decision under the wrong door", r)
s, d, _ = ask("consent.decide", {"stepup": ID, "decision": "deny", "assertion": asr("https://www.anexomail.com")})
g = got()[-1]; say(s == 200 and g["origin"] == "https://www.anexomail.com" and json.loads(d)["result"]["data"] == {"outcome": "ok"}, "A13 a good decision goes on with the page it was made on and comes back cleaned", (s, g["origin"], d[:80]))
mode("panic"); s, d, _ = ask("consent.decide", {"stepup": ID, "decision": "deny", "assertion": asr()}); say(json.loads(d)["result"]["data"] == {"outcome": "unknown"} and "SECRET" not in d, "A14 a forged outcome word becomes unknown", d[:80])
stolen = socket.socket(); stolen.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); stolen.bind(("127.0.0.1", 44499)); stolen.listen(5); stolen.settimeout(0.1)
mode("redirect"); s, d, _ = ask("consent.inbox", {}); hit = False
try: stolen.accept(); hit = True
except Exception: pass
say(s == 502 and not hit, "A15 the relay tries to send the sign-in elsewhere by a redirect", (s, hit))
mode("e500"); s, d, _ = ask("consent.inbox", {}); say(s == 502 and "SECRET" not in d and "panicked" not in d, "A16 an inner crash text never reaches the screen", (s, d[:80]))
mode("huge"); s, d, _ = ask("consent.decide", {"stepup": ID, "decision": "deny", "assertion": asr()}); say(s == 502 and len(d) < 1000, "A17 a 9 MB answer is cut", (s, len(d)))
mode("notjson"); s, d, _ = ask("consent.inbox", {}); say(s == 502 and "SECRET" not in d, "A18 a page in place of an answer", (s, d[:80]))
r = []
for m in ("401", "403", "429"): mode(m); r.append(ask("consent.inbox", {})[0])
say(r == [401, 403, 429], "A19 the relay's refusals keep their meaning", r)
mode("empty"); s, d, h = ask("consent.inbox", {}); say(s == 200 and "x-ax-sig" in h and json.loads(d)["result"]["data"] == {"requests": [], "allowed": True}, "A24 an empty list is an empty list, signed (live fault of 29 Dec 03:1x)", (s, d[:80]))
mode("refused"); s, d, h = ask("consent.inbox", {}); say(s == 200 and "x-ax-sig" in h and json.loads(d)["result"]["data"] == {"requests": [], "allowed": False}, "A25 a person who may not decide is told so and sees nothing", (s, d[:80]))
mode("slow"); t0 = time.time(); s, d, _ = ask("consent.inbox", {}, t=60); dt = time.time() - t0; say(s == 502 and dt < 25, "A20 a relay that never answers does not hold the engine", (s, round(dt, 1)))
mode("normal")
r = [ask("x", {}, path=p)[0] for p in ("/rpc/CONSENT.inbox", "/rpc/consent.inbox%2f..%2fadmin.health", "/rpc/consent..inbox", "/rpc/consent.inboxx", "/rpc/consent.inbox.", "/rpc/consent.")]
say(all(x in (400, 404) for x in r), "A21 look-alike door names (a percent-encoded letter of the same name is the same door)", r)
r = [ask("consent.issue", raw=x)[0] for x in (b'{"input":', b"\xff\xfe", b'{"input":' + b"[" * 4000 + b"]" * 4000 + b"}", b'{"input":{"__proto__":{"a":1}}}')]
say(all(400 <= x < 500 for x in r), "A22 broken, binary, 4,000-deep and prototype bodies on a door that needs fields", r)
c = http.client.HTTPConnection("127.0.0.1", 3200, timeout=10); c.request("GET", "/rpc/health"); say(c.getresponse().status == 200, "A23 the engine is alive after every attack", "alive")
print("FAILS:", out.count(False), "of", len(out)); sys.exit(1 if False in out else 0)
