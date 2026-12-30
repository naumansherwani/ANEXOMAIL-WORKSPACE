# AW-CRM-SALES ATTACK, SANDBOX ONLY: the real engine program and the real SQL E291 are used first as a customer would and then attacked.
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
A, S, V, B = "alpha-owner", "alpha-seller", "alpha-viewer", "beta-owner"; C = "client@shop.test"
ln = [{"what": "Work", "qty": "2", "price": "100.00"}]
# the honest road
s, q, r = rpc("crm.quotes.save", {"title": "Roof", "email": C, "currency": "GBP", "lines": ln, "tax_percent": 20, "deal_id": "d0000000-0000-4000-8000-0000000000d1", "total": "1.00"}, A); qid = q.get("id") or (q.get("quote") or {}).get("id")
t(s == 200 and qid, "a quote is saved over the real engine", r)
s, l, r = rpc("crm.quotes.list", {"id": qid}, A); Q = (l.get("quotes") or [{}])[0]
t(float(Q.get("total") or 0) == 240.0, "the total is worked out by the database, the total sent by the browser is ignored", r)
s, x, r = rpc("crm.quotes.send", {"id": qid, "version": Q.get("version")}, A); t(s == 200, "the quote is sent", r)
def mails(): 
    try: return [json.loads(z) for z in open(BOX)]
    except FileNotFoundError: return []
for _ in range(40):
    if mails(): break
    time.sleep(1)
M = mails(); d = M[0]["data"] if M else ""; tk = (re.findall(r"/c/([0-9a-f]{64})", d) or [""])[0]
t(len(M) == 1 and M[0]["env"] == ["MAIL FROM:<owner@alpha.test>", f"RCPT TO:<{C}>"] and tk, "one mail reached the mail server with the customer's own link", M[:1])
for _ in range(10):  # the mail server answers first, the engine clears the link right after; at most ten seconds, then it is a fault
    if sql("select count(*) from public.crm_outbox291 where link is not null") == "0": break
    time.sleep(1)
t(sql("select count(*) from public.crm_outbox291 where link is not null") == "0", "after sending the link stands nowhere in the database")
t(tk and sql(f"select count(*) from public.crm_portal291 p where p::text like '%{tk}%'") == "0", "the page table holds only a hash of the link")
s, p, r = rpc("crm.portal.open", {"token": tk}); pq = (p.get("quotes") or [{}])[0]; t(s == 200 and pq.get("total") is not None, "the customer opens his page", r)
t("owner@alpha" not in r and "deal_id" not in r and "renews_on" not in r, "the customer never sees inside facts", r)
h = pq.get("text256", "")
for name, inp, why in [("a yes for another text", {"yes": True, "name": "Al Client", "text256": "0" * 64}, 409), ("no answer", {"name": "Al", "text256": h}, 400), ("a yes as a word", {"yes": "true", "name": "Al Client", "text256": h}, 400), ("no name", {"yes": True, "name": " \u202e ", "text256": h}, 400), ("another quote id", {"yes": True, "name": "Al Client", "text256": h, "id": "d0000000-0000-4000-8000-0000000000d2"}, 404)]:
    s, x, r = rpc("crm.quote.sign", {"token": tk, "id": qid, **inp}); t(s == why, "signing refused: " + name, (s, r))
if not h: s, x, r = rpc("crm.quote.sign", {"token": tk, "id": qid, "yes": True, "name": "Al Client", "text256": ""}); h = sql(f"select encode(sha256(convert_to(public.crm_quote_text291(q),'UTF8')),'hex') from public.crm_quotes291 q where id='{qid}'")
s, x, r = rpc("crm.quote.sign", {"token": tk, "id": qid, "yes": True, "name": "Al Client", "text256": h}); t(s == 200 and x.get("state") == "signed", "the right yes signs", (s, r))
s, x, r = rpc("crm.quote.sign", {"token": tk, "id": qid, "yes": False, "text256": h}); t(s == 409, "a signed quote can not be declined", (s, r))
s, x, r = rpc("crm.quotes.save", {"id": qid, "version": Q.get("version"), "title": "Roof", "email": C, "currency": "GBP", "lines": [{"what": "Work", "qty": "1", "price": "1"}]}, A); t(s in (400, 409), "a signed quote can not be rewritten", (s, r))
# another company, a viewer, a stranger
for p, inp in [("crm.quotes.list", {"id": qid}), ("crm.invoices.list", {}), ("crm.tickets.list", {}), ("crm.rules.list", {})]:
    s, x, r = rpc(p, inp, B); t(s == 403 or (s == 200 and qid not in r), f"another company gets nothing: {p}", (s, r))
s, x, r = rpc("crm.notes.add", {"client_id": "a4444444-4444-4444-8444-444444444444", "body": "x", "deal_id": "d0000000-0000-4000-8000-0000000000d1"}, B); t(s in (400, 403, 404), "another company can not write on a deal", (s, r))
s, x, r = rpc("crm.timeline.all", {"email": C, "org_id": "a0000000-0000-4000-8000-0000000000a1"}, B); t("Roof" not in r, "naming another company in the call changes nothing", (s, r))
s, x, r = rpc("crm.quotes.save", {"title": "x", "email": C, "currency": "GBP", "lines": ln}, V); t(s == 403, "a viewer can not write a quote", (s, r))
s, x, r = rpc("crm.rules.save", {"name": "x"}, S); t(s == 403, "a seller can not write rules", (s, r))
s, x, r = rpc("crm.looks", {}, S); t(s == 403, "a seller can not read who looked", (s, r))
doors = re.findall(r'd!\("([a-zA-Z.]+)"', open("server/rust/salesx_core.rs").read())
miss = [p for p in doors + ["crm.company.details"] if rpc(p, {})[0] != 401 or rpc(p, {}, "forged")[0] != 401]; t(len(doors) > 50 and not miss, f"all {len(doors) + 1} doors refuse a stranger and a forged sign-in", miss)
odd = [None, 1, "x", "' or 1=1 --", {"a": 1}, [1], "\u0000", "9" * 400, -1e99, True]; leak = []
for p in doors:
    for o in odd:
        keys = ["id", "email", "deal_id", "thread_id", "name", "rule", "lines", "notes", "emails", "kinds", "before", "limit", "version", "days", "rules", "def", "read", "document", "when", "then", "steps", "body", "client_id", "tz", "monday_to", "group_id", "address", "hours", "p_user", "delete"]
        s, x, r = rpc(p, {k: o for k in keys}, A)
        if s >= 500 or re.search(r"PGRST|relation|syntax|crm_[a-z_]+291|psql|ERROR", r): leak.append((p, str(o)[:12], s, r[:160]))
t(not leak, f"{len(doors) * len(odd)} calls with odd values: never a fault, never a word of the database", leak[:4])
t(sql("select count(*) from public.crm_drift291()") == "0" and sql("select public.crm_verify291('a0000000-0000-4000-8000-0000000000a1') ->> 'ok'") == "true", "after it the record verifies and no wall moved")
# the customer doors
for tok in ["", "0" * 64, tk.upper(), tk[:-1], tk + "' or '1'='1", {"$ne": 1}, [tk]]:
    s, x, r = rpc("crm.portal.open", {"token": tok}); t(s == 410, "a wrong link opens nothing: " + str(tok)[:14], (s, r))
s, x, r = rpc("crm.portal.ticket", {"token": tk, "subject": "Help\r\nBcc: x@y.zz", "body": "<script>1</script>"}); t(s == 200, "the customer writes a request", (s, r))
s, x, r = rpc("crm.invoices.save", {"title": "Inv", "email": C, "currency": "GBP", "lines": ln, "due_on": time.strftime("%Y-%m-%d", time.gmtime(time.time() + 14 * 86400)), "pay_words": "Bank 1"}, A); iid = (x.get("invoice") or {}).get("id"); t(s == 200 and iid, "an invoice is saved", (s, r)); s, x, r = rpc("crm.invoices.send", {"id": iid}, A); t(s == 200, "an invoice is sent", (s, r))
s, x, r = rpc("crm.invoices.paid", {"id": iid, "amount": "-5", "once": "a"}, A); t(s == 400, "a negative payment is refused", (s, r))
s, x, r = rpc("crm.portal.link", {"email": C, "stop": True}, A); s, x, r = rpc("crm.portal.open", {"token": tk}); t(s == 410, "a stopped link is dead at once", (s, r))
codes = [rpc("crm.portal.open", {"token": "0" * 64}, ip="9.9.9.9")[0] for _ in range(130)]; t(codes[-1] == 429 and codes[0] == 410, "guessing links from one place is stopped", codes[-3:])
t(rpc("crm.portal.open", {"token": "0" * 64}, ip="8.8.8.8")[0] == 410, "another visitor is not held by it")
v6 = [rpc("crm.portal.open", {"token": "0" * 64}, ip=f"2001:db8:1:1::{i:x}")[0] for i in range(130)]; t(v6[-1] == 429, "new addresses of one IPv6 network do not free a guesser", v6[-3:])
# stop page, form page
s, x, r = rpc("crm.consent.set", {"email": C, "kind": "mails", "given": True, "how": "asked by phone"}, A)
st = sql("select token from public.crm_consents291 limit 1") or sql(f"select public.crm_stop_token291('a0000000-0000-4000-8000-0000000000a1','{C}')")
s, b, hd = http("GET", "/rpc/crm.mail.stop?t=" + st); t(s == 200 and "<button" in b and sql(f"select count(*) from public.crm_consents291 where token='{st}' and not given") == "0", "a mail scanner that opens the stop link stops nothing", (s, b[-200:]))
s, b, hd = http("POST", "/rpc/crm.mail.stop?t=" + st, "List-Unsubscribe=One-Click", ct="application/x-www-form-urlencoded"); t(s == 200 and sql(f"select given from public.crm_consents291 where token='{st}'") == "f", "one click of the mail program stops them", (s, b[-200:]))
s, b, hd = http("GET", '/rpc/crm.mail.stop?t=%22%3E%3Cscript%3E1%3C/script%3E'); t(s == 410 and "<script" not in b, "a script in the stop link is not shown", (s, b[-200:]))
s, b, hd = http("GET", "/rpc/crm.form.page?f=0123456789abcdef"); t(s == 200 and "<script" not in b and "<img" not in b and "frame-ancestors *" in hd.get("content-security-policy", "") and "default-src 'none'" in hd.get("content-security-policy", ""), "a form with script in its name and labels shows as plain text and may stand on any website", (s, b[:900]))
s, b, hd = http("POST", "/rpc/crm.form.page?f=0123456789abcdef", f"email=new%40lead.test&size=B&_hp=&_at={int(time.time() * 1000) - 9000}", ct="application/x-www-form-urlencoded"); t(s == 200 and sql("select count(*) from public.crm_leads where email='new@lead.test'") == "1", "a sent form becomes one lead", (s, b[-200:]))
s, b, hd = http("POST", "/rpc/crm.form.page?f=0123456789abcdef", f"email=bot%40lead.test&_hp=x&_at=1", ct="application/x-www-form-urlencoded"); t(sql("select count(*) from public.crm_leads where email='bot@lead.test'") == "0", "a robot that fills the hidden box makes no lead", (s, b[-200:]))
s, b, hd = http("POST", "/rpc/crm.form.page?f=0123456789abcdef", "a=" + "x" * 60000, ct="application/x-www-form-urlencoded"); t(s == 413, "a giant form is refused", s)
# the reader of outside pages
for dom in ["127.0.0.1", "localhost", "169.254.169.254", "[::1]", "shop.test@127.0.0.1", "10.0.0.1", "metadata.google.internal"]:
    s, x, r = rpc("crm.company.details", {"domain": dom}, A); t(s in (400, 502) and "title" not in r, "the page reader does not go to " + dom, (s, r))
sql("insert into public.crm_deals (org_id,title,contact_email,stage,value,currency,owner,probability) values ('a0000000-0000-4000-8000-0000000000a1','L','a@localhost.localdomain','new',1,'GBP','owner@alpha.test',10)")
s, x, r = rpc("crm.company.details", {"domain": "localhost.localdomain"}, A); t(s == 502, "even with a contact there, an inside address is never read", (s, r))
s, x, r = rpc("crm.form.embed", {"form_id": "f0000000-0000-4000-8000-0000000000f1"}, A); t(s == 200 and "<script" not in (x.get("code") or "<script"), "the lines for the company's own website carry no script", (s, r))
time.sleep(20); al = mails(); hd = [m["data"].split("\r\n\r\n")[0] for m in al]
t(all(not re.search(r"(?m)^(Bcc|Cc):", z) for z in hd) and all(len(m["env"]) == 2 for m in al), f"no mail of {len(al)} carries a hidden receiver", hd)
t(sql("select public.crm_verify291('a0000000-0000-4000-8000-0000000000a1') ->> 'ok'") == "true", "the sales record still verifies")
print(f"ATTACKS {n} FAILS {bad}"); sys.exit(1 if bad else 0)
