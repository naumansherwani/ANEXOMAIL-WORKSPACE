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
last = lambda org=OA: json.loads(sql(f"select detail from public.crm_sales_log291 where org_id='{org}' and kind='deal.move' order by seq desc limit 1") or "{}")
place = lambda i: sql(f"select stage from public.crm_deals where id='{i}'")
for p in ("crm.moveDeal", "crm.deals.move"):
    s, x, r = rpc(p, {"id": d2, "stage": "lost"}, A); t(s == 400 and "a_reason_is_needed" in r and place(d2) == "new", f"{p}: a deal is not lost without a reason and stays where it is", (s, r))
for w, code in (({"reason": "made_up"}, "reason_not_known"), ({"reason": "other"}, "words_needed"), ({"reason": "other", "words": " x "}, "words_needed"), ({"reason": "price", "words": "y" * 241}, "words_too_long"), ({"reason": 5}, "a_reason_is_needed"), ({"reason": {"a": 1}}, "a_reason_is_needed")):
    s, x, r = rpc("crm.moveDeal", {"id": d2, "stage": "lost", **w}, A); t(s == 400 and code in r and place(d2) == "new", f"a reason is checked: {str(w)[:40]}", (s, r))
s, cfg, r = rpc("crm.settings.view", {}, A); key = next((z["key"] for z in cfg.get("reasons") or [] if z["on"] and z["key"] != "other"), "")
s, x, r = rpc("crm.moveDeal", {"id": d2, "stage": "lost", "reason": key, "words": "They took a cheaper roof"}, A); D = last()
t(s == 200 and place(d2) == "lost" and "cheaper roof" in json.dumps(D) and str(D["money"]["rate"]["per_usd"]) == "300", "with a reason the deal is lost; the reason and the rate stand in the record", (r, D))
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
# CRM SETTINGS, THE MONEY SWITCH AND THE RATES (SQL E294, his 31 Dec 2026 20:58 and 1 Jan 2027 00:40 words)
OB = "b0000000-0000-4000-8000-0000000000b1"
s, cfg, r = rpc("crm.settings.view", {}, A); t(s == 200 and cfg["money_seen"] == "everyone" and cfg["may_change_money_seen"] and cfg["rates"]["rule"] and cfg["soon"][0]["words"] == "Anexo Connected Apps" and "bank_words" in cfg, "the settings answer whole", (s, r))
s, c2, r = rpc("crm.settings.view", {}, S); t(s == 200 and not c2["may_change_money_seen"] and not c2["may_change"] and "bank_words" not in c2, "a seller reads the settings, may change nothing and gets no bank details", (s, r))
s, x, r = rpc("crm.currency.find", {"q": "pak"}, S); t(s == 200 and any(z["code"] == "PKR" for z in x.get("currencies") or []), "a currency is found by its country", (s, r[:200]))
for who, tok in (("a stranger", None), ("a forged sign-in", "forged")):
    for p in ("crm.settings.view", "crm.settings.save", "crm.money.save", "crm.rates.set", "crm.currency.find"):
        s, x, r = rpc(p, {"money_seen": "nobody"}, tok); t(s == 401, f"{who} gets nothing from {p}", (s, r))
for who, tok in (("a seller", S), ("a person who only reads", V)):
    for p, inp in (("crm.settings.save", {"money_seen": "nobody"}), ("crm.settings.save", {"daily_rates": False}), ("crm.settings.save", {"reasons": []}), ("crm.money.save", {"currency": "INR"}), ("crm.money.save", {"bank_words": "IBAN thief"}), ("crm.rates.set", {"currency": "PKR", "per_usd": "1"})):
        s, x, r = rpc(p, inp, tok); t(s == 403, f"{who} can not write {p} {list(inp)[0]}", (s, r))
for p, inp in (("crm.settings.save", {}), ("crm.settings.save", {"money_seen": "all"}), ("crm.settings.save", {"money_seen": "nobody", "org": OB}), ("crm.settings.save", {"p_user": "x"}), ("crm.settings.save", {"work_days": []}), ("crm.settings.save", {"work_days": [9]}), ("crm.settings.save", {"zone": "Mars/One"}), ("crm.settings.save", {"stage_days": 0}), ("crm.settings.save", {"daily_rates": "yes"}), ("crm.settings.save", {"holidays": [{"day": "31-31", "name": "x"}]}), ("crm.settings.save", {"reasons": [{"key": "Bad Key", "words": "x", "on": True}]}), ("crm.settings.save", {"zone": "a\u0000b"}),
               ("crm.money.save", {"currency": "XXX"}), ("crm.money.save", {"bank_words": "z" * 2001}), ("crm.rates.set", {"currency": "USD", "per_usd": "2"}), ("crm.rates.set", {"currency": "PKR", "per_usd": "-3"}), ("crm.rates.set", {"currency": "PKR", "per_usd": "NaN"}), ("crm.rates.set", {"currency": "PKR", "per_usd": "1e999"}), ("crm.rates.set", {"currency": "PKR", "per_usd": "0"})):
    s, x, r = rpc(p, inp, A); t(400 <= s < 500 and not any(w in r for w in ("relation", "P0E9", "SQL", "crm_")), f"refused in plain words: {p} {str(inp)[:60]}", (s, r))
t(rpc("crm.settings.view", {}, A)[1]["money_seen"] == "everyone", "after every refused try nothing has changed")
sql("insert into public.trial_accounts (user_id, plan) values ('a2222222-2222-4222-8222-222222222222', 'business_max') on conflict do nothing")  # the seller works in the same package
# the amount of the test deal must leave every road when money is hidden
s, dm, r = deal(S, "TEST secret", 7654321); sql(f"update public.crm_deals set contact_email='client@secret.test', next_step='call' where id='{dm}'"); s, x, r = rpc("crm.moveDeal", {"id": dm, "stage": "qualified"}, S)
ROADS = [("crm.overview", {}), ("crm.deals", {}), ("crm.live", {}), ("crm.board", {}), ("crm.pipelines.list", {}), ("crm.views", {"sort": "name"}), ("crm.center", {}), ("crm.search", {"q": "secret"}), ("crm.export", {"what": "deals"}), ("crm.timeline.all", {"email": "client@secret.test"}), ("crm.reminders", {}), ("crm.digest", {}), ("crm.numbers", {}), ("crm.report", {}), ("crm.hygiene", {}), ("crm.dups.list", {}), ("crm.activity", {}), ("crm.ledger", {})]
seen = {p: rpc(p, i, S) for p, i in ROADS}; shown = [p for p, v in seen.items() if "7654321" in v[2].replace(",", "")]
print("       | roads that answer:", ", ".join(f"{p} {v[0]}" for p, v in seen.items())); t(len(shown) > 3, "before the switch the amount stands on these roads", shown)
s, x, r = rpc("crm.settings.save", {"money_seen": "managers"}, A); t(s == 200, "the owner lets only the managers see money", (s, r))
for p, i in ROADS:
    s, x, r = rpc(p, i, S); t(s == seen[p][0] and "7654321" not in r.replace(",", ""), f"no amount leaves {p}", (s, r[:200] if s != 200 else r[max(0, r.replace(",", "").find("7654321") - 80):][:200]))
s, x, r = rpc("crm.overview", {}, S); t(s == 200 and not any(k in x for k in ("pipeline_value", "weighted_value", "won_this_month")), "the totals leave the overview", r[:300])
for p, i in (("crm.views", {"sort": "value"}), ("crm.views", {"tests": [{"field": "value", "op": "more", "value": "7000000"}]})):
    s, x, r = rpc(p, i, S); t(s == 403 and "field_is_hidden" in r, "a hidden amount can not be guessed by an order or a filter", (s, r[:200]))
s, x, r = rpc("crm.overview", {}, A); t(s == 200 and "pipeline_value" in x, "the owner still sees the totals", r[:200])
s, x, r = rpc("crm.settings.save", {"money_seen": "nobody"}, A); s, x, r = rpc("crm.overview", {}, A); t(s == 200 and "pipeline_value" not in x, "nobody means nobody, the owner too", r[:200])
s, x, r = rpc("crm.overview", {}, B); t(s == 200 and "pipeline_value" in x, "another company is not touched", r[:200])
s, x, r = rpc("crm.settings.save", {"money_seen": "everyone"}, A); s, x, r = rpc("crm.overview", {}, S); t("pipeline_value" in x, "switched back, the seller sees money again", r[:200])
# a company without the part "reason of a lost deal": it moves and the record says plainly that no reason was written
s, db, r = deal(B, "TEST beta", 50); s, x, r = rpc("crm.moveDeal", {"id": db, "stage": "lost"}, B); t(s == 200 and place(db) == "lost" and "No reason was written." in json.dumps(last(OB)), "a smaller package is not stopped and nothing is invented", (s, r, place(db), last(OB)))
# a pipeline that is hidden from a role: its deal can not be moved without its record line, even by the person whose name stands on it
s, dh, r = deal(S, "TEST hidden", 5); pid = sql(f"select id from public.crm_pipelines where is_default and scope='{OA}' limit 1"); sql(f"update public.crm_deals set pipeline_id='{pid}' where id='{dh}'")
s, x, r = rpc("crm.groups.save", {"client_id": "atk-group-1", "name": "Closed team", "people": ["owner@alpha.test"], "turns": "round"}, A); g = sql(f"select id from public.crm_groups291 where org_id='{OA}' limit 1")
s, x, r2 = rpc("crm.rights", {"pipeline_id": pid, "teams": [g]}, A); t(s == 200, "the owner gives a pipeline to one team", (r, r2))
for p in ("crm.moveDeal", "crm.deals.move"):
    k0 = place(dh); s, x, r = rpc(p, {"id": dh, "stage": "won"}, S); t(400 <= s < 500 and place(dh) == k0, f"{p}: a deal in a hidden pipeline does not move without its line", (s, r, k0, place(dh)))
rpc("crm.rights", {"pipeline_id": pid, "teams": []}, A)
# the bank rate: only the database decides which day is taken, the own rate always wins
eur = {k: v for k, v in zip("USD PKR GBP JPY INR CHF AUD CAD NZD CNY SEK NOK DKK PLN CZK HUF RON BGN TRY ZAR BRL MXN SGD".split(), ["1.10", "310", "0.85"] + ["2.5"] * 20)}
d0 = sql("select public.crm_rates_due294() ->> 'wanted_day'"); x = json.loads(sql("select public.crm_rates_store294('" + json.dumps({"day": d0, "per_eur": eur}) + "')") or "{}"); t(x.get("ok") and x.get("stored") is True, "a day of the bank is kept", (d0, x))
s, x, r = rpc("crm.settings.view", {}, A); f = {z["currency"]: z["from"] for z in x["rates"]["rates"]}; t(f.get("PKR") == "company", "the company's own rate wins over the bank", f)
sql(f"insert into public.crm_deals (org_id, user_id, title, value, currency, stage) values ('{OA}', 'a1111111-1111-4111-8111-111111111111', 'TEST pound', 850, 'GBP', 'new')")
s, x, r = rpc("crm.overview", {}, A); t(s == 200 and x.get("bank_rate_used") is True and not any(z["currency"] == "GBP" for z in x.get("no_rate_yet") or []), "a currency without an own rate takes the bank rate in the totals, and the answer says so", r[:400])
s, x, r = rpc("crm.settings.save", {"daily_rates": False}, A); s, x, r = rpc("crm.overview", {}, A); t(any(z["currency"] == "GBP" for z in x.get("no_rate_yet") or []), "bank rates switched off: the pound stands apart again", r[:400])
with ThreadPoolExecutor(12) as ex: rs = list(ex.map(lambda i: rpc("crm.settings.save", {"quiet_days": 10 + i % 2}, A)[0], range(12)))
t(set(rs) <= {200, 409, 429}, "twelve hands save at the same moment: no fault", rs)
print(f"ATTACKS {n} run, {bad} fail"); sys.exit(1 if bad else 0)
