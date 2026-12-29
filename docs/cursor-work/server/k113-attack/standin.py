# K11.3.D attack run, SANDBOX ONLY: a stand-in for the database front. The doors of SQL E289 run for real in a scratch PostgreSQL as service_role;
# two made-up people exist ("cust" and "foun"); every other read answers empty. It never talks to any real server.
import json, subprocess, sys, re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
DB, PORT, LOG = sys.argv[1], int(sys.argv[2]), sys.argv[3]
WHO = {"cust": ("22222222-2222-4222-8222-222222222222", "c@customer.test"), "foun": ("11111111-1111-4111-8111-111111111111", "f@founder.test")}
OK = re.compile(r"^[a-z_]+289$")
def lit(v):
    if v is None: return "null"
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return str(v)
    if isinstance(v, (dict, list)): return "'" + json.dumps(v).replace("'", "''") + "'::jsonb"
    return "'" + str(v).replace("'", "''") + "'"
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def reply(self, code, out, extra=()):
        d = out.encode(); self.send_response(code); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d)))
        for k, v in extra: self.send_header(k, v)
        self.end_headers(); self.wfile.write(d)
    def do_GET(self):
        with open(LOG, "a") as f: f.write("GET " + self.path[:300] + "\n")
        if self.path.startswith("/auth/v1/user"):
            t = self.headers.get("authorization", "").removeprefix("Bearer "); w = WHO.get(t) or (WHO.get(t[:4]) if t.endswith("-session-0123456789abcdef") else None)
            return self.reply(200, json.dumps({"id": w[0], "email": w[1]})) if w else self.reply(401, "{}")
        if "/org_members?" in self.path: return self.reply(200, json.dumps([{"org_id": "33333333-3333-4333-8333-333333333333"}]))
        self.reply(200, "[]", [("content-range", "*/0")])
    def do_POST(self):
        b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}")
        fn = self.path.split("?")[0].split("/")[-1]
        with open(LOG, "a") as f: f.write("RPC " + fn + " " + json.dumps(b)[:400] + "\n")
        # with no database the consent runs stand for a Business Max customer (Support access comes with Business Pro and above, his 29 Dec 04:17 word)
        if DB == "none" and fn == "resolve_plan": return self.reply(200, json.dumps("business_max"))
        if not OK.match(fn): return self.reply(404, json.dumps({"code": "PGRST202", "message": "no function " + fn}))
        sql = "set role service_role; select coalesce(to_jsonb(public.%s(%s)),'null'::jsonb);" % (fn, ", ".join(f"{k} => {lit(v)}" for k, v in b.items()))
        r = subprocess.run(["su", "postgres", "-c", f"psql -X -At -v ON_ERROR_STOP=1 -d {DB}"], input=sql, capture_output=True, text=True)
        if r.returncode: return self.reply(400, json.dumps({"code": "XX", "message": r.stderr.strip()[:300]}))
        self.reply(200, [l for l in r.stdout.splitlines() if l and l != "SET"][-1])
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
