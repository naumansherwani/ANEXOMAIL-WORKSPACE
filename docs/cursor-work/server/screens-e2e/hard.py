# SANDBOX ONLY. hard.py <database> <mail box file>: his 29 Dec 2026 13:39 message, TASK 1 and TASK 2, each box really done through the real engine and read back from the database.
import json, sys, re, time, subprocess, urllib.request, urllib.error
DB, BOX = sys.argv[1], sys.argv[2]; bad = n = 0; ip = [0]
O = "a0000000-0000-4000-8000-0000000000a1"; U = "a1111111-1111-4111-8111-111111111111"
def jw(n, u): return n + "." + __import__("base64").urlsafe_b64encode(json.dumps({"sub": u}).encode()).decode().rstrip("=") + ".x" # a sign-in shaped like the real one
A, S = jw("alpha-owner", U), jw("alpha-seller", "a2222222-2222-4222-8222-222222222222")
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-q", "-At", "-v", "ON_ERROR_STOP=1", "-d", DB, "-c", q], capture_output=True, text=True); return r.stdout.strip() if r.returncode == 0 else "SQL " + r.stderr.strip()[:300]
def http(m, path, body=None, tok=None, addr=None):
    ip[0] += 1; h = {"content-type": "application/json", "x-forwarded-for": addr or f"203.0.{ip[0] // 250}.{ip[0] % 250 + 1}"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request("http://127.0.0.1:3200" + path, method=m, headers=h, data=None if body is None else json.dumps(body).encode())
    try: x = urllib.request.urlopen(r, timeout=30); return x.status, x.read().decode(errors="replace")
    except urllib.error.HTTPError as e: return e.code, e.read().decode(errors="replace")
def rpc(p, inp, tok=None, addr=None):
    s, t = http("POST", "/rpc/" + p, {"input": inp}, tok, addr)
    try: j = json.loads(t)
    except Exception: j = {}
    return s, ((j.get("result") or {}).get("data") or j) if isinstance(j, dict) else j, t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("PASS | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:330]), flush=True)
def until(q, want, secs=100):
    v = ""
    for _ in range(secs):
        v = sql(q)
        if want(v): return v
        time.sleep(1)
    return v
def mails():
    try: return [json.loads(z) for z in open(BOX)]
    except FileNotFoundError: return []
def plan(p): sql(f"update public.trial_accounts set plan='{p}' where user_id='{U}'"); time.sleep(1.5)

print("== TASK 1")
row = {"email": "twin@acme.test", "display_name": "Tara Twin", "company": "Acme Ltd"}
s, a, r = rpc("crm.leadsImport", {"rows": [row]}, A); s2, b, r2 = rpc("crm.leadsImport", {"rows": [row]}, A)
t(s == 200 and s2 == 200 and sql("select count(*) from public.crm_leads where email='twin@acme.test'") == "1" and b.get("created") == 0, "the same contact imported twice is found and stays one record", (r, r2))
rpc("crm.leadsImport", {"rows": [{"email": "tara@acme.test", "display_name": "Tara Twin", "company": "ACME LTD"}]}, A)
s, d, r = rpc("crm.dups.list", {"kind": "lead"}, A); g = next((x for x in d.get("groups", []) if any(y["email"] == "twin@acme.test" for y in x["records"])), {})
t(g.get("score") == 90, "the same person under a second address is suggested with 90 out of 100", r)
if g:
    ids = [x["id"] for x in g["records"]]; s, m, r = rpc("crm.merge", {"kind": "lead", "keep": ids[0], "drop": ids[1:]}, A); t(s == 200 and sql("select count(*) from public.crm_leads where company ilike 'acme ltd'") == "1", "one press merges them into one record", r)

sql(f"insert into public.crm_leads (email, owner, org_id, state) values ('sam@newfirm.test', 'owner@alpha.test', '{O}', 'new')")
found = json.dumps({"name": "New Firm", "industry": "Roofing", "size": "11 to 50", "title": "New Firm, roofs", "url": "https://newfirm.test/"})
sql(f"select public.crm_company_details291('{U}', 'newfirm.test', '{found}')"); s, d, r = rpc("crm.company.details", {"domain": "newfirm.test"}, A); x = d.get("details") or {}
t((x.get("name"), x.get("industry"), x.get("size")) == ("New Firm", "Roofing", "11 to 50") and sql("select company from public.crm_leads where email='sam@newfirm.test'") == "New Firm", "only an email: name, industry and size stand there and the empty company is filled", r)
s, d, r = rpc("crm.company.details", {"domain": "gmail.com"}, A); t(d.get("personal") is True, "an address at a public mail service is not taken for a company", r)

s, f, r = rpc("crm.forms.save", {"name": "Contact us", "fields": [{"key": "email", "label": "Email", "kind": "email", "required": True}, {"key": "name", "label": "Name", "kind": "text", "required": False}]}, A)
fid = f.get("id"); s, e, r2 = rpc("crm.form.embed", {"form_id": fid}, A); t(s == 200 and "iframe" in r2 or "script" in r2, "a form gives its lines for another website", (r, r2))
s, x, r = rpc("crm.form.submit", {"slug": f.get("slug"), "data": {"email": "visitor@other.test", "name": "Vera Visitor"}, "ms": 9000, "hp": ""}); t(s == 200 and sql(f"select count(*) from public.crm_leads where email='visitor@other.test' and org_id='{O}'") == "1", "sent from outside with no sign-in, the lead stands in the CRM at once", r)

s, x, r = rpc("crm.notes.sync", {"notes": [{"client_id": "b7777777777747778777777777777777", "email": "client@shop.test", "body": "Written without internet", "written_at": "2026-12-20T08:00:00Z"}]}, A)
s, d, r2 = rpc("crm.timeline.all", {"email": "client@shop.test"}, A); t("Written without internet" in r2 and "2026-12-20T08:00" in r2, "a note written offline arrives later and stands at the time it was written", (r, r2[:300]))

s, x, r = rpc("crm.sealed.set", {"email": "client@shop.test", "field": "iban", "value": "GB00SECRET"}, A); s1, x, r1 = rpc("crm.sealed.get", {"email": "client@shop.test"}, S); s2, x, r2 = rpc("crm.sealed.get", {"email": "client@shop.test"}, A)
t(s == 200 and s1 == 403 and "GB00SECRET" not in r1 and "GB00SECRET" in r2 and "GB00SECRET" not in sql("select string_agg(s::text, '') from public.crm_sealed292 s"), "a sealed detail: the manager reads it, a seller is refused, the database holds only the sealed form", (r, r1, r2[:200]))

sql(f"insert into auth.users (id, email) values ('a4444444-4444-4444-8444-444444444444','third@alpha.test') on conflict do nothing; insert into public.org_members (org_id, user_id, email, role, status) values ('{O}','a4444444-4444-4444-8444-444444444444','third@alpha.test','member','active')")
s, g, r = rpc("crm.groups.save", {"name": "Turn team", "people": ["owner@alpha.test", "seller@alpha.test", "third@alpha.test"]}, A); s, x, r2 = rpc("crm.rules.save", {"name": "New leads by turn", "when": {"kind": "lead_new"}, "if": [], "then": [{"do": "turn", "id": g.get("id")}], "is_on": True}, A)
t(s == 200, "a rule: a new lead goes to the next person", (r, r2)); time.sleep(1.2)
rpc("crm.leadsImport", {"rows": [{"email": f"lead{i}@five.test", "display_name": f"Lead {i}", "company": ""} for i in range(5)]}, A)
q = "select string_agg(k::text, ',' order by k) from (select count(*) k from public.crm_leads where email like 'lead%@five.test' and owner in ('owner@alpha.test','seller@alpha.test','third@alpha.test') group by owner) z"
v = until(q, lambda v: v == "1,2,2"); t(v == "1,2,2", "five leads at once are shared 2, 2 and 1 among three people", v)

rpc("crm.sla.save", {"kind": "deal", "hours": 168, "warn_hours": 24}, A); rpc("crm.rules.save", {"name": "Quiet a week", "when": {"kind": "deal_idle", "days": "7"}, "if": [], "then": [{"do": "tell_manager"}, {"do": "mail_manager"}], "is_on": True}, A); had = len(mails())
sql("begin; set local session_replication_role=replica; update public.crm_deals set updated_at=now()-interval '8 days', stage='new' where id='d0000000-0000-4000-8000-0000000000d1'; commit")
s, d, r = rpc("crm.sla.state", {}, A); t(any(x.get("late") and x.get("ref", "").endswith("d1") for x in d.get("waiting", [])), "a deal quiet for 8 days is marked late", r)
v = until("select count(*) from public.crm_alerts291 where person='owner@alpha.test' and words like 'Quiet a week%'", lambda v: v not in ("", "0")); t(v not in ("", "0"), "the manager is told in the app", v)
for _ in range(60):
    if any("Quiet a week" in m["data"] for m in mails()[had:]): break
    time.sleep(1)
t(any("Quiet a week" in m["data"] and "owner@alpha.test" in str(m["env"]) for m in mails()[had:]), "the manager gets the email", mails()[had:][:1])

s, q1, r = rpc("crm.quotes.save", {"title": "Golden roof", "email": "client@shop.test", "currency": "GBP", "lines": [{"what": "Work", "qty": "2", "price": "100"}], "tax_percent": 20, "deal_id": "d0000000-0000-4000-8000-0000000000d1"}, A); q1 = q1.get("quote") or q1; qid = q1.get("id"); had = len(mails())
s, x, r = rpc("crm.quotes.send", {"id": qid, "version": q1.get("version")}, A)
for _ in range(60):
    if any("/c/" in m["data"] for m in mails()[had:]): break
    time.sleep(1)
tk = next(iter(re.findall(r"/c/([0-9a-f]{64})", " ".join(m["data"] for m in mails()[had:]))), ""); s, p, r = rpc("crm.portal.open", {"token": tk}); pq = next((z for z in p.get("quotes", []) if z["id"] == qid), {})
s, x, r = rpc("crm.quote.sign", {"token": tk, "id": qid, "yes": True, "name": "Al Client", "text256": pq.get("text256", "")}); t(s == 200 and sql(f"select state from public.crm_quotes291 where id='{qid}'") == "signed", "the client opens his link and signs, the quote is signed", r)
v = until(f"select count(*) from public.crm_alerts291 where person='owner@alpha.test' and words ilike '%signed%'", lambda v: v not in ("", "0"), 60); t(v not in ("", "0"), "the owner is told about the signature", v)

s, i1, r = rpc("crm.invoices.save", {"title": "Golden invoice", "email": "client@shop.test", "currency": "GBP", "lines": [{"what": "Work", "qty": "1", "price": "240"}], "due_on": "2027-01-15"}, A); iv = i1.get("invoice") or i1; iid = iv.get("id")
s, x, r2 = rpc("crm.invoices.send", {"id": iid}, A); s, x, r3 = rpc("crm.invoices.paid", {"id": iid, "amount": "240", "client_id": "c7777777777747778777777777777777", "paid_on": "2026-12-29", "how": "bank"}, A)
t(sql(f"select state from public.crm_invoices291 where id='{iid}'") == "paid", "the money is written down and the invoice is paid", (r, r2, r3)); s, d, r = rpc("crm.timeline.all", {"email": "client@shop.test"}, A); t("Golden invoice" in r, "the paid invoice stands in the client's timeline", r)

s, x, r = rpc("org.networks.save", {"networks": [{"net": "77.1.2.0/24", "name": "Office"}]}, A, "77.1.2.9"); s1, x, r1 = rpc("crm.search", {"q": "Deal"}, S, "8.8.4.4"); s2, x, r2 = rpc("crm.search", {"q": "Deal"}, S, "77.1.2.10")
t(s == 200 and s1 == 403 and s2 == 200, "from a wrong network the person is refused, from the office he works", (r, r1, r2[:200])); rpc("crm.search", {"q": "Deal"}, S, "8.8.4.4")
t(sql(f"select count(*)||'|'||max(actor)||'|'||max(target) from public.org_audit_chain where org_id='{O}' and action='refused:network'") == "1|seller@alpha.test|8.8.4.4", "the refused try stands once in the company's audit record", sql("select * from public.org_audit_chain order by seq desc limit 2"))
rpc("org.networks.save", {"networks": []}, A, "77.1.2.9")

print("== TASK 2"); time.sleep(1)
sql(f"delete from public.crm_deals where org_id='{O}'; delete from public.crm_forms where org_id='{O}'; delete from public.crm_pipeline_stages where pipeline_id in (select id from public.crm_pipelines where scope='{O}'); delete from public.crm_pipelines where scope='{O}'; delete from public.crm_rules291 where org_id='{O}'")
open_ = lambda k: [{"label": f"Step {i}", "probability": 10 + i, "kind": "open"} for i in range(k)] + [{"label": "Won", "probability": 100, "kind": "won"}, {"label": "Lost", "probability": 0, "kind": "lost"}]
form = lambda i: {"name": f"Form {i}", "fields": [{"key": "email", "label": "Email", "kind": "email", "required": True}]}
def calm(s, x, r, code, what): t(s in (402, 403, 409) and code in r and not re.search(r"PGRST|ERROR|crm_|panic", r), what, (s, r))
plan("business"); s, l, r = rpc("crm.pipelines.list", {}, A); have = l.get("pipelines", [])
s, x, r = rpc("crm.pipelines.save", {**({"id": have[0]["id"]} if have else {}), "name": "Main", "stages": open_(5)}, A); t(s == 200, "Business: five own stages are taken", r); s, l, r = rpc("crm.pipelines.list", {}, A); main = l["pipelines"][0]["id"]
calm(*rpc("crm.pipelines.save", {"id": main, "name": "Main", "stages": open_(6)}, A), "limit_reached", "Business: a sixth stage is answered calmly"); calm(*rpc("crm.pipelines.save", {"name": "Second", "stages": open_(2)}, A), "limit_reached", "Business: a second pipeline is answered calmly")
r3 = [rpc("crm.forms.save", form(i), A)[0] for i in range(3)]; t(r3 == [200] * 3, "Business: three web forms are taken", r3); calm(*rpc("crm.forms.save", form(4), A), "limit_reached", "Business: a fourth web form is answered calmly")
plan("business_pro"); r3 = [rpc("crm.pipelines.save", {"name": f"More {i}", "stages": open_(2)}, A)[0] for i in range(2)]; t(r3 == [200] * 2, "Business Pro: three pipelines are taken", r3); calm(*rpc("crm.pipelines.save", {"name": "Fourth", "stages": open_(2)}, A), "limit_reached", "Business Pro: a fourth pipeline is answered calmly")
t(rpc("crm.forms.save", form(4), A)[0] == 200, "Business Pro: the fourth form is taken"); t(rpc("crm.pipelines.save", {"id": main, "name": "Main", "stages": open_(8)}, A)[0] == 200, "Business Pro: eight stages are taken")
rule = lambda i: {"name": f"Rule {i}", "when": {"kind": "quote_viewed"}, "if": [], "then": [{"do": "tell_owner"}], "is_on": True}
r5 = [rpc("crm.rules.save", rule(i), A)[0] for i in range(50)]; t(r5 == [200] * 50, "Business Pro: fifty rules are taken", r5); calm(*rpc("crm.rules.save", rule(51), A), "no_more_rules_in_this_package", "Business Pro: the 51st rule is answered calmly")
plan("business_premium"); t(rpc("crm.rules.save", rule(51), A)[0] == 200, "Business Premium: the 51st rule is taken"); t(rpc("crm.pipelines.save", {"name": "Fourth", "stages": open_(2)}, A)[0] == 200, "Business Premium: the fourth pipeline is taken")
print(f"{n - bad} PASS, {bad} FAIL"); sys.exit(bool(bad))
