# AW-COMPANY-TOOLS ATTACK, SANDBOX ONLY: the real engine program and the real SQL E292 are used first as a customer would and then attacked.
import json, sys, time, re, hashlib, subprocess, urllib.request, urllib.error
BASE, DB, BOX = "http://127.0.0.1:3200", sys.argv[1], sys.argv[2]; bad = 0; n = 0; ipn = [0]
def sql(q): return subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True).stdout.strip()
def http(m, path, body=None, tok=None, ct="application/json", ip=None):
    ipn[0] += 1; h = {"content-type": ct, "x-forwarded-for": "6.6.6.6, " + (ip or f"10.{ipn[0] // 250}.{ipn[0] % 250}.7")}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + path, method=m, headers=h, data=None if body is None else (body if isinstance(body, bytes) else body.encode()))
    try: x = urllib.request.urlopen(r, timeout=30); return x.status, x.read().decode(errors="replace"), x.headers
    except urllib.error.HTTPError as e: return e.code, e.read().decode(errors="replace"), e.headers
def rpc(p, inp, tok=None, **k):
    s, t, _ = http("POST", "/rpc/" + p, json.dumps({"input": inp}), tok, **k)
    try: j = json.loads(t)
    except Exception: j = {}
    return s, (j.get("result") or {}).get("data", j) if isinstance(j, dict) and "result" in j else (j.get("data", j) if isinstance(j, dict) else j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:260]))
import base64
def jw(n, u): return n + "." + base64.urlsafe_b64encode(json.dumps({"sub": u}).encode()).decode().rstrip("=") + ".x"
A, S, V, B = jw("alpha-owner", "a1111111-1111-4111-8111-111111111111"), jw("alpha-seller", "a2222222-2222-4222-8222-222222222222"), jw("alpha-viewer", "a3333333-3333-4333-8333-333333333333"), jw("beta-owner", "b1111111-1111-4111-8111-111111111111")
O = "a0000000-0000-4000-8000-0000000000a1"; D1 = "d0000000-0000-4000-8000-0000000000d1"; C = "client@shop.test"; OFF = "77.1.2.3"
src = open("server/rust/toolx_core.rs").read()
doors = re.findall(r'd!\("([a-zA-Z.]+)"', src) + re.findall(r'"([a-zA-Z.]+)"', src.split("pub const OWN")[1].split("];")[0])
# strangers and odd values
miss = [p for p in doors if rpc(p, {})[0] != 401 or rpc(p, {}, "forged")[0] != 401]; t(len(doors) == 25 and not miss, f"all {len(doors)} doors refuse a stranger and a forged sign-in", (len(doors), miss))
odd = [None, 1, "x", "' or 1=1 --", {"a": 1}, [1], [[None]], "\u0000", "9" * 400, -1e99, True]; leak = []
K = ["id", "email", "deal_id", "name", "networks", "days", "url", "kinds", "is_on", "delete", "field", "value", "what", "after", "q", "words", "due_at", "from", "to", "done", "tests", "sort", "open", "shared", "fields", "vals", "object_id", "row_id", "delete_row", "version", "teams", "see", "pipelines", "pipeline_id", "field_id", "entity", "reason", "end", "whole_company", "folder", "mailbox", "remove", "hour", "tz", "subject", "body", "form_id", "colour", "logo", "org_id2", "before"]
for p in doors:
    if p == "org.networks.save": continue
    for o in odd:
        for keys in (K, K[::2], K[1::2]):
            s, x, r = rpc(p, {k: o for k in keys}, A)
            if s >= 500 or re.search(r"PGRST|relation|syntax|ent_[a-z_]+292|psql|ERROR", r): leak.append((p, str(o)[:12], s, r[:200]))
t(not leak, f"{len(doors) * len(odd) * 3} calls with odd values: never a fault, never a word of the database", leak[:4])
# hidden fields
s, x, r = rpc("crm.rights", {"entity": "deal", "field": "value", "see": ["owner", "admin"]}, A); t(s == 200, "the owner hides the value of deals", r)
for p, i in [("crm.export", {"what": "deals"}), ("crm.views", {"tests": []}), ("crm.center", {}), ("crm.search", {"q": "Deal"})]:
    s, x, r = rpc(p, i, S); t(s == 200 and "5000" not in r and "Deal A" in r, "a seller does not see the hidden value: " + p, (s, r))
s, x, r = rpc("crm.export", {"what": "deals"}, A); t("5000" in r, "the owner still sees it", r)
s, x, r = rpc("crm.views", {"tests": [{"field": "value", "op": "at_least", "value": "4000"}]}, S); t(s == 403, "a filter does not give the hidden value away", (s, r))
s, x, r = rpc("crm.report.sales", {}, S); t(s == 403, "a report made from the hidden value is not given", (s, r))
s, x, r = rpc("crm.rights", {"entity": "deal", "field": "value", "see": ["member"]}, S); t(s == 403, "a seller can not give himself the right", (s, r))
s, x, r = rpc("crm.export", {"what": "org_members"}, A); t(s == 400, "another table can not be taken out", (s, r))
s, x, r = rpc("crm.export", {"what": "deals"}, V); t(s == 403, "a viewer takes no file out", (s, r))
sql(f"insert into public.crm_deals (org_id,title,contact_email,stage,value,currency,owner,probability) values ('{O}','=HYPERLINK(\"http://x\")','a@b.test','new',1,'GBP','owner@alpha.test',10)")
s, x, r = rpc("crm.export", {"what": "deals"}, A); t("'=HYPERLINK" in x.get("csv", "") and not re.search(r"(^|,)\"?=", x.get("csv", ""), re.M), "a cell that looks like a formula is made harmless", r)
# keys
s, k, r = rpc("org.api.keyMake", {"name": "Shop", "days": 5}, A); key = k.get("key", ""); t(s == 200 and re.fullmatch(r"axk_[0-9a-f]{48}", key), "a key is made and shown once", (s, r))
t(key[4:] not in subprocess.run(["runuser", "-u", "postgres", "--", "pg_dump", "--data-only", "-t", "public.org_api_keys292", DB], capture_output=True, text=True).stdout, "the key itself stands nowhere in the database"); s, x, r = rpc("org.api.keys", {}, A); t(key not in r and "key256" not in r, "the list shows no key and no hash", r)
g = lambda q, kk=key, m="GET", ip=None: http(m, "/rpc/org.api.read?" + q, None, kk, ip=ip)
s, b, _ = g("what=deals"); t(s == 200 and "Deal A" in b and "Deal B" not in b, "the key reads the deals of its own company only", (s, b))
t(g("what=deals", "axk_" + "0" * 48)[0] == 401 and g("what=deals", A)[0] == 401 and g("what=deals", "axk_' or 1=1")[0] == 401, "a wrong key, a sign-in and an odd key open nothing")
t(g("what=auth.users")[0] == 400 and g("what=deals&after=%27%20or%201")[0] == 200 and g("what=deals&limit=99999999")[0] == 200 and g("what=deals", m="POST")[0] == 405 and g("what=deals", m="DELETE")[0] == 405, "the key can only read, and only the four lists")
c = [g("what=deals")[0] for _ in range(130)]; t(c[-1] == 429, "a key is braked after 120 readings in a minute", c[-3:])
s, x, r = rpc("org.api.keyMake", {"name": "x"}, S); t(s == 403, "a seller makes no key", (s, r)); s, x, r = rpc("org.api.keyMake", {"name": "x"}, B); t(s == 403 and "axk_" not in r, "a smaller package gets no key", (s, r))
kid = sql("select id from public.org_api_keys292 limit 1"); s, x, r = rpc("org.api.keyStop", {"id": kid}, B); t(s in (403, 404), "another company can not stop it", (s, r)); rpc("org.api.keyStop", {"id": kid}, A); t(g("what=deals")[0] == 401, "a stopped key is dead at once")
# sealed fields
s, x, r = rpc("crm.sealed.set", {"email": C, "field": "passport", "value": "GB 123456"}, A); t(s == 200, "a sealed value is saved", (s, r)); w = sql("select sealed from public.crm_sealed292"); t(w and "123456" not in w and b"123456" not in base64.b64decode(w), "the database holds only the seal")
s, x, r = rpc("crm.sealed.get", {"email": C}, A); t("GB 123456" in r, "the owner opens it", (s, r)); s, x, r = rpc("crm.sealed.get", {"email": C}, S); t(s == 403, "a seller does not", (s, r))
sql(f"insert into public.crm_sealed292 (org_id,email,field,sealed,by_who) values ('{O}','other@shop.test','passport','{w}','x')"); s, x, r = rpc("crm.sealed.get", {"email": "other@shop.test"}, A); t("123456" not in r and '"opened":false' in r, "a seal put under another person does not open", (s, r))
t(sql("select count(*) from public.crm_looks291 where kind='sealed'") >= "2", "every opening is written down")
# event calls
for u in ["http://a.test/x", "https://127.0.0.1/x", "https://localhost/x", "https://a.test:8443/", "https://u:p@a.test/", "https://169.254.169.254/latest", "https://localhost.localdomain/x", "file:///etc/passwd", "https://[::1]/"]:
    s, x, r = rpc("org.events.save", {"url": u, "kinds": ["quote"]}, A); t(s == 400 and "axs_" not in r, "no event call to " + u, (s, r))
# an address that turned into an inside one later is not called
sql(f"insert into public.org_event_targets292 (id,org_id,url,kinds,sealed,by_who) values ('e0000000-0000-4000-8000-0000000000e1','{O}','https://localhost.localdomain/x',array['deal.stage'],repeat('A',60),'owner@alpha.test')"); sql(f"update public.crm_deals set stage='won' where id='{D1}'")
for _ in range(30):
    if sql("select count(*) from public.org_event_out292 where last_error is not null") != "0": break
    time.sleep(1)
t("won" in sql("select body from public.org_event_out292") and sql("select state||last_error from public.org_event_out292").startswith("queued"), "a call that can not be opened waits and is told", sql("select state,last_error from public.org_event_out292"))
s, x, r = rpc("org.events.list", {}, A); t("sealed" not in r and "AAAA" not in r, "the list shows no secret", r); s, x, r = rpc("org.events.list", {}, B); t("localhost" not in r, "another company sees no address", (s, r))
# logo
png = "data:image/png;base64," + base64.b64encode(bytes.fromhex("89504e470d0a1a0a") + b"0" * 60).decode()
s, x, r = rpc("org.brand.set", {"name": "Alpha", "colour": "#112233", "logo": png}, A); t(s == 200, "a logo is saved", (s, r))
for l in ["data:image/svg+xml;base64,PHN2Zz4=", "data:image/png;base64," + base64.b64encode(b"<script>alert(1)</script>").decode(), "https://x.test/a.png", "data:image/png;base64,AAAA\"><script>"]:
    s, x, r = rpc("org.brand.set", {"logo": l}, A); t(s == 400, "not a picture: " + l[:26], (s, r))
s, x, r = rpc("crm.portal.link", {"email": C}, A); tk = ""
for _ in range(40):
    try: tk = (re.findall(r"/c/([0-9a-f]{64})", open(BOX).read()) or [""])[0]
    except FileNotFoundError: pass
    if tk: break
    time.sleep(1)
s, x, r = rpc("crm.portal.brand", {"token": tk}); t(s == 200 and "#112233" in r, "the customer's page gets the logo", (s, r[:200])); s, x, r = rpc("crm.portal.brand", {"token": "0" * 64}); t("Alpha" not in r, "a wrong link gets none", r)
# hold and keeping time
rpc("org.hold", {"email": C, "reason": "a court case"}, A); r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-d", DB, "-c", f"delete from public.crm_deals where id='{D1}'"], capture_output=True, text=True).stderr; t("legal hold" in r and sql(f"select count(*) from public.crm_deals where id='{D1}'") == "1", "a held deal can not be deleted, not even by the database owner by accident", r)
s, x, r = rpc("org.hold", {"end": sql("select id from public.org_holds292"), "reason": "it is over"}, S); t(s == 403, "a seller ends no hold", (s, r)); s, x, r = rpc("org.keep", {"folder": "inbox", "days": "1"}, A); t(s == 400, "a keeping time of one day is refused", (s, r)); s, x, r = rpc("org.keep", {"folder": "inbox", "days": "365"}, S); t(s == 403, "a seller sets no keeping time", (s, r))
# search and centre
s, x, r = rpc("crm.search", {"q": "Deal"}, B); t("Deal A" not in r, "a search does not cross companies", (s, r)); s, x, r = rpc("crm.search", {"q": "%%"}, A); t("Deal A" not in r, "a percent sign finds nothing extra", (s, r)); s, x, r = rpc("crm.center", {}, B); t("Deal A" not in r, "the centre does not cross companies", (s, r)); s, x, r = rpc("crm.center", {}, A); t("coming soon" in r and "Deal A" in r, "the centre stands and the ANEXOChat room says coming soon", r)
# a form answer can not flood a person
fid = "f0000000-0000-4000-8000-0000000000f1"; s, x, r = rpc("crm.form.answer", {"form_id": fid, "subject": "Thank you", "body": "We got it."}, A); t(s == 200, "a form gets an answer mail", (s, r)); s, x, r = rpc("crm.form.answer", {"form_id": fid, "subject": "x", "body": "x"}, B); t(s in (403, 404), "another company writes no answer for it", (s, r))
sql(f"insert into public.crm_leads (org_id,email,source,owner,state) select '{O}','victim@x.test','form:0123456789abcdef','owner@alpha.test','new' from generate_series(1,20) on conflict (org_id, email) do nothing"); sql("select public.ent_tick292()"); sql(f"delete from public.crm_leads where org_id='{O}' and email='victim@x.test'"); sql(f"insert into public.crm_leads (org_id,email,source,owner,state) values ('{O}','victim@x.test','form:0123456789abcdef','owner@alpha.test','new')"); sql("select public.ent_tick292()"); t(sql("select count(*) from public.crm_outbox291 where rcpt='victim@x.test'") == "1", "twenty forms with one address send one mail", sql("select count(*) from public.crm_outbox291 where rcpt='victim@x.test'"))
http("GET", "/rpc/crm.form.page?f=0123456789abcdef"); time.sleep(1); t(sql("select views from public.crm_form_extra292") == "1", "a look at the form is counted", sql("select views from public.crm_form_extra292"))
t(int(sql("select coalesce(sum(bit_count(seen)),0) from public.org_uptime292 where part='mail'") or 0) >= 1, "the mail server is measured too")
# support access: signed lines, a mail to the owner, and nobody else reads the record
co = "c0000000-0000-4000-8000-0000000000c1"; sql(f"select public.support_receipt_add290('{O}','{co}','asked','CASE-0001','metadata',null,'')"); mb = lambda: open(BOX).read() if __import__("os").path.exists(BOX) else ""
for _ in range(60):
    if "CASE-0001" in mb() and sql("select count(*) from public.support_receipts290 where sig is null") == "0": break
    time.sleep(1)
m = [json.loads(z) for z in mb().splitlines() if "CASE-0001" in z]; t(len(m) == 1 and m[0]["env"][1] == "RCPT TO:<owner@alpha.test>" and "Auto-Submitted" in m[0]["data"], "the owner gets one mail at once, nobody else", m)
time.sleep(25); t(len([z for z in mb().splitlines() if "CASE-0001" in z]) == 1, "and it is not sent again")
s, x, r = rpc("consent.receipts", {}, A, ip=OFF); L = (x.get("lines") or [{}])[0]; t(s == 200 and x.get("verifies") is True and L.get("kind") == "asked" and len(L.get("sig") or "") > 4000, "the owner reads a line with both signatures", (s, r[:300]))
for w, who in [(S, "a seller"), (V, "a viewer")]: s, x, r = rpc("consent.receipts", {}, w); t("CASE-0001" not in r, who + " does not read the record of support access", (s, r))
s, x, r = rpc("consent.receipts", {}, B); t(s == 403 and "CASE" not in r, "a package without support access has no such door", (s, r)); s, x, r = rpc("consent.receipts", {"org_id": O}, B); t("CASE" not in r, "naming another company changes nothing", (s, r))
# office networks last: they close the house
s, x, r = rpc("org.networks.save", {"networks": [{"net": "77.1.2.0/24", "name": "Office"}]}, A, ip="8.8.4.4"); t(s == 409, "the owner can not lock himself out", (s, r)); s, x, r = rpc("org.networks.save", {"networks": [{"net": "77.1.2.0/24", "name": "Office"}]}, A, ip=OFF); t(s == 200, "the office network is saved", (s, r))
t(rpc("crm.search", {"q": "Deal"}, A, ip=OFF)[0] == 200 and rpc("crm.search", {"q": "Deal"}, S, ip="8.8.4.4")[0] == 403, "inside opens, outside does not")
s, b, _ = http("POST", "/rpc/crm.search", json.dumps({"input": {"q": "Deal"}}), S, ip="77.1.2.9, 8.8.4.4"); t(s == 403, "writing the office address into the head of the call changes nothing", (s, b))
bad2 = [p for p in ["mail.threads", "calendar.events", "crm.board", "org.members", "workspace.package", "crm.quotes.list"] if http("POST", "/rpc/" + p, '{"input":{}}', S, ip="8.8.4.4")[0] != 403]; t(not bad2, "from outside every other door is closed too", bad2)
t(rpc("crm.search", {"q": "Deal"}, B, ip="8.8.4.4")[0] != 403 or "network" not in rpc("crm.search", {"q": "Deal"}, B, ip="8.8.4.4")[2], "another company is not touched by it")
t(sql("select count(*) from public.ent_drift292()") == "0" and sql(f"select public.crm_verify291('{O}') ->> 'ok'") == "true", "after it no wall moved and the record verifies")
print(f"ATTACKS {n} FAILS {bad}"); sys.exit(1 if bad else 0)
