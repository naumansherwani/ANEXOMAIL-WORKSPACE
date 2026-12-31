#!/usr/bin/env python3
"""AW-CLOSED-COUNTRIES, THE WALL IN THE KERNEL (his 1 Jan 2027 words: 02:24 "BANNED COUNTRIES KI IPS BHI BLOCKED KERO", 02:56 "YEH DEEWAR ITNI HARD HO KE HACKER BHI YEH SIGNATURES TOR NAHI SAKTAY").
The networks of Afghanistan, Israel, North Korea and Syria are dropped by the kernel of the server before any program sees them: every port, TCP and UDP, IPv4 and IPv6.
  plan      reads only: gets the lists, checks everything, shows what would happen (default)
  apply     puts the wall on, keeps it after a reboot, looks at it every 10 minutes and gets a new list every day
  tick      the round of the timer
  rollback  takes the wall off
How a list comes in: the public registers of the internet (APNIC, RIPE NCC) -> one exact text -> the engine checks it (server/rust/wallx_core.rs) and signs it with SHA-256 AND SHA-512 inside,
Ed25519 AND ML-DSA-65 -> THIS program checks both hashes, both signatures and the pinned keys itself -> only then the kernel gets it. A list older than the loaded one is refused.
Own nftables table inet anexo_wall; nothing else of the firewall is touched and no port is opened. Mail between servers (port 25) stays as it is. His own address is never dropped.
"""
import base64, datetime, hashlib, ipaddress as ip, json, os, re, shutil, subprocess, sys, tempfile, time, urllib.request

E = os.environ.get
D = E("COUNTRY_WALL_DIR", "/var/lib/anexomail/country-wall"); LIB = E("COUNTRY_WALL_LIB", "/usr/local/lib/anexomail"); UNITS = E("UNITS_DIR", "/etc/systemd/system")
NFT = E("NFT", "nft"); SSL = E("OPENSSL", "openssl"); KEYS = E("ANSWER_KEYS_URL", "http://127.0.0.1:3200/rpc/answer-keys"); TABLE = ["inet", "anexo_wall"]
CLOSED = ("AF", "IL", "KP", "SY"); NEVER = ("PS", "PK"); HEAD = "anexomail closed networks v1"; SPATH = "/wall/closed-networks"
# the same fingerprints the page code of the website carries (src/lib/answer-key-pin.ts); the launcher puts them in from the repo
PINS = (E("PIN256", ""), E("PIN512", ""))
REGISTERS = {"apnic": E("APNIC_URL", "https://ftp.apnic.net/stats/apnic/delegated-apnic-latest"), "ripencc": E("RIPE_URL", "https://ftp.ripe.net/pub/stats/ripencc/delegated-ripencc-latest")}
TRUSTED = E("TRUSTED", "182.178. 182.185. 39.37. 119.155.").split()  # his own provider, the same list as ssh-guard.sh

class Stop(Exception): pass
def run(*a, inp=None):
    try: return subprocess.run(a, input=inp, capture_output=True, text=True, timeout=120)
    except (FileNotFoundError, subprocess.TimeoutExpired): return subprocess.CompletedProcess(a, 127, "", "")
def path(n): return os.path.join(D, n)
def text(p):
    try:
        with open(p, encoding="ascii") as f: return f.read()
    except (OSError, UnicodeDecodeError): return ""
def put(p, s, mode=0o600):
    fd, t = tempfile.mkstemp(dir=os.path.dirname(p)); os.write(fd, s.encode() if isinstance(s, str) else s); os.fsync(fd); os.fchmod(fd, mode); os.close(fd); os.replace(t, p)
def now(): return datetime.datetime.now(datetime.timezone.utc)
def event(kind, sha, n):
    with open(path("events.log"), "a") as f: f.write(f"{now():%Y-%m-%dT%H:%M:%SZ} {kind} {sha} {n}\n")

# ---- 1. the lists of the registers
def fetch(name):
    r = urllib.request.Request(REGISTERS[name], headers={"User-Agent": "anexomail-country-wall/1 (security@anexomail.com)"})
    with urllib.request.urlopen(r, timeout=120) as x: b = x.read(80 << 20)
    return b.decode("ascii", "strict")
def networks(name, raw):
    """The rows of the closed countries. The register writes at its top how many rows there are; a cut file does not have them."""
    said, seen, out = {}, {"ipv4": 0, "ipv6": 0}, []
    for l in raw.splitlines():
        p = l.split("|")
        if l.startswith("#") or len(p) < 6: continue
        if p[-1] == "summary": said[p[2]] = int(p[4]); continue
        if p[0] != name or p[2] not in seen or p[1] == "*" and len(p) < 7: continue
        seen[p[2]] += 1
        if p[1] not in CLOSED or p[6] not in ("allocated", "assigned"): continue
        if p[2] == "ipv4":
            a = ip.IPv4Address(p[3]); out += [(n, p[1]) for n in ip.summarize_address_range(a, a + int(p[4]) - 1)]
        else: out.append((ip.IPv6Network(f"{p[3]}/{int(p[4])}"), p[1]))
    for k in seen:
        if said.get(k) != seen[k]: raise Stop(f"the list of {name} is cut: it says {said.get(k)} rows of {k} and has {seen[k]}")
    return out
def build(raws, day):
    rows = [x for n, r in raws.items() for x in networks(n, r)]; lines = []
    for v in (4, 6):
        got = [(int(c.network_address), c.prefixlen, cc, c) for cc in CLOSED for c in ip.collapse_addresses([n for n, k in rows if k == cc and n.version == v])]
        lines += [f"{v} {c.with_prefixlen} {cc}" for _, _, cc, c in sorted(got, key=lambda g: g[:3])]
    return f"{HEAD}\ncountries {','.join(CLOSED)}\nday {day}\n" + "\n".join(lines) + "\n"
def read_list(t):
    l = t.splitlines()
    if len(l) < 4 or l[0] != HEAD or l[1] != "countries " + ",".join(CLOSED) or not re.fullmatch(r"day \d{4}-\d\d-\d\d", l[2]): raise Stop("the list has a wrong form")
    nets = []
    for x in l[3:]:
        m = re.fullmatch(r"([46]) ([0-9a-f.:]+/\d{1,3}) ([A-Z]{2})", x)
        if not m or m[3] not in CLOSED: raise Stop("a line of the list has a wrong form")
        n = ip.ip_network(m[2])
        if n.version != int(m[1]) or n.is_private or n.is_loopback or n.is_multicast: raise Stop("a network of this server or of nobody stands in the list")
        nets.append(n)
    return l[2][4:], nets

# ---- 2. both hashes, both signatures, the pinned keys. openssl does the work, so a fault of the engine can not vouch for itself
def b64(s): return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))
DER = {"ed": bytes.fromhex("302a300506032b6570032100"), "pq": bytes.fromhex("308207b2300b0609608648016503040312038207a100")}
def verify_with_openssl(kind, pub, msg, sig):
    with tempfile.TemporaryDirectory() as t:
        for n, b in (("k", DER[kind] + pub), ("m", msg), ("s", sig)): open(f"{t}/{n}", "wb").write(b)
        a = [SSL, "pkeyutl", "-verify", "-pubin", "-keyform", "DER", "-inkey", f"{t}/k", "-rawin", "-in", f"{t}/m", "-sigfile", f"{t}/s"] + (["-pkeyopt", "context-string:anexo-awam-answer-v1"] if kind == "pq" else [])
        return run(*a).returncode == 0
def check(listing, sigfile, keys):
    """The day of a list that is signed rightly; anything else stops."""
    try: s = json.loads(sigfile); v, kid, ts, ed, pq = s["sig"].split("."); st, nonce = s["statement"], s["nonce"]
    except (ValueError, KeyError, TypeError, AttributeError): raise Stop("the list is not signed")
    h2, h5 = hashlib.sha256(listing.encode()).hexdigest(), hashlib.sha512(listing.encode()).hexdigest(); day, nets = read_list(listing)
    want = f"{HEAD}\nday {day}\nipv4 {sum(n.version == 4 for n in nets)}\nipv6 {sum(n.version == 6 for n in nets)}\naddresses {sum(n.num_addresses for n in nets if n.version == 4)}\nsha-256 {h2}\nsha-512 {h5}\n"
    if st != want: raise Stop("the signed words do not belong to this list")
    try: a, b = b64(keys["ed25519"]), b64(keys["ml_dsa_65"])
    except (KeyError, TypeError, ValueError): raise Stop("the public keys are missing")
    if len(a) != 32 or len(b) != 1952 or (hashlib.sha256(a + b).hexdigest(), hashlib.sha512(a + b).hexdigest()) != PINS or v != "v1" or kid != PINS[0][:16]: raise Stop("the keys are not the pinned keys")
    msg = f"anexo-awam-answer-v1\nSTATEMENT\n{SPATH}\n{nonce}\n{int(ts)}\n{hashlib.sha256(st.encode()).hexdigest()}".encode()
    if not verify_with_openssl("ed", a, msg, b64(ed)): raise Stop("the first signature (Ed25519) is wrong")
    if not verify_with_openssl("pq", b, msg, b64(pq)): raise Stop("the second signature (ML-DSA-65) is wrong")
    return day, nets, h2
def both_checks_work():
    with tempfile.TemporaryDirectory() as t:
        open(f"{t}/m", "wb").write(b"x"); o = []
        for alg, x in (("ED25519", []), ("ML-DSA-65", ["-pkeyopt", "context-string:anexo-awam-answer-v1"])):
            r = run(SSL, "genpkey", "-algorithm", alg, "-out", f"{t}/k").returncode or run(SSL, "pkeyutl", "-sign", "-inkey", f"{t}/k", "-rawin", "-in", f"{t}/m", "-out", f"{t}/s", *x).returncode
            r = r or run(SSL, "pkey", "-in", f"{t}/k", "-pubout", "-out", f"{t}/p").returncode or run(SSL, "pkeyutl", "-verify", "-pubin", "-inkey", f"{t}/p", "-rawin", "-in", f"{t}/m", "-sigfile", f"{t}/s", *x).returncode
            o.append(r == 0)
        return o
def the_keys():
    try:
        with urllib.request.urlopen(KEYS, timeout=10) as x: return json.loads(x.read(20000))
    except (OSError, ValueError): return json.loads(text(path("keys.json")) or "{}")

# ---- 3. the kernel
def ruleset(nets, mine):
    def els(v, src): return ", ".join(n.with_prefixlen if n.prefixlen < n.max_prefixlen else str(n.network_address) for n in src if n.version == v)
    def st(name, v, src, flag=""): e = els(v, src); return f"  set {name} {{ type ipv{v}_addr; {flag}" + (f"elements = {{ {e} }}; " if e else "") + "}\n"
    own = [ip.ip_network(m) for m in mine]
    return ("table inet anexo_wall {\n" + st("own4", 4, own) + st("own6", 6, own) + st("closed4", 4, nets, "flags interval; ") + st("closed6", 6, nets, "flags interval; ") +
        "  chain wall {\n    type filter hook input priority -160; policy accept;\n    iifname \"lo\" accept\n    ip saddr @own4 accept\n    ip6 saddr @own6 accept\n"
        "    ct direction reply accept\n    tcp dport 25 accept\n    ip saddr @closed4 counter drop\n    ip6 saddr @closed6 counter drop\n  }\n}\n")
def live():
    """What the kernel holds now: the networks, and the fingerprint of everything else (rules, their order, the never-dropped addresses, the hook). None = no wall."""
    r = run(NFT, "-j", "list", "table", *TABLE)
    if r.returncode: return None
    nets, rest = [], []
    for o in json.loads(r.stdout)["nftables"]:
        if "metainfo" in o: continue
        k, v = next(iter(o.items())); v.pop("handle", None)
        if k == "set" and v["name"] in ("closed4", "closed6"):
            for e in v.pop("elem", []):
                if isinstance(e, dict) and "prefix" in e: nets.append(ip.ip_network(f"{e['prefix']['addr']}/{e['prefix']['len']}"))
                elif isinstance(e, dict) and "range" in e: nets += ip.summarize_address_range(*map(ip.ip_address, e["range"]))
                else: nets.append(ip.ip_network(e))
        for x in v.get("expr", []) if k == "rule" else []:
            if "counter" in x: x["counter"] = None
        rest.append(json.dumps(o, sort_keys=True))
    whole = "\n".join(rest); right = sum(x.startswith('{"rule"') for x in rest) == 7 and all(w in whole for w in ('"prio": -160', '"hook": "input"', '"@closed4"', '"@closed6"')) and whole.count('{"drop": null}') == 2
    return nets, hashlib.sha256(whole.encode()).hexdigest() if right else ""
def same(a, b): f = lambda x: {v: list(ip.collapse_addresses([n for n in x if n.version == v])) for v in (4, 6)}; return f(a) == f(b)
def dropped():
    r = run(NFT, "list", "chain", *TABLE, "wall"); return sum(int(x) for x in re.findall(r"@closed[46] counter packets (\d+)", r.stdout))
def load(nets, mine, dry=False):
    # one step for the kernel: there is no moment without a wall. The dry check is of the same step, so an older wall with other borders never stands in its way
    whole = "add table inet anexo_wall\ndelete table inet anexo_wall\n" + ruleset(nets, mine)
    if run(NFT, "-c", "-f", "-", inp=whole).returncode: raise Stop("the kernel refused the rules in a dry check")
    if dry: return
    if run(NFT, "-f", "-", inp=whole).returncode: raise Stop("the rules did not load")
    put(path("wall.nft"), "#!/usr/sbin/nft -f\n" + whole)
    l = live()  # looked at in the same moment: the networks must be the list, and the fingerprint of the rules is kept for the rounds
    if not l or not l[1] or not same(l[0], nets): raise Stop("the kernel does not hold what was loaded")
    put(path("rules.sha256"), l[1])
def stands(nets): l = live(); return bool(l and l[1] and l[1] == text(path("rules.sha256")) and same(l[0], nets))

# ---- 4. who is never dropped, and who is connected now
def own_addresses():
    r = run("ip", "-j", "addr"); a = [x["local"] for i in json.loads(r.stdout or "[]") for x in i.get("addr_info", [])]
    return [ip.ip_address(x) for x in a]
def session(): s = E("SSH_CONNECTION", "").split(); return s[0] if s else ""
def talking(nets):
    """Connections of this moment that the wall would cut: (address, port here). Read only."""
    out = []; r = run("ss", "-Htun", "state", "established")
    for l in r.stdout.splitlines():
        p = l.split()
        if len(p) < 5: continue
        try: a = ip.ip_address(p[-1].rsplit(":", 1)[0].strip("[]").split("%")[0])
        except ValueError: continue
        a = getattr(a, "ipv4_mapped", None) or a
        if any(n.version == a.version and a in n for n in nets): out.append((str(a), p[-2].rsplit(":", 1)[1]))
    return out
def health(): return [(u, (run("curl", "-s", "-o", "/dev/null", "-m", "8", "-w", "%{http_code}", u).stdout or "000")) for u in E("HEALTH", "http://127.0.0.1:3200/rpc/health http://127.0.0.1:3000/health http://127.0.0.1:3100/health").split()]
def tell(flag, subject, body):
    f = path("told." + flag); s = E("SENDMAIL", "/usr/sbin/sendmail")
    if os.path.exists(f) and time.time() - os.path.getmtime(f) < 86400 or not os.path.exists(s): return
    m = f"From: security@anexomail.com\nTo: security@anexomail.com\nSubject: {subject}\nAuto-Submitted: auto-generated\n\n{body}\n"
    if run(s, "-t", inp=m).returncode == 0: put(f, "")

# ---- 5. a new list
def new_candidate():
    raws = {n: fetch(n) for n in REGISTERS}; return build(raws, f"{now():%Y-%m-%d}")
def signed_now(listing, wait):
    put(path("candidate.txt"), listing); h = hashlib.sha256(listing.encode()).hexdigest(); end = time.time() + wait
    while time.time() < end:
        try: s = json.loads(text(path("candidate.sig")) or "{}")
        except ValueError: s = {}
        if s.get("sha256") == h: return text(path("candidate.sig"))
        no = text(path("candidate.no"))
        if no.startswith(h): raise Stop("the engine did not sign the list: " + no[65:].strip())
        time.sleep(2)
    raise Stop("the engine did not sign within the time (is the newest awam WEB install on the server?)")
def take(listing, sigfile, keys, mine):
    day, nets, h = check(listing, sigfile, keys); old = text(path("list.txt"))
    if old and day < read_list(old)[0]: raise Stop("this list is older than the one that is loaded")
    for a in own_addresses() + [ip.ip_address(m) for m in mine]:
        if any(n.version == a.version and a in n for n in nets): raise Stop("an address of this server or of the owner stands in the list")
    load(nets, mine)
    put(path("list.txt"), listing); put(path("list.sig"), sigfile); put(path("keys.json"), json.dumps(keys)); event("loaded", h, len(nets)); return day, nets, h

def tick():
    mine = [x for x in text(path("own.txt")).split() if x]; keys = the_keys(); listing, sig = text(path("list.txt")), text(path("list.sig"))
    try:
        day, nets, h = check(listing, sig, keys)
        if not stands(nets):
            load(nets, mine); event("put_back", h, len(nets)); print("the wall was changed or gone; it is put back")
            tell("put_back", "Anexomail: the wall of the closed countries was changed and is put back", "Somebody or something changed the rules of the kernel on the server. The signed list is loaded again.")
        else: print(f"the wall stands: {len(nets)} networks, list of {day}, {dropped()} packets dropped")
    except Stop as e:
        day = ""; print("!! the kept list can not be used:", e); tell("list", "Anexomail: the kept list of the closed countries is not genuine", f"{e}. A new one is fetched and signed now.")
    f = path("asked"); age = time.time() - os.path.getmtime(f) if os.path.exists(f) else 1e9
    if not day or (day < f"{now():%Y-%m-%d}" and age > 3000):
        put(f, "")
        try: print("new list loaded:", take(*(lambda c: (c, signed_now(c, 120)))(new_candidate()), the_keys(), mine)[0])
        except (Stop, OSError, ValueError) as e:
            print("the old list stays:", e)
            if day and day < f"{now() - datetime.timedelta(days=7):%Y-%m-%d}": tell("old", "Anexomail: the list of the closed countries is over a week old", f"The wall stands, but no new list came in: {e}")

def main(mode):
    if mode not in ("plan", "apply", "tick", "rollback"): raise Stop("plan, apply, tick or rollback")
    if mode == "rollback":
        for u in ("anexomail-country-wall.timer", "anexomail-country-wall.service", "anexomail-country-wall-boot.service"):
            run("systemctl", "disable", "-q", "--now", u)
            if os.path.exists(f"{UNITS}/{u}"): os.remove(f"{UNITS}/{u}")
        run("systemctl", "daemon-reload"); gone = run(NFT, "delete", "table", *TABLE).returncode == 0; t = text(path("list.txt"))
        if t: event("off", hashlib.sha256(t.encode()).hexdigest(), 0)
        print("DONE: rollback. The wall is off." if gone else "DONE: rollback. There was no wall."); return
    if not shutil.which(NFT): raise Stop("no nft on this server")
    if len(PINS[0]) != 64 or len(PINS[1]) != 128: raise Stop("the pinned fingerprints are missing")
    if mode == "tick": return tick()
    me = session(); mine = [me] if me else []; print("== THE WALL OF THE CLOSED COUNTRIES (kernel, before every program)")
    ed, pq = both_checks_work(); print(f"   this server can check: Ed25519 {'yes' if ed else 'NO'}, ML-DSA-65 {'yes' if pq else 'NO'}   ({run(SSL, 'version').stdout.strip()[:40]})")
    raws = {n: fetch(n) for n in REGISTERS}; c = build(raws, f"{now():%Y-%m-%d}"); day, nets = read_list(c)
    for cc in CLOSED:
        z = [ip.ip_network(l.split()[1]) for l in c.splitlines()[3:] if l.endswith(cc)]; print(f"   {cc}: {sum(n.version == 4 for n in z)} networks of IPv4 ({sum(n.num_addresses for n in z if n.version == 4):,} addresses), {sum(n.version == 6 for n in z)} of IPv6")
    hit = [a for a in own_addresses() + [ip.ip_address(m) for m in mine] if any(n.version == a.version and a in n for n in nets)]
    trusted = [t for t in TRUSTED if any(n.version == 4 and n.overlaps(ip.ip_network(".".join((t.strip(".").split(".") + ["0"] * 4)[:4]) + f"/{8 * len(t.strip('.').split('.'))}")) for n in nets)]
    print(f"   his address, never dropped: {me or 'not an ssh session'}; his provider in the list: {'NO, right' if not trusted else 'YES ' + str(trusted)}; this server in the list: {'NO, right' if not hit else 'YES'}")
    if hit or trusted: raise Stop("an address of this server or of the owner stands in the list; nothing changed")
    t = talking(nets); print(f"   connected at this moment from these networks: {len(t)}" + ("" if not t else "  (ports here: " + ", ".join(f"{p} x{sum(q == p for _, q in t)}" for p in sorted({q for _, q in t})) + ")"))
    load(nets, mine, dry=True); print("   dry check of the rules by the kernel tool: OK"); w = live(); print("   the wall stands now:", "no" if w is None else f"yes, {len(w[0])} networks, {dropped()} packets dropped")
    before = health(); print("   " + "   ".join(f"{u.split('/')[2]} {s}" for u, s in before))
    k = the_keys(); print("   the engine's keys are the pinned keys:", "yes" if k and (hashlib.sha256(b64(k.get("ed25519", "")) + b64(k.get("ml_dsa_65", ""))).hexdigest(), hashlib.sha512(b64(k.get("ed25519", "")) + b64(k.get("ml_dsa_65", ""))).hexdigest()) == PINS else "NO")
    if mode == "plan": print("PLAN only: nothing changed on the server."); return
    if not me: raise Stop("this is not an ssh session, so his own address is not known; nothing changed")
    if not (ed and pq): raise Stop("this server can not check both signatures; nothing changed")
    os.makedirs(D, mode=0o700, exist_ok=True); os.chmod(D, 0o700); put(path("own.txt"), me + "\n")
    day, nets, h = take(c, signed_now(c, 120), k, mine)
    print(f"   PROOF signed list: day {day}, {len(nets)} networks, SHA-256 {h[:16]}..., Ed25519 AND ML-DSA-65 right, keys pinned")
    after = health(); print("   PROOF health: " + ", ".join(f"{a[1]} -> {b[1]}" for a, b in zip(before, after)))
    if any(a[1] == "200" != b[1] for a, b in zip(before, after)): run(NFT, "delete", "table", *TABLE); event("off", h, 0); raise Stop("a program stopped answering; the wall is taken off again")
    os.makedirs(LIB, exist_ok=True); prog = f"{LIB}/country_wall.py"
    if os.path.realpath(__file__) != os.path.realpath(prog): put(prog, open(__file__, "rb").read(), 0o700)
    env = "".join(f"Environment={k}={v}\n" for k, v in (("PIN256", PINS[0]), ("PIN512", PINS[1])))
    put(f"{UNITS}/anexomail-country-wall-boot.service", f"[Unit]\nDescription=Anexomail closed countries, the wall at the start\nDefaultDependencies=no\nBefore=network-pre.target\nWants=network-pre.target\nAfter=local-fs.target\n[Service]\nType=oneshot\nRemainAfterExit=yes\nExecStart={shutil.which(NFT)} -f {path('wall.nft')}\n[Install]\nWantedBy=multi-user.target\n", 0o644)
    put(f"{UNITS}/anexomail-country-wall.service", f"[Unit]\nDescription=Anexomail closed countries, the round\n[Service]\nType=oneshot\n{env}ExecStart=/usr/bin/python3 -I {prog} tick\n", 0o644)
    put(f"{UNITS}/anexomail-country-wall.timer", "[Unit]\nDescription=Anexomail closed countries, every 10 minutes\n[Timer]\nOnBootSec=2min\nOnUnitActiveSec=10min\nRandomizedDelaySec=60\n[Install]\nWantedBy=timers.target\n", 0o644)
    run("systemctl", "daemon-reload"); a = run("systemctl", "enable", "-q", "anexomail-country-wall-boot.service").returncode; b = run("systemctl", "enable", "-q", "--now", "anexomail-country-wall.timer").returncode
    print("   PROOF kept: at every start and every 10 minutes" if not (a or b) else "   !! the start file or the timer did not go on; the wall stands until the next start")
    print("DONE: the wall is on.")

if __name__ == "__main__":
    try: main(sys.argv[1] if len(sys.argv) > 1 else "plan")
    except Stop as e: print("STOP:", e); sys.exit(2)
    except (OSError, UnicodeDecodeError, ValueError) as e: print("STOP: a list or a file could not be read:", str(e)[:160]); sys.exit(3)
