# AW-FAIR-BLOCKS, SANDBOX ONLY: a person on hold, a stranger, a blocked person, a thief inside the engine, against the real engine and the real SQL E299.
# The devices and the questions are those of the passkey run; its helpers are taken as they are.
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../passkey-attack/hack.py")).read(); exec(src[:src.index("# 1. the way of a customer")])
FOUNDER = "5e000000-0000-4000-8000-000000000002"; sql(f"insert into public.founder_accounts (user_id, email) values ('{FOUNDER}', 'boss@anexomail.com') on conflict do nothing")
sql("insert into public.trial_accounts (user_id) values ('5e000000-0000-4000-8000-000000000001') on conflict do nothing")
svc = lambda q: sql("set role service_role; " + q)
def appeal(name, contact, words="I am a new customer, please look at my account.", **x):
    return rpc("auth.signup.appeal", {"email": name + "@anexomail.com", "recovery_email": "", "contact": contact, "statement": words, "signals": {}, **x})
def customer(name):
    d, k0 = Dev(), Key(); k, s, r = visit(name, d); keep(k, k0); pay(k); s, a, r = join(name, name + ".home@inbox.test.example", k, d)
    rpc("signup.join", {"key": k}, a.get("token")); return d, k0, s
# 1. a hold: what the person sees
D1, K1, s = customer("hana"); t(s == 200 and enter("hana", K1)[0] == 200, "a customer signs in with his passkey")
hold = lambda n, days=0: sql(f"select public.identity_hold_apply('{uid(n)}', 'match', 'looks like a blocked browser'); update public.identity_account_state set held_at = now() - interval '{days} days 5 minutes' where account_id = '{uid(n)}'")
hold("hana", 8); s, d, r = enter("hana", K1); t(s >= 400 and err(r) == "account_pending" and "token" not in r, "on hold: the right passkey opens nothing, and the page is told why", r)
s, d, r = rpc("auth.passkey.options", {"email": "hana@anexomail.com"}); s, d, r = rpc("auth.passkey.verify", Key().sign(d)); t(err(r) != "account_pending", "a stranger with another key learns nothing of the hold", r)
s, d, r = rpc("auth.login", {"email": "hana@anexomail.com", "password": PW}); t(err(r) == "account_pending" and "token" not in r, "the right password opens nothing either", r)
s, d, r = rpc("auth.login", {"email": "hana@anexomail.com", "password": "Wrong-9-Word"}); t(err(r) != "account_pending", "a wrong password learns nothing of the hold", r)
# 2. asking for a review
s, d, r = appeal("hana", "thief@inbox.test.example"); t(err(r) == "nothing_to_appeal", "a stranger with his own address: nothing", r); z = r
s, d, r = appeal("nobody", "thief@inbox.test.example"); t(r == z, "an address nobody has gets the very same answer", r)
s, d, r = appeal("hana", "hana.home@inbox.test.example", "short"); t(s == 400, "five letters are no reason", r)
s, d, r = appeal("hana", "hana.home@inbox.test.example", "x" * 20001); t(s == 400, "20,001 letters are too many", r)
with ThreadPoolExecutor(12) as x: z = list(x.map(lambda _: appeal("hana", "hana.home@inbox.test.example", "I am new here'; drop table auth.users; -- <script>x</script>"), range(12)))
t(sum(q[0] == 200 for q in z) == 1 and sql("select count(*) from public.identity_signup_appeals") == "1", "twelve times in one moment: one review", [q[0] for q in z]); t(int(sql("select count(*) from auth.users")) >= 3, "the words of a review are words")
s, d, r = appeal("hana", "hana.home@inbox.test.example"); t(err(r) == "appeal_already_open" and rpc.sig, "his review is with us already, the answer is signed", r)
z = [rpc("auth.signup.appeal", {"email": "q@anexomail.com", "contact": "q@inbox.test.example", "statement": "please look at this again"}, net="9.9.9.9")[0] for _ in range(8)]; t(z.count(429) >= 2, "eight tries from one network are slowed", z)
# 3. nobody is forgotten
D2, K2, s = customer("omar"); hold("omar", 31); sql("select public.identity_hold_sweep()"); t(sql(f"select state from public.identity_account_state where account_id = '{uid('omar')}'") == "rejected", "a hold nobody looked at ends after 30 days")
w = wait(lambda: any("was not opened" in body(m) for m in mails("omar.home@")), 90); t(w is not None, "he gets a mail with the way to ask again", w)
m = [body(m) for m in mails("security@anexomail.com")]; t(any("since 7 days" in x for x in m) and not any("hana" in x for x in m), "we are warned on day seven, without a name", m)
s, d, r = appeal("omar", "omar.home@inbox.test.example"); t(s == 200, "he asks after the hold ended", r)
dec = lambda who, n, word="granted", why="A new customer, looked at.": sql(f"select public.identity_signup_appeal_decide('{who}', (select id from public.identity_signup_appeals where '{uid(n)}' = any (source_refs) order by created_at desc limit 1), '{word}', '{why}')")
t("not_allowed" in dec(uid("omar"), "omar"), "he can not decide his own review"); t("not_allowed" in dec("5e000000-0000-4000-8000-000000000001", "omar"), "a customer can not decide it")
t("reason_required" in dec(FOUNDER, "omar", why="ok"), "a decision needs a reason"); x = dec(FOUNDER, "omar"); t('"holds": 1' in x, "a person says yes", x)
s, d, r = enter("omar", K2); t(s == 200 and d.get("token"), "his passkey opens the account", r); dec(FOUNDER, "hana", "denied"); s, d, r = enter("hana", K1); t(err(r) == "account_pending", "a no leaves the door shut", r)
s, d, r = appeal("hana", "hana.home@inbox.test.example"); t(s == 200, "and he may ask once more", r)
# 4. a block
D3, K3, s = customer("rana"); R = uid("rana"); sql(f"select public.identity_ban_account('{R}', 'severe_pattern', true, null)")
ban = lambda: sql(f"select count(*), bool_and(appealable), bool_and(expires_at is not null) from public.identity_bans where source_ref = '{R}' and lifted_at is null")
t(ban().endswith("|t|t") and not ban().startswith("0"), "a severe block without a person and evidence has an end and an appeal", ban())
k, s, r = visit("rana2", D3); pay(k) if s == 200 else None; s2, d, r2 = join("rana2", "rana.home@inbox.test.example", k, D3) if s == 200 else (s, {}, r); t(s2 >= 400 and uid("rana2") == "", "the block still keeps him out", r2)
s, d, r = rpc("auth.signup.appeal", {"email": "rana2@anexomail.com", "recovery_email": "rana.home@inbox.test.example", "contact": "rana.home@inbox.test.example", "statement": "This was my brother, not me, please look."}); t(s == 200, "a severe block can be appealed from the page", r)
svc(f"update public.identity_bans set expires_at = null, appealable = false where source_ref = '{R}'"); t(ban().endswith("|t|t"), "the engine itself can not write a block without end or appeal", ban())
x = svc(f"select public.fair_permanent299('5e000000-0000-4000-8000-000000000001', '{R}', repeat('evidence ', 10), false)"); t("not_allowed" in x, "permanent by a customer", x)
x = svc(f"select public.fair_permanent299('{FOUNDER}', '{R}', repeat('evidence ', 10), false)"); t("appeal_waits" in x, "permanent while his appeal waits", x)
x = dec(FOUNDER, "rana", "denied", "The case was proven twice."); x = svc(f"select public.fair_permanent299('{FOUNDER}', '{R}', 'short', false)"); t("evidence_required" in x, "permanent without evidence", x)
x = svc(f"select public.fair_permanent299('{FOUNDER}', '{R}', repeat('evidence ', 10), false)"); t('"ok": true' in x and ban().endswith("|t|f"), "a person, his evidence: now without an end, and still with an appeal", x + ban())
for w, q0 in (("evidence is changed", "update public.fair_evidence299 set evidence = evidence || 'x'"), ("the record is emptied", "truncate public.fair_events299"), ("the record is shortened", "delete from public.fair_events299"),
    ("the wall of the blocks is switched off", "alter table public.identity_bans disable trigger aa_fair299"), ("the rule is rewritten", "create or replace function public.fair_waits299(uuid) returns boolean language sql as 'select false'"),
    ("a browser may run the door", "grant execute on function public.fair_permanent299(uuid, uuid, text, boolean) to anon"), ("the evidence is read by the engine", "set role service_role; select * from public.fair_evidence299")):
    x = sql(q0); t("ERROR" in x, "refused even for the owner or the engine: " + w, x)
# 5. the deletion waits for the appeal
sql(f"insert into public.account_integrity (user_id, state) values ('{R}', 'warned') on conflict (user_id) do update set state = 'warned'; update public.account_integrity set state = 'blocked', blocked_at = now(), export_until = now() - interval '1 hour', purge_after = now() - interval '1 hour' where user_id = '{R}'")
sql(f"insert into public.device_ban_appeals (device_hash, user_id, statement) values (repeat('ab', 32), '{R}', 'Please look again, here is my letter.')"); x = sql("select public.account_integrity_purge_due('k')")
t(uid("rana") == R and '"purged": 0' in x, "the time is over but his appeal waits: nothing is deleted", x)
x = sql(f"select public.device_appeal_decide('{FOUNDER}', (select id from public.device_ban_appeals where user_id = '{R}'), 'denied', 'Looked at again, it stays.')"); t(sql(f"select purge_after > now() + interval '71 hours' from public.account_integrity where user_id = '{R}'") == "t", "a no gives him 72 new hours", x)
x = sql("select public.account_integrity_purge_due('k')"); t(uid("rana") == R, "and they are kept", x)
sql(f"insert into public.device_ban_appeals (device_hash, user_id, statement) values (repeat('ac', 32), '{R}', 'The bank says it was a mistake.')"); sql(f"select public.device_appeal_decide('{FOUNDER}', (select id from public.device_ban_appeals where user_id = '{R}' and state = 'new'), 'granted', 'The bank letter proves it.')")
t(sql(f"select state from public.account_integrity where user_id = '{R}'") == "released" and ban().startswith("0"), "a yes brings the account back and lifts the block without an end"); s, d, r = enter("rana", K3); t(s == 200, "he signs in again", r)
sql(f"select public.identity_ban_account('{R}', 'fraud', true, null)"); t(ban().endswith("|t|t"), "the old evidence makes no later block permanent", ban())
t(sql("select count(*) from public.fair_drift299()") == "0" and '"ok": true' in sql("select public.fair_verify299()"), "nothing is open at the end and the record verifies", sql("select * from public.fair_drift299()"))
c = sum("security@anexomail.com" in " ".join(x["env"]) and "hold-" in x["data"] for x in map(json.loads, open(D + "/box.jsonl"))); t(c >= 1 and sum('since 7 days' in body(x) for x in mails('security@anexomail.com')) == 1, "one warning, never the same again", c)
w = wait(lambda: any("The reason: The case was proven twice." in body(m) for m in mails("rana.home@")), 320); t(w is not None, "he was told the no of his first review, with its reason", w)
print(f"ATTACKS run={n} fail={bad}"); sys.exit(1 if bad else 0)
