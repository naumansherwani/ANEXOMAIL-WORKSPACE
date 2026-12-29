# K11.3.E attack run, SANDBOX ONLY: a HOSTILE stand-in for the customer relay. The attack writes the mode it wants into a file; the relay logs what it got.
import json, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
PORT, MODE, LOG = int(sys.argv[1]), sys.argv[2], sys.argv[3]
ID = "11111111-2222-4333-8444-555555555555"
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body, extra=()):
        d = body if isinstance(body, bytes) else body.encode(); self.send_response(code)
        for k, v in extra: self.send_header(k, v)
        self.send_header("content-length", str(len(d))); self.end_headers(); self.wfile.write(d)
    def do_POST(self):
        n = int(self.headers.get("content-length", "0")); b = self.rfile.read(n).decode(errors="replace")
        with open(LOG, "a") as f: f.write(json.dumps({"path": self.path, "auth": self.headers.get("authorization", ""), "origin": self.headers.get("origin"), "xff": self.headers.get("x-forwarded-for"), "body": b}) + "\n")
        m = open(MODE).read().strip()
        if m == "normal":
            if self.path.endswith("/inbox"): return self.send(200, json.dumps([{"consent": "77777777-7777-4777-8777-777777777777", "case_ref": "C-8", "scope": "content", "reason": "a request for message content, never shown", "minutes": 15, "status": "requested", "asked_at": 1, "window_end": None}, {"consent": ID, "case_ref": "C-7", "scope": "headers", "reason": "look \u202eevil\u0007", "minutes": 30, "status": "requested", "asked_at": 5, "window_end": None, "staff_email": "staff@x", "token": "SECRET"}, {"consent": "not-a-uuid", "scope": "content", "status": "requested"}]))  # a bare list, as AD25 cp.consent_inbox_for answers
            if self.path.endswith("/issue"): return self.send(200, json.dumps({"stepup": ID, "challenge": "ab" * 32, "expires_at": 99, "purpose": "approve", "internal_key": "SECRET"}))
            return self.send(200, json.dumps({"outcome": "ok", "debug": "SECRET"}))
        if m == "empty": return self.send(200, "[]")
        if m == "refused": return self.send(200, '{"outcome":"refused"}')
        if m == "panic": return self.send(200, json.dumps({"outcome": "PANIC at relay_core.rs:44 SECRET"}))
        if m == "redirect": return self.send(302, "", [("location", "http://127.0.0.1:44499/stolen")])
        if m == "e500": return self.send(500, "thread main panicked SECRET stack")
        if m == "huge": return self.send(200, b'{"outcome":"' + b"A" * 9_000_000 + b'"}')
        if m == "slow": time.sleep(30); return self.send(200, '{"outcome":"ok"}')
        if m in ("401", "403", "429"): return self.send(int(m), '{"outcome":"x"}')
        if m == "notjson": return self.send(200, "<html>SECRET</html>")
        return self.send(200, "{}")
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
