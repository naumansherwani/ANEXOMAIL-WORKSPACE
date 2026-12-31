# SANDBOX ONLY: a stand-in for the database front and a small mail server. The doors of E290 to E293 and the rows of the CRM tables run for real in a scratch PostgreSQL as service_role.
import json, os, subprocess, sys, re, socketserver, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
DB, PORT, SMTP, LOG, BOX = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5]
WHO = {"alpha-owner": ("a1111111-1111-4111-8111-111111111111", "owner@alpha.test", "a"), "alpha-seller": ("a2222222-2222-4222-8222-222222222222", "seller@alpha.test", "a"), "alpha-viewer": ("a3333333-3333-4333-8333-333333333333", "viewer@alpha.test", "a"), "beta-owner": ("b1111111-1111-4111-8111-111111111111", "owner@beta.test", "b")}
ORG = {"a": "a0000000-0000-4000-8000-0000000000a1", "b": "b0000000-0000-4000-8000-0000000000b1"}
OK = re.compile(r"^([a-z_]+(290|291|292|293)|crm_[a-z_0-9]+|crm_form_(public|submit)|resolve_plan)$")
if os.environ.get("STANDIN_DOORS"): OK = re.compile(os.environ["STANDIN_DOORS"])  # another attack run names its own doors and people
WHO.update({k: tuple(v) for k, v in json.loads(os.environ.get("STANDIN_WHO", "{}")).items()})
KIND = {}
def kinds(fn):
    if fn not in KIND:
        r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", "select n || '|' || format_type(t, null) from pg_proc p, unnest(p.proargnames, p.proargtypes::oid[]) a(n, t) where proname = '%s' and n is not null and t is not null" % fn], capture_output=True, text=True)
        KIND[fn] = dict(l.split("|", 1) for l in r.stdout.splitlines() if "|" in l)
    return KIND[fn]
def lit(v, kind=""):
    if v == [] and kind.endswith("[]"): return "'{}'"
    if isinstance(v, list) and kind.startswith("json"): return "'" + json.dumps(v).replace("'", "''") + "'"
    if v is None: return "null"
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return str(v)
    if isinstance(v, list) and all(isinstance(x, str) for x in v) and v: return "'{" + ",".join('"' + x.replace("\\", "\\\\").replace('"', '\\"') + '"' for x in v).replace("'", "''") + "}'"
    if isinstance(v, (dict, list)): return "'" + json.dumps(v).replace("'", "''") + "'"
    return "'" + str(v).replace("'", "''") + "'"
from urllib.parse import urlsplit, unquote
def run(sql):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-v", "ON_ERROR_STOP=1", "-d", DB], input="\\set VERBOSITY verbose\nset role service_role; " + sql, capture_output=True, text=True, cwd="/")
    if r.returncode: return 400, json.dumps({"code": (re.findall(r"ERROR:  ([0-9A-Z]{5}):", r.stderr) or ["XX"])[0], "message": r.stderr.strip()[:300]})
    return 200, [l for l in r.stdout.splitlines() if l.startswith("R:")][-1][2:]
def where(q):
    w, tail = [], ""
    for part in q.split("&"):
        k, _, v = part.partition("="); v = unquote(v)
        if k in ("select", "") or not re.match(r"^[a-z_0-9]+$", k): continue
        if k == "order": tail = " order by " + ", ".join(f"{x.split('.')[0]} {'desc' if '.desc' in x else 'asc'}" for x in v.split(",")) + tail; continue
        if k == "limit": tail += f" limit {int(v)}"; continue
        if k == "offset": tail += f" offset {int(v)}"; continue
        op, _, a = v.partition(".")
        if op == "in": w.append(f"{k}::text in (" + ", ".join(lit(x.strip().strip('"')) for x in a.strip("()").split(",")) + ")")
        elif op == "is": w.append(f"{k} is {a}")
        elif op in ("eq", "neq", "gte", "lte", "gt", "lt"): w.append(f"{k} {dict(eq='=', neq='<>', gte='>=', lte='<=', gt='>', lt='<')[op]} {lit(a)}")
    return (" where " + " and ".join(w) if w else ""), tail
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def reply(self, code, out, extra=()):
        d = out.encode(); self.send_response(code); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d)))
        for k, v in extra: self.send_header(k, v)
        self.end_headers(); self.wfile.write(d)
    def do_GET(self):
        if self.path.startswith("/auth/v1/user"):
            w = WHO.get(self.headers.get("authorization", "").removeprefix("Bearer ").split(".")[0])
            return self.reply(200, json.dumps({"id": w[0], "email": w[1]})) if w else self.reply(401, "{}")
        if "/org_members?select=org_id&user_id=eq." in self.path:
            u = self.path.split("eq.")[1][:36]; return self.reply(200, json.dumps([{"org_id": ORG[w[2]]} for w in WHO.values() if w[0] == u]))
        u = urlsplit(self.path); tb = u.path.split("/")[-1]
        if tb.startswith("crm_"):
            em = " || jsonb_build_object('crm_pipeline_stages', (select coalesce(jsonb_agg(to_jsonb(s)), '[]') from public.crm_pipeline_stages s where s.pipeline_id = x.id))" if "crm_pipeline_stages(" in u.query else ""
            w, tail = where(u.query); c, o = run(f"select 'R:' || coalesce(jsonb_agg(to_jsonb(x){em}), '[]')::text from (select * from public.{tb}{w}{tail}) x;")
            if c == 200: return self.reply(200, o, [("content-range", "0-0/1")])
        self.reply(200, "[]", [("content-range", "*/0")])
    def do_PATCH(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); u = urlsplit(self.path); tb = u.path.split("/")[-1]
        if not re.match(r"^crm_[a-z_]+$", tb): return self.reply(200, "[]")
        w, _ = where(u.query); c, o = run(f"with x as (update public.{tb} t set ({', '.join(b)}, id) = (select {', '.join('r.' + k for k in b)}, t.id from jsonb_populate_record(null::public.{tb}, {lit(b)}::jsonb) r){w} returning t.*) select 'R:' || coalesce(jsonb_agg(to_jsonb(x)), '[]')::text from x;")
        self.reply(c, o)
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); fn = self.path.split("?")[0].split("/")[-1]
        if "/rpc/" not in self.path:
            if not re.match(r"^crm_[a-z_]+$", fn): return self.reply(201, "[]")
            for x in (b if isinstance(b, list) else [b]): c, o = run(f"with x as (insert into public.{fn} ({', '.join(x)}) select {', '.join(x)} from jsonb_populate_record(null::public.{fn}, {lit(x)}::jsonb) returning *) select 'R:' || jsonb_agg(to_jsonb(x))::text from x;")
            return self.reply(201 if c == 200 else c, o)
        if not OK.match(fn): return self.reply(404, json.dumps({"code": "PGRST202", "message": "no function " + fn}))
        sql = "\\set VERBOSITY verbose\nset role service_role; select 'R:' || coalesce(to_jsonb(z),'null'::jsonb)::text from (select 1) q left join lateral public.%s(%s) z on true;" % (fn, ", ".join(f"{k} => {lit(v, kinds(fn).get(k, ''))}" for k, v in b.items()))
        r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-v", "ON_ERROR_STOP=1", "-d", DB], input=sql, capture_output=True, text=True)
        with open(LOG, "a") as f: f.write("RPC " + fn + " " + json.dumps(b)[:300] + (" ERR " + r.stderr[:300].replace("\n", " ") if r.returncode else "") + "\n")
        if r.returncode: return self.reply(400, json.dumps({"code": (re.findall(r"ERROR:  ([0-9A-Z]{5}):", r.stderr) or ["XX"])[0], "message": r.stderr.strip()[:300]}))
        self.reply(200, [l for l in r.stdout.splitlines() if l.startswith("R:")][-1][2:])
class M(socketserver.StreamRequestHandler):
    def handle(self):
        w = lambda s: (self.wfile.write((s + "\r\n").encode()), self.wfile.flush()); w("220 box"); env = []
        while True:
            l = self.rfile.readline().decode(errors="replace").rstrip("\r\n")
            if not l: return
            u = l.upper()
            if u.startswith("DATA"):
                w("354 go"); d = []
                while True:
                    x = self.rfile.readline().decode(errors="replace")
                    if x in (".\r\n", ""): break
                    d.append(x)
                open(BOX, "a").write(json.dumps({"env": env, "data": "".join(d)}) + "\n"); env = []; w("250 ok")
            elif u.startswith("QUIT"): w("221 bye"); return
            else:
                if u.startswith(("MAIL", "RCPT")): env.append(l)
                w("250 ok")
class T(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
threading.Thread(target=T(("127.0.0.1", SMTP), M).serve_forever, daemon=True).start()
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
