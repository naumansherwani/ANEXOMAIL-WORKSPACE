# SANDBOX ONLY: a stand-in for the database front and a small mail server. The doors of E290/E291/E292 run for real in a scratch PostgreSQL as service_role.
import json, subprocess, sys, re, socketserver, threading, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
DB, PORT, SMTP, LOG, BOX = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5]
WHO = {"gamma-owner": ("c1111111-1111-4111-8111-111111111111", "owner@gamma.test", "g"), "alpha-owner": ("a1111111-1111-4111-8111-111111111111", "owner@alpha.test", "a"), "alpha-seller": ("a2222222-2222-4222-8222-222222222222", "seller@alpha.test", "a"), "alpha-viewer": ("a3333333-3333-4333-8333-333333333333", "viewer@alpha.test", "a"), "beta-owner": ("b1111111-1111-4111-8111-111111111111", "owner@beta.test", "b")}
ORG = {"a": "a0000000-0000-4000-8000-0000000000a1", "b": "b0000000-0000-4000-8000-0000000000b1"}
OK = re.compile(r"^[a-z_][a-z0-9_]*$")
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
def psql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-v", "ON_ERROR_STOP=1", "-d", DB], input=q, capture_output=True, text=True)
    if r.returncode: print("REST", r.stderr[:300].replace("\n", " "), "||", q[:200], file=sys.stderr, flush=True)
    return r
NAME = re.compile(r"^[a-z_][a-z0-9_]*$")
OPS = {"eq": "=", "neq": "<>", "gt": ">", "gte": ">=", "lt": "<", "lte": "<=", "like": "like", "ilike": "ilike"}
def where(params):
    w = []
    for k, v in params:
        if k in ("select", "order", "limit", "offset", "on_conflict") or not NAME.match(k) or "." not in v: continue
        no = v.startswith("not."); op, x = (v[4:] if no else v).split(".", 1); c = ""
        if op in ("eq", "neq"): c = "%s::text %s %s" % (k, OPS[op], lit(x))
        elif op in ("like", "ilike"): c = "%s::text %s %s" % (k, op, lit(x.replace("*", "%")))
        elif op in OPS: c = "%s %s %s" % (k, OPS[op], lit(x))
        elif op == "is" and x in ("null", "true", "false"): c = "%s is %s" % (k, x)
        elif op == "in": c = "%s::text in (%s)" % (k, ",".join(lit(y.strip().strip('"')) for y in x.strip("()").split(",")))
        if c: w.append(("not (%s)" if no else "%s") % c)
    return (" where " + " and ".join(w)) if w else ""
def rest(method, path, body, prefer=""):
    """A small database front: one flat table, eq/in/is filters, order and limit; insert, upsert, update, delete. An unknown table or column is an error, never an empty answer."""
    u = urllib.parse.urlsplit(path); t = u.path.rsplit("/", 1)[-1]; p = urllib.parse.parse_qsl(u.query, keep_blank_values=True); q = dict(p)
    if not NAME.match(t): return 404, "{}"
    tail = " returning x.*) select coalesce(jsonb_agg(to_jsonb(z)),'[]') from z;"
    if method == "GET":
        sel = q.get("select", "*"); cols = sel if all(NAME.match(c) for c in sel.split(",")) else "*"
        o = [x.split(".") for x in q.get("order", "").split(",") if x]
        order = (" order by " + ", ".join(c[0] + (" desc" if "desc" in c else "") for c in o)) if o and all(NAME.match(c[0]) for c in o) else ""
        lim = " limit %d" % int(q["limit"]) if q.get("limit", "").isdigit() else ""
        r = psql("select coalesce(jsonb_agg(to_jsonb(z)),'[]') from (select %s from public.%s%s%s%s) z;" % (cols, t, where(p), order, lim))
    elif method == "DELETE":
        if not where(p): return 400, "{}"
        r = psql("set role service_role; with z as (delete from public.%s x%s%s" % (t, where(p), tail))
    else:
        rows = body if isinstance(body, list) else [body]
        if not rows: return 200, "[]"
        keys = [k for k in rows[0] if NAME.match(k)]; src = "jsonb_populate_recordset(null::public.%s, %s)" % (t, lit(rows, "jsonb"))
        if method == "POST":
            conf = " on conflict do nothing" if "ignore-duplicates" in prefer else ""
            if "merge-duplicates" in prefer: conf = " on conflict (%s) do update set %s" % (q.get("on_conflict") or "id", ", ".join("%s = excluded.%s" % (k, k) for k in keys))
            r = psql("set role service_role; with z as (insert into public.%s as x (%s) select %s from %s%s%s" % (t, ",".join(keys), ",".join(keys), src, conf, tail))
        else:
            r = psql("set role service_role; with z as (update public.%s x set %s%s%s" % (t, ", ".join("%s = (select n.%s from %s n)" % (k, k, src) for k in keys), where(p), tail))
    if r.returncode: return 400, json.dumps({"code": (re.findall(r"does not exist", r.stderr) and "42P01") or "XX000", "message": r.stderr.strip()[:300]})
    return 200, ([l for l in r.stdout.splitlines() if l.startswith("[")] or ["[]"])[-1]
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
        if "/crm_pipelines?" in self.path:
            sc = re.search(r"scope=eq\.([0-9a-z-]+)", self.path).group(1)
            q = "select coalesce(jsonb_agg(jsonb_build_object('id',id,'name',name,'is_default',is_default,'position',position,'crm_pipeline_stages',(select coalesce(jsonb_agg(jsonb_build_object('key',key,'label',label,'position',position,'probability',probability,'kind',kind)),'[]') from public.crm_pipeline_stages s where s.pipeline_id=p.id)) order by position),'[]') from public.crm_pipelines p where scope='%s'" % sc
            r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q], capture_output=True, text=True); return self.reply(200, r.stdout.strip() or "[]")
        code, out = rest("GET", self.path, None); n = len(json.loads(out)) if code == 200 else 0
        self.reply(code, out, [("content-range", "%s/%d" % ("0-%d" % (n - 1) if n else "*", n))])
    def do_PATCH(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); self.reply(*rest("PATCH", self.path, b))
    def do_DELETE(self): self.reply(*rest("DELETE", self.path, None))
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}"); fn = self.path.split("?")[0].split("/")[-1]
        if "/rpc/" not in self.path: return self.reply(*rest("POST", self.path, b, self.headers.get("prefer", "")))
        if not psql("select 1 from pg_proc where proname = %s" % lit(fn)).stdout.strip(): return self.reply(404, json.dumps({"code": "PGRST202", "message": "no function " + fn}))
        if not OK.match(fn): return self.reply(404, json.dumps({"code": "PGRST202", "message": "no function " + fn}))
        sql = "\\set VERBOSITY verbose\nset role service_role; select 'R:' || coalesce(to_jsonb(public.%s(%s)),'null'::jsonb)::text;" % (fn, ", ".join(f"{k} => {lit(v, kinds(fn).get(k, ''))}" for k, v in b.items()))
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
