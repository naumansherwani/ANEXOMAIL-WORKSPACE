#!/usr/bin/env python3
"""ORG-S2 end-to-end test (scratch database only, never his server): the REAL witness program against REAL SQL E224 + E225 in PostgreSQL.
A tiny stand-in for the engine's two witness doors calls the SQL functions (the engine's own signature check is covered by its Rust unit tests). Heads are signed by the real signer code (examples/make_head).
Usage: e2e.py <database name> <path to anexo-org-witness> <path to make_head>"""
import json, os, subprocess, sys, tempfile, threading, uuid, hashlib, http.server

DB, WIT, MKH = sys.argv[1], sys.argv[2], sys.argv[3]
TMP = tempfile.mkdtemp(prefix="orgw-e2e-")
FAILS = []

def sql(q, **v):
    args = ["psql", DB, "-X", "-At", "-v", "ON_ERROR_STOP=1", "-q"] + [x for k, val in v.items() for x in ("-v", f"{k}={val}")] + ["-f", "-"]
    r = subprocess.run(args, input=q, capture_output=True, text=True)
    if r.returncode != 0: raise RuntimeError(r.stderr.strip()[:400])
    return r.stdout.strip()

def check(name, cond, extra=""):
    print(("PASS " if cond else "FAIL ") + name + (" " + extra if (extra and not cond) else ""))
    if not cond: FAILS.append(name)

# ---- stand-in for the two witness doors of the engine (login by token hash, then the SQL doors)
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        n = int(self.headers.get("content-length", "0")); body = json.loads(self.rfile.read(n) or b"{}"); inp = body.get("input", {})
        w, tok = self.headers.get("x-witness", ""), self.headers.get("x-witness-token", "")
        h = hashlib.sha512(tok.encode()).hexdigest()
        auth = json.loads(sql("select public.org_witness_authenticate225(:'w', :'h');", w=w, h=h))
        if not auth.get("ok"): return self.out(401, {"error": {"code": "denied", "message": "denied"}})
        if self.path.endswith("org.witness.feed"):
            return self.out(200, {"result": {"data": json.loads(sql("select public.org_witness_feed225(:'w', 20);", w=w))}})
        if self.path.endswith("org.witness.cosign"):
            r = json.loads(sql("select public.org_head_cosign225(:'o'::uuid, :'s'::int, :'w', :'fp', :'t'::bigint, :'r', :'e', :'p');", o=inp["org"], s=inp["size"], w=w, fp=auth["key_fp"], t=inp["time"], r=inp["root"], e=inp["ed_sig"], p=inp["pq_sig"]))
            if r.get("ok"): return self.out(200, {"result": {"data": r}})
            return self.out(409, {"error": {"code": r.get("error", "?"), "message": r.get("error", "?")}, "detail": r})
        self.out(404, {"error": {"code": "not_found"}})
    def out(self, code, obj):
        b = json.dumps(obj).encode(); self.send_response(code); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(b))); self.end_headers(); self.wfile.write(b)

srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H); PORT = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()

STATE = os.path.join(TMP, "w1"); os.makedirs(STATE)
WENV = {**os.environ, "ORG_WITNESS_NAME": "e2e-witness.anexomail.com", "ORG_WITNESS_KIND": "own_server", "ORG_WITNESS_HOST": "e2e-witness.anexomail.com", "ORG_WITNESS_API": f"http://127.0.0.1:{PORT}", "ORG_WITNESS_STATE": STATE, "ORG_WITNESS_POLL_S": "5"}
def witness(*a): return subprocess.run([WIT, *a], env=WENV, capture_output=True, text=True)

# ---- keys of the head signer, registered like the engine does at start
HK = os.path.join(TMP, "headkeys"); os.makedirs(HK)
pub = json.loads(subprocess.run([MKH, HK], capture_output=True, text=True, check=True).stdout)
r = json.loads(sql("select public.org_head_key_register225(:'k', :'e', :'p', 'e2e');", k=pub["kid"], e=pub["ed_pub"], p=pub["pq_pub"]))
check("head key registered (database derives the id and the SHA-512 fingerprint)", r.get("ok") is True and len(r.get("fp512", "")) == 128, str(r))

# ---- witness init + registration like org-witness-install.sh does
reg = json.loads(witness("init").stdout)
check("init prints public values only (no token)", "wt1." not in json.dumps(reg) and len(reg["token_sha512"]) == 128)
tok = open(os.path.join(STATE, "token")).read().strip()
check("token file mode 600", oct(os.stat(os.path.join(STATE, "token")).st_mode & 0o777) == "0o600")
r = json.loads(sql("select public.org_witness_register224(:'w', :'k', :'h', :'fp', :'e', :'p');", w=reg["witness"], k=reg["kind"], h=reg["host"], fp=reg["key_fp"], e=reg["ed_pub"], p=reg["pq_pub"]))
check("witness registered", r.get("ok") is True, str(r))
r = json.loads(sql("select public.org_witness_token_issue225(:'w', :'h');", w=reg["witness"], h=reg["token_sha512"]))
check("token issued (SHA-512 hash only)", r.get("ok") is True, str(r))

def new_org(lines):
    org = str(uuid.uuid4())
    for i in range(lines): sql("select public.org_chain_append('e2e', :'a', null, null, :'o'::uuid);", a=f"e2e.line{i+1}", o=org)
    return org
def publish(org, size):
    root = sql("select public.org_merkle_root224(:'o'::uuid, :'s'::int);", o=org, s=size)
    last = sql("select hash from public.org_audit_chain where org_id = :'o'::uuid and seq = :'s'::int;", o=org, s=size)
    sig = json.loads(subprocess.run([MKH, HK, org, str(size), root, last], capture_output=True, text=True, check=True).stdout)
    return root, json.loads(sql("select public.org_head_publish225(:'o'::uuid, :'s'::int, :'r', :'k', :'e', :'p');", o=org, s=size, r=root, k=sig["kid"], e=sig["ed_sig"], p=sig["pq_sig"]))
def journal_kinds():
    p = os.path.join(STATE, "journal.jsonl")
    return [json.loads(l)["kind"] for l in open(p)] if os.path.exists(p) else []
def journal_text(): return open(os.path.join(STATE, "journal.jsonl")).read() if os.path.exists(os.path.join(STATE, "journal.jsonl")) else ""

# ---- 1. first head, first cosignature
org = new_org(3)
root3, pub1 = publish(org, 3)
check("head published through the E225 door", pub1.get("ok") is True, str(pub1))
o = witness("once")
check("witness once exits 0", o.returncode == 0, o.stderr[:300])
c = sql("select count(*) from public.org_chain_cosigs224 where org_id = :'o'::uuid and signed_at is not null and root = :'r';", o=org, r=root3)
check("cosignature stored with time and the root it saw", c == "1", c)
check("journal has pinned_first_key and cosigned", "pinned_first_key" in journal_kinds() and "cosigned" in journal_kinds(), str(journal_kinds()))
q = json.loads(sql("select public.org_head_quorum225(:'o'::uuid, 3);", o=org))
check("quorum full with one witness (policy: one)", q["status"] == "full" and q["count"] == 1, str(q))
check("journal verifies", witness("journal-verify").returncode == 0)

# ---- 2. second head: the witness needs the RFC 9162 consistency proof
for i in range(4): sql("select public.org_chain_append('e2e', :'a', null, null, :'o'::uuid);", a=f"e2e.more{i+1}", o=org)
root7, pub2 = publish(org, 7)
check("second head published", pub2.get("ok") is True, str(pub2))
o = witness("once")
check("witness advances with a consistency proof", "verdict=Advance" in journal_text(), journal_text()[-400:])
check("size 7 cosigned", sql("select count(*) from public.org_chain_cosigs224 where org_id = :'o'::uuid and tree_size = 7;", o=org) == "1")
seen = json.load(open(os.path.join(STATE, "seen", org + ".json")))
check("state file holds size 7 and its root", seen["size"] == 7 and seen["root"] == root7)

# ---- 3. equivocation: the witness once saw ANOTHER root for the same size
org3 = new_org(3)
root, _ = publish(org3, 3)
os.makedirs(os.path.join(STATE, "seen"), exist_ok=True)
json.dump({"size": 3, "root": "ab" * 32, "seal512": "0" * 128, "at": 1}, open(os.path.join(STATE, "seen", org3 + ".json"), "w"))
o = witness("once")
sv = sql("select count(*) from public.org_split_view225 where org_id = :'o'::uuid;", o=org3)
check("equivocation: nothing cosigned", sql("select count(*) from public.org_chain_cosigs224 where org_id = :'o'::uuid;", o=org3) == "0")
check("equivocation: reported with the witness' signature as evidence", sv == "1", sv)
check("equivocation: journal and evidence file", "equivocation" in journal_kinds() and any(f.startswith("equivocation-") for f in os.listdir(os.path.join(STATE, "evidence"))))

# ---- 4. a smaller size is a rollback (the witness saw size 9 before)
org4 = new_org(3)
publish(org4, 3)
json.dump({"size": 9, "root": "cd" * 32, "seal512": "0" * 128, "at": 1}, open(os.path.join(STATE, "seen", org4 + ".json"), "w"))
witness("once")
check("rollback: refused with an alarm line, nothing cosigned", "refused_alarm" in journal_kinds() and "reason=rollback" in journal_text() and sql("select count(*) from public.org_chain_cosigs224 where org_id = :'o'::uuid;", o=org4) == "0")

# ---- 5. the server claims a past the witness never had
org5 = new_org(3)
publish(org5, 3)
for i in range(2): sql("select public.org_chain_append('e2e', :'a', null, null, :'o'::uuid);", a=f"x{i}", o=org5)
r5, _ = publish(org5, 5)
# the witness cosigned size 3 earlier in this run? no: it will now cosign 3 (First), then 5 on the next poll: both are fine
witness("once"); witness("once")
check("a growing history is followed poll after poll", sql("select max(tree_size) from public.org_chain_cosigs224 where org_id = :'o'::uuid;", o=org5) == "5", sql("select max(tree_size) from public.org_chain_cosigs224 where org_id = :'o'::uuid;", o=org5))

# ---- 6. a wrong token is denied and nothing is signed; the journal refuses tampering
good = open(os.path.join(STATE, "token")).read()
open(os.path.join(STATE, "token"), "w").write("wt1." + "00" * 32 + "\n")
o = witness("once")
check("wrong token: the feed answers denied", "401" in o.stderr, o.stderr[:200])
open(os.path.join(STATE, "token"), "w").write(good)
fails_row = sql("select coalesce(sum(n), 0) from public.org_witness_auth_fail225 where witness = :'w';", w=reg["witness"])
check("wrong token is counted by the database", int(fails_row) >= 1, fails_row)
jp = os.path.join(STATE, "journal.jsonl"); txt = open(jp).read(); open(jp, "w").write(txt.replace("cosigned", "cosignxd", 1))
o = witness("journal-verify"); check("a changed journal is noticed", o.returncode == 3, o.stderr[:200])
o = witness("run"); check("a damaged journal stops the witness", o.returncode == 3 and "NOT running" in o.stderr, o.stderr[:200])
open(jp, "w").write(txt)

# ---- 7. SQL view of the whole
h = json.loads(sql("select public.org_signer_health225();"))
check("health: ledger verifies, split views counted", h["ledger"]["ok"] is True and h["split_views"] >= 1, str(h)[:300])
check("seal chain verifies for the first company", json.loads(sql("select public.org_head_seals_verify225(:'o'::uuid);", o=org))["ok"] is True)
print("\nRESULT: %d failed" % len(FAILS)); sys.exit(1 if FAILS else 0)
