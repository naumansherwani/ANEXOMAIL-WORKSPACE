# SANDBOX ONLY: the front of the made-up database for the closed countries run. It answers the sign-in service itself, writes profiles and numbers into the
# real scratch database as service_role (so the walls of E296 speak), and hands every other call to deal-attack/standin.py.
import base64, json, os, subprocess, sys, uuid, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
DB, PORT, NEXT, D = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
PEOPLE = {e: (u, e) for u, e in json.loads(os.environ["FRONT_PEOPLE"])}
b64 = lambda o: base64.urlsafe_b64encode(json.dumps(o).encode()).rstrip(b"=").decode()
def session(u, e): return {"access_token": f"h.{b64({'sub': u, 'email': e, 'session_id': str(uuid.uuid4())})}.s", "refresh_token": "rt_" + e.split("@")[0] + "_" + uuid.uuid4().hex, "expires_at": 4102444800, "user": {"id": u, "email": e, "identities": [{}]}}
def psql(q):
    r = subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-v", "ON_ERROR_STOP=1", "-d", DB], input="\\set VERBOSITY verbose\nset role service_role; " + q, capture_output=True, text=True, cwd="/")
    return (400, json.dumps({"code": "P0E96", "message": r.stderr.strip()[:300]})) if r.returncode else (201, "[" + ",".join(l[2:] for l in r.stdout.splitlines() if l.startswith("R:")) + "]")
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, c, o):
        if c == 400: open(D + "/front.log", "a").write(self.path[:90] + " " + str(o)[:260] + "\n")
        d = (o if isinstance(o, str) else json.dumps(o)).encode(); self.send_response(c); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d)
    def go(self):
        raw = self.rfile.read(int(self.headers.get("content-length", "0") or 0)); path = self.path; b = json.loads(raw or b"{}") if raw else {}
        if path.startswith("/auth/v1/"):
            what = path[9:].split("?")[0]; open(D + "/auth.log", "a").write(what + " " + json.dumps(b)[:200] + "\n")
            if what == "user":
                try: c = json.loads(base64.urlsafe_b64decode(self.headers.get("authorization", "").split(".")[1] + "=="))
                except Exception: return self.out(401, {})
                return self.out(200, {"id": c["sub"], "email": c["email"]})
            if what == "logout": return self.out(204, "")
            if what == "token":
                e = b.get("email") or next((x for x in PEOPLE if b.get("refresh_token", "").startswith("rt_" + x.split("@")[0] + "_")), "")
                return self.out(200, session(*PEOPLE[e])) if e in PEOPLE else self.out(400, {"error_code": "invalid_credentials"})
            if what == "signup":
                if b["email"] in PEOPLE: return self.out(422, {"error_code": "user_already_exists", "msg": "User already registered"})
                if os.path.exists(D + "/authdown"): return self.out(503, {})
                u = str(uuid.uuid4()); psql_admin(f"insert into auth.users (id, email) values ('{u}', '{b['email']}')"); PEOPLE[b["email"]] = (u, b["email"]); return self.out(200, session(u, b["email"]))
            if what == "admin/generate_link": return self.out(200, {"hashed_token": b["email"]})
            if what == "verify": return self.out(200, session(*PEOPLE[b["token_hash"]]))
            return self.out(404, {})
        tb = path.split("?")[0].split("/")[-1]
        if "/rpc/" in path and os.path.exists(D + "/no296") and tb.endswith("296"): return self.out(404, {"code": "PGRST202", "message": "no function"})
        if self.command == "GET" and tb == "account_phones": return self.out(200, "[]")
        lit = "'" + json.dumps(b).replace("'", "''") + "'"
        if "/rpc/" in path and os.path.exists(D + "/lost") and tb == "one_done297": return self.out(503, {})
        if self.command == "POST" and tb in ("account_profiles", "account_phones", "account_recovery"):
            up = " on conflict (user_id) do update set " + ", ".join(f"{k} = excluded.{k}" for k in b if k != "user_id") if tb in ("account_profiles", "account_recovery") else ""
            return self.out(*psql(f"with x as (insert into public.{tb} ({', '.join(b)}) select {', '.join(b)} from jsonb_populate_record(null::public.{tb}, {lit}::jsonb){up} returning *) select 'R:' || to_jsonb(x)::text from x;"))
        if self.command == "PATCH" and tb == "account_profiles":
            u = path.split("user_id=eq.")[1][:36]; k = list(b)
            return self.out(*psql(f"with x as (update public.{tb} t set {', '.join(f'{c} = r.{c}' for c in k)} from jsonb_populate_record(null::public.{tb}, {lit}::jsonb) r where t.user_id = '{u}' returning t.*) select 'R:' || to_jsonb(x)::text from x;"))
        rq = urllib.request.Request(NEXT + path, data=raw or None, method=self.command, headers={"content-type": "application/json", "authorization": self.headers.get("authorization", "")})
        try: r = urllib.request.urlopen(rq, timeout=30); return self.out(r.status, r.read().decode())
        except urllib.error.HTTPError as e: return self.out(e.code, e.read().decode())
    do_GET = do_POST = do_PATCH = do_DELETE = go
def psql_admin(q): subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-q", "-d", DB, "-c", q], cwd="/", check=True)
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
