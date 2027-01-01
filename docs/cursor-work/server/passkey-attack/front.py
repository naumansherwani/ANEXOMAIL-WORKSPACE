# SANDBOX ONLY: the made-up front of the passkey run. It takes closed-attack/front.py as it is and adds real sign-in sessions, a password that can be wrong,
# the passkey tables, and the list of persons by number. Every row is written into the real scratch database as service_role.
import os, re, sys, urllib.parse
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../closed-attack/front.py")).read(); exec(src[:src.rindex("ThreadingHTTPServer((")])
WORD = {}
q = lambda v: "'" + str(v).replace("'", "''") + "'"
def one(s): return subprocess.run(["runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", s], capture_output=True, text=True, cwd="/").stdout.strip()
def session(u, e):
    sid = str(uuid.uuid4()); psql_admin(f"insert into auth.sessions (id, user_id, created_at, updated_at) values ('{sid}', '{u}', now(), now()); update auth.users set last_sign_in_at = now() where id = '{u}'")
    return {"access_token": f"h.{b64({'sub': u, 'email': e, 'session_id': sid})}.s", "refresh_token": "rt_" + e.split("@")[0] + "_" + uuid.uuid4().hex, "expires_at": 4102444800, "user": {"id": u, "email": e}}
class G(H):
    def go(self):
        path = self.path; tb = path.split("?")[0].split("/")[-1]
        if path.startswith("/auth/v1/admin/users/") and self.command == "GET":
            e = one(f"select email from auth.users where id = {q(tb)}"); return self.out(200, {"id": tb, "email": e}) if e else self.out(404, {})
        if path.startswith("/auth/v1/token?grant_type=password"):
            raw = self.rfile.read(int(self.headers.get("content-length", "0"))); b = json.loads(raw); e = b.get("email", "")
            open(D + "/auth.log", "a").write("password_try\n")
            return self.out(200, session(*PEOPLE[e])) if e in PEOPLE and WORD.get(e, "Horse-9-Batt") == b.get("password") else self.out(400, {"error_code": "invalid_credentials"})
        if tb in ("webauthn_challenges", "webauthn_credentials") and "/rpc/" not in path:
            w = []
            for k, v in urllib.parse.parse_qsl(path.split("?", 1)[1] if "?" in path else "", keep_blank_values=True):
                m = re.match(r"^(eq|gt|lt)\.(.*)$", v, re.S)
                if m and re.match(r"^[a-z_]+$", k): w.append(f"{k} {dict(eq='=', gt='>', lt='<')[m[1]]} {q(m[2])}")
            w = (" where " + " and ".join(w)) if w else ""
            raw = self.rfile.read(int(self.headers.get("content-length", "0") or 0)); b = json.loads(raw) if raw else {}
            if self.command == "GET":
                n = one(f"select count(*) from public.{tb}{w}"); c, o = psql(f"select 'R:' || to_jsonb(x)::text from public.{tb} x{w};"); d = o.encode()
                self.send_response(200); self.send_header("content-type", "application/json"); self.send_header("content-range", f"0-0/{n}"); self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d); return
            if self.command == "HEAD":
                self.send_response(200); self.send_header("content-range", f"0-0/{one(f'select count(*) from public.{tb}{w}')}"); self.end_headers(); return
            if self.command == "DELETE": return self.out(*psql(f"with x as (delete from public.{tb}{w} returning *) select 'R:' || to_jsonb(x)::text from x;"))
            if self.command == "POST": return self.out(*psql(f"with x as (insert into public.{tb} ({', '.join(b)}) select {', '.join(b)} from jsonb_populate_record(null::public.{tb}, {q(json.dumps(b))}::jsonb) returning *) select 'R:' || to_jsonb(x)::text from x;"))
            if self.command == "PATCH": return self.out(*psql(f"with x as (update public.{tb} t set {', '.join(f'{k} = r.{k}' for k in b)} from jsonb_populate_record(null::public.{tb}, {q(json.dumps(b))}::jsonb) r{w.replace(' where ', ' where t.')} returning t.*) select 'R:' || to_jsonb(x)::text from x;"))
        if tb == "account_recovery" and self.command == "GET":
            u = re.search(r"user_id=eq\.([0-9a-f-]{36})", path); return self.out(*psql(f"select 'R:' || to_jsonb(x)::text from public.account_recovery x where user_id = {q(u[1] if u else '')};"))
        if tb == "account_profiles" and self.command == "GET":
            u = re.search(r"user_id=eq\.([0-9a-f-]{36})", path); return self.out(*psql(f"select 'R:' || to_jsonb(x)::text from public.account_profiles x where user_id = {q(u[1] if u else '')};"))
        if tb in ("organisations", "org_members") and "/rpc/" not in path and self.command == "GET":
            if os.path.exists(D + "/asleep"): return self.out(503, {"message": "the database is asleep"}) # an attack: the database gives no answer
            w = " and ".join([f"{k} = {q(v[3:])}" for k, v in urllib.parse.parse_qsl(path.split("?", 1)[1]) if v.startswith("eq.") and re.match(r"^[a-z_]+$", k)] + (["deleted_at is null"] if "deleted_at=is.null" in path else [])) or "false"
            return self.out(*psql(f"select 'R:' || to_jsonb(x)::text from public.{tb} x where {w} order by created_at limit 1;"))
        if tb in ("organisations", "org_members", "account_organisations", "account_org_members", "user_roles") and "/rpc/" not in path and self.command == "POST": # the company he makes on his first day
            b = json.loads(self.rfile.read(int(self.headers.get("content-length", "0") or 0))); ks = [k for k in b if re.match(r"^[a-z_0-9]+$", k)]
            c, o = psql(f"with x as (insert into public.{tb} ({', '.join(ks)}) select {', '.join(ks)} from jsonb_populate_record(null::public.{tb}, {q(json.dumps(b))}::jsonb){'' if tb == 'organisations' else ' on conflict do nothing'} returning *) select 'R:' || coalesce(to_jsonb(x), '{{}}'::jsonb)::text from (select 1) z left join x on true;")
            if c >= 300: open(D + "/company.log", "a").write(tb + " " + str(o)[:400] + "\n")
            return self.out(c, o)
        return H.go(self)
    do_GET = do_POST = do_PATCH = do_DELETE = do_HEAD = go
class S(ThreadingHTTPServer): daemon_threads = True; request_queue_size = 64
S(("127.0.0.1", PORT), G).serve_forever()
