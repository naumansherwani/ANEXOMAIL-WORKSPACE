# SANDBOX ONLY: the front of the passkey run, and one thing more: a person whose account is on hold is refused here the way the real auth service refuses him ("User is banned").
import os
src2 = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../passkey-attack/front.py")).read().replace("os.path.abspath(__file__)", "os.path.abspath(__file__).replace('fair-attack', 'passkey-attack')"); exec(src2[:src2.index("class S(ThreadingHTTPServer)")])
class F(G):
    def go(self):
        p = self.path
        if p.startswith("/auth/v1/token") or p.startswith("/auth/v1/verify"):
            n = int(self.headers.get("content-length", "0")); raw = self.rfile.read(n); b = json.loads(raw or b"{}")
            e = b.get("email") or b.get("token_hash") or next((x for x in PEOPLE if str(b.get("refresh_token", "")).startswith("rt_" + x.split("@")[0] + "_")), "")
            right = "grant_type=password" not in p or b.get("password") == WORD.get(e, "Horse-9-Batt")
            if right and one(f"select 1 from auth.users where email = {q(e)} and banned_until > now()") == "1": return self.out(400, {"error_code": "user_banned", "msg": "User is banned"})
            import io; self.rfile = io.BytesIO(raw)
        return G.go(self)
    do_GET = do_POST = do_PATCH = do_DELETE = do_HEAD = go
class S(ThreadingHTTPServer): daemon_threads = True; request_queue_size = 64
S(("127.0.0.1", PORT), F).serve_forever()
