# AW-CRM-SCREEN DEAL ROAD, SANDBOX ONLY: the real engine program with the real SQL E293, used as a customer would and then attacked (his 31 Dec 2026 19:45 "YEH BHI FIX KERO").
import json, sys, subprocess, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
BASE, DB = "http://127.0.0.1:3200", sys.argv[1]; bad = n = 0
A, S, V, B = "alpha-owner", "alpha-seller", "alpha-viewer", "beta-owner"
OA = "a0000000-0000-4000-8000-0000000000a1"
def sql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True, cwd="/"); return (r.stdout + r.stderr).strip()
def rpc(p, inp, tok=None):
    h = {"content-type": "application/json", "x-forwarded-for": "10.9.9.7"}
    if tok: h["authorization"] = "Bearer " + tok
    r = urllib.request.Request(BASE + "/rpc/" + p, method="POST", headers=h, data=json.dumps({"input": inp}).encode())
    try: x = urllib.request.urlopen(r, timeout=30); s, t = x.status, x.read().decode()
    except urllib.error.HTTPError as e: s, t = e.code, e.read().decode(errors="replace")
    try: j = json.loads(t)
    except Exception: j = {}
    return s, (j.get("result") or {}).get("data", j) if "result" in j else j.get("data", j), t
def t(ok, what, got=""):
    global bad, n; n += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else "  got: " + str(got)[:300]))
def deal(tok, title, value):
    s, d, r = rpc("crm.createDeal", {"title": title, "value": value}, tok); return s, d.get("id"), r
s, d1, r = deal(A, "TEST roof", 1200); t(s == 200 and d1, "a new deal is saved", r)
t(sql(f"select currency from public.crm_deals where id='{d1}'") == "USD", "a new company starts with USD", sql(f"select currency from public.crm_deals where id='{d1}'"))
s, x, r = rpc("crm.moveDeal", {"id": d1, "stage": "qualified"}, A); t(s == 200 and x.get("line"), "a card moves and names its record line", (s, r))
L = sql(f"select detail from public.crm_sales_log291 where org_id='{OA}' and kind='deal.move' order by seq desc limit 1"); D = json.loads(L or "{}")
t(D.get("was") == "new" and D.get("now") == "qualified" and D["money"]["currency"] == "USD" and str(D["money"]["minor"]) == "120000" and "rate" in D["money"], "the line carries was, now, currency, whole cents and the rate", L)
t(sql(f"select public.crm_line_proof293('a1111111-1111-4111-8111-111111111111', {x.get('line') or 0}) ->> 'state'") == "verified", "the line works out again in SHA-256 and SHA-512")
sql(f"select public.crm_money293('a1111111-1111-4111-8111-111111111111', '{{\"currency\":\"PKR\"}}')")
s, d2, r = deal(A, "TEST lahore", 900); t(sql(f"select currency from public.crm_deals where id='{d2}'") == "PKR", "a new deal takes the company's own currency", r)
s, o, r = rpc("crm.overview", {}, A); t(s == 200 and any(z["currency"] == "PKR" for z in o.get("no_rate_yet") or []) and o.get("currency") == "USD", "a currency without a rate is named and never added", r)
v0 = o.get("pipeline_value")
sql("select public.crm_fx_set293('a1111111-1111-4111-8111-111111111111', '{\"currency\":\"PKR\",\"per_usd\":\"300\"}')")
s, o, r = rpc("crm.overview", {}, A); t(abs((o.get("pipeline_value") or 0) - v0 - 3.0) < .011 and not any(z["currency"] == "PKR" for z in o.get("no_rate_yet") or []), "with a rate 900 PKR count as 3 USD", (v0, r))
s, x, r = rpc("crm.moveDeal", {"id": d2, "stage": "lost"}, A); D = json.loads(sql(f"select detail from public.crm_sales_log291 where org_id='{OA}' and kind='deal.move' order by seq desc limit 1") or "{}")
t(s == 200 and D.get("why") == "No reason was written." and str(D["money"]["rate"]["per_usd"]) == "300", "a lost deal says plainly that no reason was written; its rate is locked", (r, D))
s, x, r = rpc("crm.deals.move", {"id": d1, "stage": "proposal"}, A); t(s == 200 and x.get("line"), "the board road writes the line too", (s, r))
s, x, r = rpc("crm.moveDeal", {"id": d1, "stage": "proposal"}, A); t(s == 200 and not x.get("line"), "a move to the same place writes no line", (s, r))
pid = sql(f"select id from public.crm_pipelines where is_default and scope='{OA}' limit 1"); sql(f"insert into public.crm_pipeline_stages (pipeline_id, key, label, position, probability, kind) values ('{pid}', 'site_visit', 'Site visit', 9, 35, 'open')")
s, d3, r = deal(A, "TEST old", 10); sql(f"update public.crm_deals set pipeline_id=null where id='{d3}'")
s, x, r = rpc("crm.deals.move", {"id": d3, "stage": "site_visit"}, A); t(s == 200 and x.get("line") and sql(f"select stage from public.crm_deals where id='{d3}'") == "site_visit", "an old deal without a pipeline moves to an own stage of the company", (s, r, pid))
# attacks
stage = lambda i: sql(f"select stage from public.crm_deals where id='{i}'")
for who, tok in (("another company", B), ("a stranger", None), ("a forged sign-in", "forged")):
    s, x, r = rpc("crm.moveDeal", {"id": d1, "stage": "won"}, tok); s2, x, r2 = rpc("crm.deals.move", {"id": d1, "stage": "won"}, tok)
    t(s >= 400 and s2 >= 400 and stage(d1) == "proposal", f"{who} can not move the card", (s, s2, r, r2))
s, x, r = rpc("crm.moveDeal", {"id": d1, "stage": "won"}, V); s2, x, r2 = rpc("crm.deals.move", {"id": d1, "stage": "won"}, V); t(s >= 400 and s2 >= 400 and stage(d1) == "proposal", "a person who only reads can not move the card", (s, s2, r, r2))
for w in ("nowhere", "won; drop table x", "", None, 5, "WON"):
    s, x, r = rpc("crm.moveDeal", {"id": d1, "stage": w}, A); t(400 <= s < 500 and stage(d1) == "proposal", f"a made-up stage is refused: {w!r}", (s, r))
s, x, r = rpc("crm.deals.move", {"id": d1, "stage": "won", "client_id": "../../x", "was": "won", "now": "lost", "field": "value", "p_user": "b1111111-1111-4111-8111-111111111111"}, A)
t(s == 200 and stage(d1) == "won" and sql(f"select actor from public.crm_sales_log291 where org_id='{OA}' and kind='deal.move' order by seq desc limit 1") == "owner@alpha.test", "extra words in the call change nothing: the person comes from the sign-in", (s, r))
k0 = int(sql(f"select count(*) from public.crm_sales_log291 where org_id='{OA}' and kind='deal.move'"))
with ThreadPoolExecutor(20) as ex: rs = list(ex.map(lambda i: rpc("crm.moveDeal", {"id": d1, "stage": "negotiation"}, A)[0], range(20)))
k1 = int(sql(f"select count(*) from public.crm_sales_log291 where org_id='{OA}' and kind='deal.move'"))
t(k1 - k0 == 1 and set(rs) <= {200, 409} and stage(d1) == "negotiation", "twenty hands move one card at the same moment: one move, one line", (k1 - k0, rs))
s, x, r = rpc("crm.createDeal", {"title": "TEST yen", "value": "1e400"}, A); t("P0E93" not in r and "relation" not in r and s != 500, "a mad amount shows no database words", (s, r))
sql("select public.crm_money293('a1111111-1111-4111-8111-111111111111', '{\"currency\":\"JPY\"}')")
s, x, r = rpc("crm.createDeal", {"title": "TEST yen", "value": 10.55}, A); t(s == 400 and "digits after the point" in r and "P0E93" not in r, "half a yen is refused in plain words, never rounded", (s, r))
t(sql(f"select count(*) from public.crm_deals where title='TEST yen' and org_id is null") == "0", "a refused deal is not saved without its company instead")
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
