"""The attacks on the wall of the kernel. Room cwA = the server, room cwB = everybody outside (addresses of the closed countries, of open ones, and the owner's own)."""
import atexit, hashlib, json, os, re, shutil, subprocess, sys, time
DB, W = sys.argv[1:3]; ROOT = os.getcwd(); PY = f"{ROOT}/docs/cursor-work/server/country_wall.py"; D = f"{W}/wall"; ran = bad = 0
def sh(*a, **k): return subprocess.run(a, capture_output=True, text=True, **k)
def A(*a, **k): return sh("ip", "netns", "exec", "cwA", *a, **k)
def B(*a, **k): return sh("ip", "netns", "exec", "cwB", *a, **k)
def t(name, ok, seen=""):
    global ran, bad; ran += 1; bad += not ok; print(("ok   | " if ok else "FAIL | ") + name + ("" if ok else f"   <- {str(seen)[-500:]}"), flush=True)
def sql(q): return sh("runuser", "-u", "postgres", "--", "psql", "-X", "-At", "-d", DB, "-c", q).stdout.strip()
def rd(p): return open(p).read()
def wr(p, s): open(p, "w").write(s)
from base64 import urlsafe_b64decode as b
K = json.loads(rd(f"{W}/answer-keys.json")); pub = b(K["ed25519"] + "=") + b(K["ml_dsa_65"] + "==")
PINS = {"PIN256": hashlib.sha256(pub).hexdigest(), "PIN512": hashlib.sha512(pub).hexdigest()}
# made-up registers in the true form
def register(name, rows4, rows6, cut=0):
    r = [f"{name}|{c}|ipv4|{a}|{n}|20100101|allocated|x" for c, a, n in rows4] + [f"{name}|{c}|ipv6|{a}|{n}|20100101|allocated|x" for c, a, n in rows6]
    h = [f"2|{name}|20270101|{len(r)}|19830101|20270101|+0000", f"{name}|*|asn|*|0|summary", f"{name}|*|ipv4|*|{len(rows4)}|summary", f"{name}|*|ipv6|*|{len(rows6)}|summary"]
    wr(f"{W}/reg/{name}", "\n".join(h + r[: len(r) - cut]) + "\n")
def registers(extra=(), cut=0):
    register("apnic", [("AF", "149.54.0.0", 65536), ("KP", "175.45.176.0", 1024), ("PK", "182.178.0.0", 131072), *extra], [("AF", "2400:7400::", 32), ("PK", "2400:adc0::", 32)])
    register("ripencc", [("IL", "2.52.0.0", 1048576), ("SY", "5.0.0.0", 65536), ("SY", "31.9.0.0", 65536), ("PS", "82.102.224.0", 8192), ("DE", "62.238.0.0", 65536)], [("IL", "2a00:a040::", 32), ("SY", "2a01:da80::", 32), ("DE", "2a01:4f9::", 32)], cut)
registers()
ENV = {"PATH": os.environ["PATH"], "COUNTRY_WALL_DIR": D, "COUNTRY_WALL_LIB": f"{W}/lib", "UNITS_DIR": f"{W}/units", "OPENSSL": os.environ["OPENSSL"], "ANSWER_KEYS_URL": f"file://{W}/answer-keys.json",
       "APNIC_URL": f"file://{W}/reg/apnic", "RIPE_URL": f"file://{W}/reg/ripencc", "HEALTH": "http://127.0.0.1:8001/", "SENDMAIL": f"{W}/mail.sh", "SSH_CONNECTION": "182.178.5.5 50000 62.238.98.98 22", **PINS}
wr(f"{W}/mail.sh", f"#!/bin/sh\ncat >> {W}/mails\n"); os.chmod(f"{W}/mail.sh", 0o755)
def wall(mode, **e): r = A("python3", "-I", PY, mode, env={**ENV, **e}); return r.returncode, r.stdout + r.stderr
srv = """
import socket,threading,sys,os
V=(2,10) if os.path.exists('/proc/net/if_inet6') else (2,)
def tcp(p,f):
    s=socket.socket(f);s.setsockopt(1,2,1)
    if f==socket.AF_INET6:s.setsockopt(41,26,1)
    s.bind(('::' if f==socket.AF_INET6 else '0.0.0.0',p));s.listen(50)
    while 1:
        c,_=s.accept();c.sendall(b'HTTP/1.0 200 OK\\r\\nContent-Length: 2\\r\\n\\r\\nhi');c.close()
def udp(p,f):
    s=socket.socket(f,2)
    if f==socket.AF_INET6:s.setsockopt(41,26,1)
    s.bind(('::' if f==socket.AF_INET6 else '0.0.0.0',p))
    while 1:
        d,a=s.recvfrom(99);s.sendto(b'hi',a)
for p in map(int,sys.argv[1].split(',')):
    for f in V:
        for g in (tcp,udp):threading.Thread(target=g,args=(p,f)).start()
"""
procs = [subprocess.Popen(["ip", "netns", "exec", r, "python3", "-c", srv, p]) for r, p in (("cwA", "443,22,25,3443,8001"), ("cwB", "25,443"))]; time.sleep(1.5)
atexit.register(lambda: [sh("bash", "-c", f"ip netns pids {r} | xargs -r kill -9") for r in ("cwA", "cwB")])
V6 = os.path.exists("/proc/net/if_inet6")  # a sandbox without IPv6 can not send such packets; the rules are still loaded and read back
def reach(src, port=443, udp=False, room=B, dst=None):
    six = ":" in src
    if six and not V6: return None
    dst = dst or ("2a01:4f9:c014:5df6::1" if six else "62.238.98.98")
    c = f"import socket;s=socket.socket({10 if six else 2},{2 if udp else 1});s.settimeout(1.2);s.bind(('{src}',0));s.connect(('{dst}',{port}));s.send(b'x');print(len(s.recv(9)))"
    return room("python3", "-c", c).returncode == 0
CL4, CL6, OPEN = ["5.0.0.5", "2.52.0.5", "175.45.176.5", "149.54.0.5"], "2a00:a040::5", ["9.9.9.9", "82.102.224.5", "182.178.5.5", "2606:4700::5"]
t("before the wall everybody reaches the server (the test itself is right)", all(reach(a) is not False for a in CL4 + [CL6] + OPEN))
rc, o = wall("plan"); t("the plan reads only: no table, no file", rc == 0 and "PLAN only" in o and "Ed25519 yes, ML-DSA-65 yes" in o and "keys are the pinned keys: yes" in o and A("nft", "list", "tables").stdout == "" and not os.listdir(D) and not os.listdir(f"{W}/units"), o)
rc, o = wall("apply"); print("\n".join("     " + l for l in o.splitlines())); t("the engine signs, the program checks, the kernel takes it", rc == 0 and "DONE: the wall is on." in o and "PROOF signed list" in o, o)
t("AF, IL, KP and SY are dropped on 443, 22 and 3443, TCP and UDP", not any(reach(a, p, u) for a in CL4 for p in (443, 22, 3443) for u in (False, True)))
t("IPv6 of a closed country is dropped too" if V6 else "the IPv6 networks stand in the kernel (no IPv6 packets in this sandbox)", not reach(CL6) and not reach(CL6, udp=True) and "2a00:a040::/32" in A("nft", "list", "set", "inet", "anexo_wall", "closed6").stdout)
t("Palestine, Pakistan, an open address and open IPv6 reach the server", all(reach(a) is not False and reach(a, udp=True) is not False for a in OPEN))
t("mail between servers stays as it is (port 25 from outside, and our own mail going out to such a network)", reach("5.0.0.5", 25) and reach("62.238.98.98", 25, room=A, dst="2.52.0.5"))
o = wall("tick")[1]; t("the round finds the wall standing and counts what it dropped", re.search(r"stands: \d+ networks, list of [-\d]+, [1-9]\d* packets", o), o)
L, G = rd(f"{D}/list.txt"), rd(f"{D}/list.sig"); H = hashlib.sha256(L.encode()).hexdigest()
def broken(name, want, **e):
    rc, o = wall("tick", **e); t(name, want in o and not reach("5.0.0.5"), o)
A("nft", "delete", "table", "inet", "anexo_wall"); t("(the wall is torn down by a stranger's hand)", reach("5.0.0.5")); broken("a wall that is torn down comes back at the next round", "put back")
A("nft", "delete", "element", "inet", "anexo_wall", "closed4", "{ 5.0.0.0/16 }"); t("(one network is taken out)", reach("5.0.0.5")); broken("one network taken out comes back", "put back")
A("nft", "insert", "rule", "inet", "anexo_wall", "wall", "accept"); t("(a rule that lets everybody in is put first)", reach("5.0.0.5")); broken("a rule put in front is thrown out", "put back")
A("nft", "add", "chain", "inet", "anexo_wall", "wall", "{ policy accept ; }"); A("nft", "add", "element", "inet", "anexo_wall", "own4", "{ 5.0.0.5 }"); x = reach("5.0.0.5"); rc, o = wall("tick"); t("an address slipped into the never-dropped list is thrown out", x and not reach("5.0.0.5"), o)
A("nft", "flush", "chain", "inet", "anexo_wall", "wall"); broken("emptied rules come back", "put back")
t("the owner of the server is told by mail, once a day", os.path.exists(f"{W}/mails") and rd(f"{W}/mails").count("was changed and is put back") == 1)
def forged(name, l, g, want, keys=None, **e):
    wr(f"{D}/list.txt", l); wr(f"{D}/list.sig", g); wr(f"{D}/asked", ""); A("nft", "delete", "table", "inet", "anexo_wall")
    if keys == {}: e["ANSWER_KEYS_URL"] = f"file://{W}/silent"
    elif keys is not None: wr(f"{W}/k2.json", json.dumps(keys)); e["ANSWER_KEYS_URL"] = f"file://{W}/k2.json"
    os.path.exists(f"{D}/candidate.txt") and os.rename(f"{D}/candidate.txt", f"{D}/aside")
    rc, o = wall("tick", **e); t(name, want in o, o); wr(f"{D}/list.txt", L); wr(f"{D}/list.sig", G); os.path.exists(f"{D}/aside") and not os.path.exists(f"{D}/candidate.txt") and os.rename(f"{D}/aside", f"{D}/candidate.txt")
g = json.loads(G); L2 = L.replace("4 5.0.0.0/16 SY\n", "")
forged("a network taken out of the list file: the hashes do not fit", L2, G, "do not belong to this list")
h2, h5 = hashlib.sha256(L2.encode()).hexdigest(), hashlib.sha512(L2.encode()).hexdigest()
s2 = re.sub(r"sha-256 \w+\nsha-512 \w+", f"sha-256 {h2}\nsha-512 {h5}", g["statement"]); s2 = s2.replace(re.search(r"ipv4 \d+", s2)[0], f"ipv4 {L2.count(chr(10) + '4 ')}"); m = re.search(r"addresses (\d+)", s2); s2 = s2.replace(m[0], f"addresses {int(m[1]) - 65536}")
forged("the list AND its words changed together: the first signature says no", L2, json.dumps({**g, "statement": s2}), "first signature")
p = g["sig"].split("."); flip = lambda s: ("B" if s[9] == "A" else "A").join((s[:9], s[10:]))
forged("the Ed25519 signature changed", L, json.dumps({**g, "sig": ".".join(p[:3] + [flip(p[3]), p[4]])}), "first signature")
forged("the ML-DSA-65 signature changed, Ed25519 right: still no", L, json.dumps({**g, "sig": ".".join(p[:4] + [flip(p[4])])}), "second signature")
forged("the time of the signature changed", L, json.dumps({**g, "sig": ".".join(p[:2] + [str(int(p[2]) + 1)] + p[3:])}), "first signature")
forged("no signature at all", L, "{}", "not signed")
# a thief makes his own two keys and signs rightly with them: the pins of the repo say no
o3 = os.environ["OPENSSL"]; X = f"{W}/x"; os.makedirs(X)
from base64 import urlsafe_b64encode as eb; e64 = lambda z: eb(z).decode().rstrip("=")
msg = f"anexo-awam-answer-v1\nSTATEMENT\n/wall/closed-networks\n{g['nonce']}\n{p[2]}\n{hashlib.sha256(s2.encode()).hexdigest()}".encode(); open(f"{X}/m", "wb").write(msg); tk, ts = {}, []
for alg, kn, n, ex in (("ED25519", "ed25519", 32, []), ("ML-DSA-65", "ml_dsa_65", 1952, ["-pkeyopt", "context-string:anexo-awam-answer-v1"])):
    sh(o3, "genpkey", "-algorithm", alg, "-out", f"{X}/k"); sh(o3, "pkey", "-in", f"{X}/k", "-pubout", "-outform", "DER", "-out", f"{X}/p"); sh(o3, "pkeyutl", "-sign", "-inkey", f"{X}/k", "-rawin", "-in", f"{X}/m", "-out", f"{X}/s", *ex)
    tk[kn] = e64(open(f"{X}/p", "rb").read()[-n:]); ts.append(e64(open(f"{X}/s", "rb").read()))
kid = hashlib.sha256(b(tk["ed25519"] + "=") + b(tk["ml_dsa_65"] + "==")).hexdigest()[:16]; thief = json.dumps({**g, "statement": s2, "sig": ".".join(["v1", kid, p[2]] + ts)})
forged("a thief signs his own list with his own two keys: the keys are not the pinned keys", L2, thief, "not the pinned keys", keys=tk)
wr(f"{D}/keys.json", json.dumps(tk)); forged("the kept keys are changed too and the engine is silent: still no", L2, thief, "not the pinned keys", keys={}); 
pins = {"PIN256": hashlib.sha256(b(tk["ed25519"] + "=") + b(tk["ml_dsa_65"] + "==")).hexdigest(), "PIN512": hashlib.sha512(b(tk["ed25519"] + "=") + b(tk["ml_dsa_65"] + "==")).hexdigest()}
forged("(proof that the thief's signatures are true ones: with HIS pins they would pass)", L2, thief, "put back", keys=tk, **pins)
wall("tick"); t("after all of it the true list stands again", not reach("5.0.0.5") and reach("9.9.9.9"))
def newlist(name, want, lets_in=False):
    A("rm", "-f", f"{D}/asked"); wr(f"{D}/list.txt", L); wr(f"{D}/list.sig", G); wr(f"{D}/told.x", ""); [os.remove(f"{D}/{f}") for f in ("candidate.no",) if os.path.exists(f"{D}/{f}")]
    rc, o = wall("apply"); t(name, want in o and "DONE" not in o and not reach("5.0.0.5"), o)
registers(cut=2); newlist("a cut register file is refused and the wall stays", "is cut")
registers(extra=[("AF", "62.238.98.0", 256)]); newlist("a register that puts our own server on the list is refused", "address of this server or of the owner")
registers(extra=[("KP", "182.178.0.0", 65536)]); newlist("a register that puts the owner's provider on the list is refused", "address of this server or of the owner")
registers(extra=[("KP", "10.0.0.0", 65536)]); newlist("private networks on the list are refused", "stands in the list")
registers(extra=[("KP", "64.0.0.0", 16777216)]); newlist("North Korea with sixteen million addresses: the engine does not sign it", "did not sign the list")
register("ripencc", [("IL", "2.52.0.0", 1048576), ("SY", "5.0.0.0", 256)], [("IL", "2a00:a040::", 32), ("SY", "2a01:da80::", 32)]); register("apnic", [("AF", "149.54.0.0", 65536), ("KP", "175.45.176.0", 1024)], []); newlist("a list where Syria almost vanished: the engine does not sign it", "did not sign the list")
registers(extra=[("KP", "175.45.180.0", 1024)]); register("ripencc", [("IL", "2.52.0.0", 1048576), ("SY", "5.0.0.0", 40960), ("SY", "5.0.200.0", 512), ("SY", "31.9.0.0", 65536)], [("IL", "2a00:a040::", 32), ("SY", "2a01:da80::", 32)])
rc, o = wall("apply"); t("a true new list with other borders goes on over the old one", rc == 0 and "DONE" in o and not reach("5.0.0.5"), o); L, G = rd(f"{D}/list.txt"), rd(f"{D}/list.sig")
registers(); old = L.replace(L.splitlines()[2], "day 2026-12-01")
wr(f"{D}/candidate.txt", old); [time.sleep(1) for _ in range(45) if json.loads(rd(f"{D}/candidate.sig"))["day"] != "2026-12-01"]; og = rd(f"{D}/candidate.sig")
c = f"import sys,json;sys.argv=['x'];exec(open('{PY}').read().split('if __name__')[0]);\ntry: take({old!r},{og!r},the_keys(),['182.178.5.5']);print('TAKEN')\nexcept Stop as e: print('STOP',e)"
r = A("python3", "-I", "-c", c, env=ENV).stdout; t("yesterday's true, truly signed list can not be played again", json.loads(og)["day"] == "2026-12-01" and "older than the one" in r, r)
wr(f"{D}/candidate.txt", "x"); time.sleep(17); t("rubbish as a candidate is not signed", os.path.exists(f"{D}/candidate.no") and json.loads(rd(f"{D}/candidate.sig"))["day"] == "2026-12-01")
os.remove(f"{D}/candidate.txt"); os.symlink("/etc/shadow", f"{D}/candidate.txt"); time.sleep(17); t("a link in the place of the list is not followed", "shadow" not in rd(f"{D}/candidate.no") and json.loads(rd(f"{D}/candidate.sig"))["day"] == "2026-12-01"); os.remove(f"{D}/candidate.txt")
wr(f"{D}/candidate.txt", L); time.sleep(17)
e = sql("select string_agg(event || ' ' || n, ', ' order by event) from (select event, count(*) n from public.closed_seals296 group by 1) z"); print("     the record:", e, "|", sql("select public.closed_seals_verify296()"))
t("every signing, loading and putting back is in the chained record and it verifies", all(x in e for x in ("loaded", "put_back", "signed")) and '"ok": true' in sql("select public.closed_seals_verify296()"))
t("the record keeps both hashes and both signatures of each signed list", sql("select bool_and(length(payload->>'sha512') = 128 and length(payload->>'sig') > 4500) from public.closed_seals296 where event = 'signed'") == "t")
A("nft", "delete", "table", "inet", "anexo_wall"); r = A("nft", "-f", f"{D}/wall.nft"); t("the start file alone puts the wall on before the network is up", r.returncode == 0 and not reach("5.0.0.5") and reach("9.9.9.9"), r.stderr)
t("the timer runs the kept copy with the pins in it", PINS["PIN512"] in rd(f"{W}/units/anexomail-country-wall.service") and rd(f"{W}/lib/country_wall.py") == rd(PY))
rc, o = wall("apply", SSH_CONNECTION="5.0.0.9 50000 62.238.98.98 22"); t("an owner who sits in a closed network himself is never locked out: nothing changes", rc == 2 and "of the owner" in o, o)
rc, o = wall("apply", SSH_CONNECTION=""); t("without an ssh session nothing is put on", rc == 2, o)
rc, o = wall("apply", PIN512=""); t("without the pins of the repo nothing is put on", rc == 2 and "pinned" in o, o)
rc, o = wall("rollback"); t("rollback takes everything off", rc == 0 and reach("5.0.0.5") and not any("wall" in f for f in os.listdir(f"{W}/units")), o)
for q in procs: q.kill()
print(f"ATTACKS on the wall of the kernel: {ran} run, {bad} fail"); sys.exit(bad > 0)
