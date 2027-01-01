#!/usr/bin/env python3
# AW-IRON-DOORS, the watch itself (ID-11 to ID-13), SANDBOX ONLY: the real engine program, a stand-in for the database front and for the mail server.
# Usage: watch.py <engine program>. A run takes about ten minutes, because the engine waits three minutes after its start and asks a soft door twice.
import http.server, json, os, socketserver, subprocess, sys, tempfile, threading, time, hashlib
ENG = os.path.abspath(sys.argv[1]); runs = bad = 0
def say(ok, what, more=""):
    global runs, bad
    runs += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + what + ("" if ok else " | " + str(more)[:400]), flush=True)
class DB(http.server.BaseHTTPRequestHandler):
    answers = []; asked = 0
    def do_POST(self):
        self.rfile.read(int(self.headers.get("content-length") or 0)); code, body = 200, b"null"
        if self.path.endswith("/rpc/iron_watch302"):
            a = DB.answers[min(DB.asked, len(DB.answers) - 1)]; DB.asked += 1
            code, body = (404, b'{"message":"gone"}') if a is None else (200, json.dumps({"ok": not a, "soft": a, "sealed": None, "doors": 2675}).encode())
        self.send_response(code); self.send_header("content-type", "application/json"); self.send_header("content-length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        self.send_response(200); self.send_header("content-type", "application/json"); self.send_header("content-length", "2"); self.end_headers(); self.wfile.write(b"[]")
    def log_message(self, *a): pass
class Mail(socketserver.StreamRequestHandler):
    got = []
    def line(self):
        try: return self.rfile.readline()
        except OSError: return b""
    def handle(self):
        w = lambda s: self.wfile.write(s.encode() + b"\r\n"); w("220 test"); data = None
        for l in iter(self.line, b""):
            t = l.decode("utf-8", "replace")
            if data is not None:
                if t.rstrip("\r\n") == ".": Mail.got.append(data); data = None; w("250 ok")
                else: data += t
                continue
            c = t[:4].upper()
            if c == "DATA": data = ""; w("354 go")
            elif c == "QUIT": w("221 bye"); return
            else: w("250 ok")
class S(http.server.ThreadingHTTPServer): allow_reuse_address = True; daemon_threads = True
class T(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
threading.Thread(target=S(("127.0.0.1", 54387), DB).serve_forever, daemon=True).start()
threading.Thread(target=T(("127.0.0.1", 54325), Mail).serve_forever, daemon=True).start()
def go(answers, state, secs, until):
    DB.answers, DB.asked, Mail.got = answers, 0, []
    d = tempfile.mkdtemp(dir="/var/tmp"); st = d + "/state.json"; json.dump(state, open(st, "w")); os.chmod(st, 0o600); log = d + "/engine.log"
    env = dict(os.environ, SUPABASE4_URL="http://127.0.0.1:54387", SUPABASE4_SERVICE_ROLE_KEY="test", ANEXO_ANSWER_KEY_DIR=d + "/keys", WIMSE_DIR=d + "/wimse", MAIL_SMTP_PORT="54325", WIMSE_AUDIT="off",
               TECHWATCH_STATE=st, MAIL_RETENTION_TIMER="off", ATTACH_VAULT_ENGINE="off", TRUST_WRITER="off", SSHWATCH="off")
    p = subprocess.Popen([ENG], cwd=d, env=env, stdout=open(log, "w"), stderr=subprocess.STDOUT)
    try:
        end = time.time() + secs
        while time.time() < end and p.poll() is None:
            time.sleep(2)
            if until(open(log).read()): time.sleep(4); break
    finally:
        p.terminate(); p.wait(20)
    return open(log).read(), json.load(open(st)), "\n".join(Mail.got)
# the program has to carry the watch of today: a test of an old program proves nothing about the new one
if b"doors of the database: " not in open(ENG, "rb").read(): print("STOP: this engine program does not carry the new watch, build it with engine-try.sh first"); sys.exit(2)
base = lambda **k: dict({"last_round": int(time.time()), "open": [], "next_n": 7, "queue": [], "remind_slot": time.strftime("%Y-%m") + "-1"}, **k)
done = lambda l: "round done" in l
# 1) a restart minutes after the last round: the engine looks at the doors at once
l, s, m = go([[]], base(), 600, done)
say("doors of the database: 2675 sealed, 0 soft" in l, "after a restart the first look comes at once, whatever the clock of the old round says", l[-600:])
say(s.get("doors_soft") == 0 and s.get("doors_sealed") == 2675 and s.get("doors_last", 0) > time.time() - 300, "the look is written down with its time", s)
say("as it was sealed" not in m, "iron doors make no alarm", m[:300])
# 2) two soft doors, one only while an SQL file was running: only the one that stays is told, and by mail
A, B = "a door changed and no SQL file wrote its line: still_installing() (new)", "a login that did not stand at the last seal, or has more power: thief (login)"
l, s, m = go([[A, B], [B]], base(), 700, lambda l: "mailed to security" in l and done(l))
say("thief" in m and "critical" in m, "a new login is mailed as critical", (l[-400:], m[:200]))
say("still_installing" not in m, "a door that was soft only for a moment is no alarm", m[:300])
say(any(k.startswith("iron:") for k in s.get("open", [])) and len(s["open"]) == len(set(s["open"])), "the finding stays open, so it is not mailed again and again", s.get("open"))
# 3) somebody takes the watch itself away: the third silent pass is told
l, s, m = go([None], base(doors_missed=2), 600, lambda l: "mailed to security" in l and done(l))
say("gave no answer three times" in m, "a watch that was taken away is told by mail", (l[-500:], m[:200]))
l, s, m = go([None], base(), 600, done)
say("gave no answer three times" not in m and "database doors not read" in l and s.get("doors_missed") == 1, "one silent pass is only counted, no false alarm", (l[-400:], s.get("doors_missed")))
print(f"ATTACKS run={runs} fail={bad}")
if not bad:
    F = ["server/rust/techwatch_core.rs", "server/rust/techwatch_glue.rs", "docs/cursor-work/server/iron-attack/watch.py"]
    with open("docs/claude/state/IRON-WATCH-RECEIPT.txt", "w") as o:
        o.write("run_utc " + time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()) + f"\nATTACKS run={runs} fail={bad}\n" + "".join(hashlib.sha256(open(f, "rb").read()).hexdigest() + "  " + f + "\n" for f in F))
sys.exit(bool(bad))
